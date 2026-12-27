# Architecture & Code Quality Audit

**Status:** Analisis statis / referensi. Rekomendasi belum disetujui sebagai perubahan desain atau implementasi.  
**Branch:** main  
**Tanggal audit:** 2026-12-27  
**Sumber:** main.gd, character.gd, world.gd, forge.gd, items.gd, ui.gd, tex.gd, project.godot, serta dokumen QA/audit sebelumnya.  
**Metode:** Pembacaan kode dan pemetaan dependensi. Tidak menjalankan game, profiler, atau automated test.  
**Perubahan:** Tidak ada kode, aset, atau data save yang diubah.

## 1. Ringkasan eksekutif

Proyek sudah memiliki pemisahan awal: items.gd untuk data konten, character.gd untuk karakter, world.gd untuk konstruksi dunia, forge.gd untuk proses forge, ui.gd untuk ikon, dan tex.gd untuk cache tekstur/material.

Namun, batas tanggung jawab belum konsisten. **main.gd menjadi pusat orkestrasi sekaligus pemilik banyak aturan gameplay.** Script 963 baris ini menangani startup, spawn, input, pergerakan, kamera, UI, inventory, stat, EXP, save/load, quest, combat, AI musuh, reward, dan transisi forge.

Masalah arsitektur paling nyata:
- main.gd mengakses state internal forge.gd secara langsung.
- Inventory dibagikan sebagai Dictionary yang sama ke sistem forge.
- Data target dunia disimpan sebagai Dictionary bebas berisi state gameplay sekaligus referensi Node.
- Aturan progresi, combat, quest, dan persistence bertemu di satu script.
- Validasi data belum memiliki satu batas yang tegas sebelum state digunakan.

**Kesimpulan:** struktur ini masih dapat diterima untuk prototype kecil, tetapi semakin berisiko ketika fitur ditambah. Solusi terbaik bukan rewrite besar-besaran; lakukan pemisahan bertahap setelah test case dasar tersedia.

## 2. Peta tanggung jawab aktual

| File | Tanggung jawab | Penilaian |
|---|---|---|
| main.gd | Lifecycle, spawn, HUD, input, kamera, gerak, target, AI, combat, inventory, stat, EXP, quest, reward, save/load, integrasi forge | Terlalu banyak tanggung jawab; titik coupling tertinggi |
| character.gd | Bentuk karakter procedural, outfit, alat, aura, animasi idle/jalan/serang | Relatif fokus |
| world.gd | Pembuatan area, geometri, MultiMesh, obstacle, region | Fokus pada konstruksi dunia |
| forge.gd | UI tahap forge, minigame, objek 3D sementara, kamera forge, score, hasil | Modul khusus, tetapi integrasinya menembus state internal |
| items.gd | Data material, musuh, quest, kualitas, formula forge | Data-driven sederhana; validasi input belum defensif |
| ui.gd | Gambar ikon UI secara procedural | Tanggung jawab sempit |
| tex.gd | Pembuatan tekstur procedural dan cache material/tekstur | Utility bersama dengan cache global statis |

## 3. Temuan utama

### ARCH-01 — Main controller memegang terlalu banyak domain

**Severity: P1 — Critical untuk maintainability**

**Fakta kode:**
- _ready() membangun dunia, karakter, NPC, target, kamera, memuat save, membangun HUD, dan menampilkan toast.
- _hud() membangun lapisan UI dan menghubungkan forge.
- _input(), _process(), _impact(), _talk(), _gain_xp(), _save(), dan _load() berada di script yang sama.
- _process() menangani pergerakan pemain, animasi, AI musuh, damage pemain, respawn, kamera, visibilitas wilayah, dan HUD.

**Risiko:** perubahan combat dapat memengaruhi input, animasi, reward, quest, dan save. Pengujian terisolasi sulit karena banyak fungsi bergantung pada state dan Node milik main.

**Rekomendasi:** pisahkan secara bertahap:
1. ProgressionState: level, EXP, stat, HP maksimum.
2. CombatController: hit resolution, damage, reward combat, state target.
3. QuestManager: acceptance, progress event, completion, reward quest.
4. SaveService: serialisasi, validasi, versioning, laporan error.
5. HUDController: membangun dan memperbarui tampilan berdasarkan state.
6. WorldController: spawn dan pengelolaan target/region jika dibutuhkan.

Jangan membuat semua modul sekaligus. Ambil satu domain, tetapkan kontraknya, pindahkan perilaku tanpa mengubah hasil gameplay, lalu jalankan QA.

### ARCH-02 — Main mengakses detail internal Forge secara langsung

**Severity: P1 — Critical untuk coupling**

**Fakta kode:**
- main.gd membaca forge.step untuk menentukan kapan keluar dari mode forge.
- main.gd membaca dan menulis forge._camera_jump.
- main.gd membaca forge.cam_pos dan forge.cam_look untuk menggerakkan kamera.
- main.gd menghubungkan signal done dan hammered, yang merupakan jalur komunikasi lebih baik.

**Risiko:** forge tidak benar-benar menjadi modul mandiri. Perubahan nama tahap atau cara kamera bekerja dapat memaksa perubahan di main.

**Rekomendasi:** buat API publik yang menggambarkan maksud:
- Signal status berubah, forge selesai, atau forge dibatalkan.
- Metode untuk mengambil target transform kamera.
- Metode untuk mengetahui apakah sesi forge aktif.
- Main tidak perlu mengetahui nama tahap internal seperti tuang atau tempa.

### ARCH-03 — Inventory dibagikan sebagai referensi Dictionary

**Severity: P2 — Major**

**Fakta kode:** forge.open(inv) menerima Dictionary inventory milik main dan menyimpannya sebagai forge.inv. Forge membaca jumlah bahan dari Dictionary itu. Forge mengembalikan daftar bahan terpakai lewat signal done; main kemudian mengurangi inventory di _forged().

**Risiko:** dua modul memegang referensi ke data yang sama, sehingga perubahan langsung dapat menjadi efek samping tersembunyi. Kontrak siapa yang berhak mengubah inventory belum eksplisit.

**Rekomendasi:** tetapkan satu pemilik inventory. Forge menerima snapshot jumlah bahan yang dibutuhkan dan mengembalikan hasil transaksi tervalidasi. Hanya pemilik inventory yang mengurangi stok setelah hasil diterima.

### ARCH-04 — Target dunia memakai Dictionary bebas yang mencampur data dan Node

**Severity: P2 — Major**

**Fakta kode:** targets berisi Dictionary dengan key kind, node, home, enemy, size, hp, max, dead, dan bite. Struktur ini dipakai untuk resource maupun musuh.

**Risiko:**
- Salah eja key tidak selalu terdeteksi saat penulisan.
- Resource dan musuh dipaksa memiliki bentuk sama meski beberapa field hanya relevan untuk musuh.
- Node visual dan data gameplay hidup dalam satu Dictionary.
- Fungsi _impact(), _nearest(), dan _process() harus mengetahui struktur internal target.

**Rekomendasi:** gunakan class/Resource bertipe untuk data target jika kompleksitas bertambah. Pisahkan data statis (jenis, HP maksimum, reward, respawn) dari state runtime (HP saat ini, cooldown, status hidup). Jangan refactor hanya demi mengganti Dictionary jika jumlah target tetap kecil.

### ARCH-05 — Validasi batas antar-sistem belum cukup kuat

**Severity: P1 — Critical untuk integritas data**

**Fakta kode:**
- Items.forge(ores, score) mengakses ores[0] dan MATS[o] tanpa memvalidasi panjang array, key, atau rentang score.
- Jalur UI saat ini membatasi pemilihan menjadi tiga bahan yang tersedia, tetapi fungsi data itu sendiri tidak aman untuk pemanggil lain atau data uji.
- _load() memeriksa beberapa tipe dasar, tetapi tidak memeriksa semua invariant antar-field.
- Damage senjata dari save diterima sebagai angka, tidak dihitung ulang dari tier dan quality.

**Risiko:** aturan aman hanya berlaku jika semua pemanggil selalu mengikuti alur UI yang sama. Ini rapuh saat sistem diuji otomatis, diperluas, atau menerima save lama.

**Rekomendasi:** validasi pada batas masuk:
- Forge: tepat tiga ore valid dan score dibatasi 0..1.
- Save: tipe, rentang, dan hubungan antar-field.
- Combat: target masih valid, node masih hidup, damage berasal dari state yang sah.
- Reward: satu event hanya boleh menghasilkan reward satu kali.

### ARCH-06 — Save service belum memiliki kontrak kegagalan

**Severity: P1 — Critical untuk reliability**

**Fakta kode:** _save() membuka file langsung dengan mode WRITE, menulis JSON, dan hanya memeriksa apakah handle file berhasil dibuka. Tidak ada hasil sukses/gagal yang diteruskan ke UI. Tidak ada backup atau atomic replace pada fungsi tersebut.

**Risiko:** jika penulisan gagal atau proses terhenti ketika file sedang ditulis, pemain tidak memiliki feedback dan file utama berisiko tidak lengkap. Ini memperkuat temuan dokumen Save/Load sebelumnya.

**Rekomendasi:**
- Buat satu SaveService dengan hasil operasi eksplisit.
- Tulis ke file sementara, verifikasi hasil, lalu lakukan penggantian yang aman sesuai API Godot.
- Pertahankan backup satu generasi bila biaya penyimpanan dapat diterima.
- Tambahkan schema version dan migrasi.
- Tampilkan feedback hanya untuk kegagalan yang perlu diketahui pemain.

Jangan implementasikan sebelum test SAVE-01 sampai SAVE-10 dapat dijalankan.

### ARCH-07 — Lifecycle stage forge bergantung pada koordinasi dua script

**Severity: P2 — Major**

**Fakta kode:**
- forge.open() membuat stage 3D sementara.
- forge.close() memanggil queue_free() dan mengosongkan referensi stage.
- main.gd mendeteksi forge.step == "" untuk memanggil _end_forge().
- _end_forge() memulihkan posisi NPC dan tool, lalu mengembalikan alur kamera.

**Risiko:** siklus mulai, selesai, dan cancel tersebar di dua script. Jika nanti ada jalur keluar tambahan seperti pause, app suspend, atau scene exit, cleanup dapat terlewat atau dipanggil lebih dari sekali.

**Rekomendasi:** jadikan akhir sesi sebagai satu transisi eksplisit yang idempotent: sesi ditutup sekali, stage dibersihkan, kamera dipulihkan, input dilepas, dan posisi karakter/NPC mengikuti aturan yang ditetapkan. Uji buka → cancel → buka lagi → selesai → buka lagi.

### ARCH-08 — World generation dan runtime world state belum sepenuhnya terpisah

**Severity: P3 — Minor / future scalability**

**Fakta kode:** world.gd membangun seluruh region dan MultiMesh saat startup. main.gd menyimpan daftar region lalu mengubah visibilitas node berdasarkan jarak. Ini visibility culling, bukan pemuatan aset saat pemain mendekat.

**Risiko:** semua geometri dibuat lebih awal. Pada perangkat dengan memori rendah, startup dan alokasi awal dapat menjadi beban meskipun region jauh disembunyikan.

**Rekomendasi:** jangan langsung membuat sistem streaming kompleks. Ukur waktu startup, RAM, dan frame time dahulu. Jika terbukti berat, pertimbangkan pembuatan region bertahap.

### ARCH-09 — Cache procedural texture/material global perlu batas dan observabilitas

**Severity: P3 — Minor / perlu pengukuran**

**Fakta kode:** tex.gd menyimpan _tex dan _mat sebagai static Dictionary. Tekstur procedural 1024×1024 dibuat saat pertama diminta dan disimpan dalam cache.

**Risiko:** cache tidak memiliki kebijakan pelepasan atau batas jumlah key. Saat ini jenis tekstur dan kombinasi material terlihat terbatas, jadi belum ada bukti kebocoran atau masalah nyata.

**Rekomendasi:** catat jumlah key dan penggunaan memori saat profiling. Pertahankan cache selama key set terbatas; tambahkan eviction hanya jika data profiling menunjukkan kebutuhan.

### ARCH-10 — Character visual rebuild menghapus semua child node

**Severity: P3 — Minor / future regression risk**

**Fakta kode:** Character.dress() menghapus seluruh child dari node Character, kemudian membangun ulang body, anggota tubuh, cape, dan aura.

**Risiko:** jika kelak ditambahkan attachment eksternal, kamera anak, marker, atau komponen gameplay sebagai child, pemanggilan dress() akan ikut menghapusnya.

**Rekomendasi:** pisahkan root visual khusus dan rebuild hanya subtree visual itu. Belum perlu diubah sebelum ada child non-visual yang harus bertahan.

## 4. Peta dependensi antar-script

- main.gd → world.gd, character.gd, items.gd, forge.gd, ui.gd, tex.gd
- world.gd → tex.gd
- character.gd → tex.gd
- forge.gd → items.gd, tex.gd

Peta ini menunjukkan arah dependensi file, bukan seluruh pemanggilan fungsi. Titik yang paling perlu dikurangi adalah hubungan konseptual dua arah antara main dan forge: main mengendalikan lifecycle sekaligus membaca detail internal forge.

## 5. Urutan refactor paling aman

| Tahap | Perubahan yang diusulkan | Alasan | Syarat lanjut |
|---|---|---|---|
| 0 | Bekukan baseline dan jalankan QA inti | Mengetahui perilaku yang harus dipertahankan | Build dan hasil test tercatat |
| 1 | Buat kontrak publik Forge | Coupling tinggi, lingkup relatif kecil | Forge lifecycle test lulus |
| 2 | Validasi fungsi Items dan transaksi forge | Memperkuat batas data | Test resep dan cancel lulus |
| 3 | Pisahkan SaveService | Risiko progres paling besar | Test save/load dan corrupt data lulus |
| 4 | Pisahkan QuestManager atau Progression | Kurangi logika domain di main | Reward dan progress tetap identik |
| 5 | Pisahkan CombatController/target model | Mengurangi kompleksitas loop utama | Combat regression test lulus |
| 6 | Pisahkan HUD update dari state | Mengurangi coupling UI | UI tetap sinkron |
| 7 | Evaluasi world region lifecycle dan cache | Hanya jika profiling menunjukkan kebutuhan | Ada bukti CPU/RAM |

**Aturan refactor:** satu tahap per commit, perubahan perilaku gameplay seminimal mungkin, dan setiap tahap memiliki test regresi. Jangan melakukan rewrite total.

## 6. Hal yang tidak boleh dilakukan dulu

- Jangan membuat framework event bus global hanya karena script mulai banyak.
- Jangan mengganti semua Dictionary menjadi class sekaligus.
- Jangan memindahkan semua fungsi ke Autoload singleton.
- Jangan membuat dependency injection framework untuk prototype ini.
- Jangan mengubah rumus combat, EXP, reward, atau forge dalam commit refactor.
- Jangan mengoptimasi cache atau streaming berdasarkan dugaan tanpa profiling.
- Jangan menambah fitur gameplay saat integritas inti belum teruji.

**Argumen tandingan:** untuk prototype kecil, satu coordinator besar kadang lebih cepat dikembangkan dan lebih mudah diikuti daripada banyak modul. Pemisahan baru bernilai jika batas modul mengurangi risiko nyata. Targetnya bukan jumlah file yang banyak, tetapi kontrak yang jelas dan regresi yang mudah dideteksi.

## 7. Validasi yang belum dilakukan

Semua poin berikut masih NOT RUN:
- Membuka project di Godot dan menjalankan parser/error check.
- Menjalankan startup, forge, combat, quest, dan save/load.
- Memeriksa warning/error runtime.
- Memeriksa apakah semua signal selalu terhubung dan lifecycle node bebas orphan.
- Mengukur startup, RAM, FPS, dan frame-time pada perangkat target.
- Menguji cancel forge saat transisi dan saat aplikasi masuk background.
- Menguji malformed save dan transaksi forge dengan input invalid.

Tidak ada klaim bahwa arsitektur sudah lulus runtime QA.

## 8. Rekomendasi keputusan

Belum ada keputusan desain baru yang diasumsikan. Rekomendasi paling aman adalah mulai dari **Forge API boundary**, karena coupling-nya teridentifikasi jelas dan ruang lingkupnya lebih kecil daripada membongkar main controller. Setelah itu, perkuat validasi data dan SaveService.

## 9. Topik analisis berikutnya

**Dependency & Data Flow Audit** — telusuri siapa pemilik setiap state, siapa yang boleh mengubahnya, kapan event dikirim, bagaimana reward diproses, dan bagaimana satu aksi mengalir melalui sistem sampai tersimpan. Audit ini menjadi peta kontrak sebelum refactor dimulai.
