# Save & Load System — Deep Audit

**Status:** Audit statis selesai; rekomendasi belum menjadi keputusan desain dan belum diimplementasikan.  
**Branch yang diperiksa:** `main`  
**Source revision:** `main.gd` blob `70ef35c45ae399491b69b6720ca0ce5aa853232c`; `project.godot` blob `c3bf1bcc0ace08d76d4555cbd3e0e22bc412b24a`.  
**Metode:** Inspeksi kode `main.gd`, konfigurasi proyek, dan dokumen QA yang ada. Tidak ada eksperimen runtime, akses ke file save perangkat, atau pengujian force-close.  
**Batas:** Dokumen ini memperdalam dan memperbarui audit ringkas di `docs/references/save-load-persistence-data-integrity-analysis.md`; bukan bukti bahwa perilaku runtime sudah lulus QA.

## 1. Ringkasan eksekutif

World Forge menggunakan satu file JSON lokal: `user://save.json`. Fungsi `_save()` menulis progres ke file tersebut, sedangkan `_load()` membaca file saat startup. Pola ini cukup sederhana untuk prototipe offline, tetapi belum memiliki perlindungan terhadap kegagalan tulis, backup, schema version, atau pemulihan save rusak.

**Risiko tertinggi:** penulisan langsung ke satu-satunya file save dengan mode `WRITE`. Jika proses atau filesystem gagal ketika penulisan berlangsung, file utama berpotensi terpotong. Tidak ada backup otomatis yang terlihat di kode.

**Perilaku penting yang memang tampak dari kode:** HP dan posisi tidak disimpan. Pemain ditempatkan di `SPAWN` sebelum `_load()`, lalu HP diisi ke nilai maksimum setelah load. Dengan demikian, sesi baru selalu dimulai dari spawn dengan HP penuh, sementara progres permanen yang ada di payload dipulihkan.

**Kesimpulan:** jangan menambah fitur slot, cloud save, atau penyimpanan seluruh state dunia sekarang. Prioritas teknis yang paling masuk akal adalah menetapkan kontrak data save, menambahkan versioning dan backup/penulisan aman, lalu menguji pemulihan pada Android. Sebelum pengujian yang berpotensi merusak, salin save asli dari perangkat.

## 2. Peta alur save/load saat ini

### Startup

Urutan pada `_ready()`:
1. Bangun environment, world, player, NPC, resource, musuh, dan kamera.
2. Atur posisi awal player ke `SPAWN`.
3. Panggil `_load()`.
4. Setelah load selesai, atur `hp = _max_hp()`.
5. Terapkan kostum hasil load, lalu bangun HUD.

Implikasi: data progres dibaca setelah objek dunia dibuat, tetapi load tidak membangun ulang node dunia berdasarkan save. State resource dan musuh tetap berasal dari spawn awal.

### Save

`_save()` membuka `user://save.json` dengan `FileAccess.WRITE`, lalu menulis hasil `JSON.stringify(...)`. Tidak ada tahap temporary-file, verifikasi hasil tulis, backup, atau pesan error kepada pemain.

Pemanggilan save terlihat pada:
- `allocate_stat()` setelah alokasi stat.
- `_gain_xp()` setelah EXP dan proses level-up.
- `_forged()` setelah material dikurangi dan senjata dibuat.
- `equip()` dan `wear()` setelah pilihan perlengkapan berubah.
- `_impact()` setelah target dikalahkan dan reward diberikan.
- `_talk()` setelah interaksi/kemajuan quest.

Catatan: beberapa aksi memicu save berlapis. Contohnya `_talk()` dapat memanggil `_gain_xp()` (yang menyimpan) lalu memanggil `_save()` lagi. Ini bukan bukti korupsi, tetapi menunjukkan tidak ada satu transaction boundary yang mengelompokkan perubahan progres.

### Load

`_load()`:
1. Kembali jika file tidak ada.
2. Membaca seluruh teks file dan memanggil `JSON.parse_string()`.
3. Kembali jika hasil parse bukan `Dictionary`.
4. Mengisi field yang dikenal dengan default/clamp sederhana.
5. Menerima senjata yang memenuhi pemeriksaan field wajib dan ore yang dikenal.
6. Membatasi indeks senjata terpasang ke rentang `-1..weapons.size()-1`.

Jika file rusak, bukan Dictionary, atau tidak dapat diparse, loader hanya berhenti. Tidak ada fallback ke backup, laporan status, atau pemulihan terarah.

## 3. Kontrak data save yang ditemukan

| Field | Makna | Penanganan load saat ini |
|---|---|---|
| `inv` | Jumlah material | Key yang dikenal diisi dari Dictionary; nilai dikonversi ke integer dan minimum 0 |
| `kills` | Counter kill quest | Key yang dikenal diisi dari Dictionary; nilai dikonversi ke integer dan minimum 0 |
| `quest` | Indeks quest aktif/berikutnya | Dibatasi ke `0..Items.QUESTS.size()` |
| `accepted` | Apakah quest saat ini diterima | True hanya jika nilai JSON benar-benar boolean true |
| `weapons` | Daftar senjata hasil forge | Hanya Dictionary dengan field `name, ore, tier, quality, dmg` dan ore yang dikenal; tier/quality di-clamp |
| `equipped` | Indeks senjata terpasang | Dibatasi ke `-1..jumlah senjata-1` |
| `outfit` | Indeks kostum | Dibatasi ke indeks outfit valid |
| `level` | Level pemain | Minimum 1 |
| `xp` | EXP menuju level berikutnya | Minimum 0 |
| `coins` | Koin | Minimum 0 |
| `stat_points` | Poin status tersisa | Minimum 0; default dihitung dari level |
| `stats` | STR, VIT, AGI | Key yang dikenal di-clamp ke 0–999 |

Field yang tidak dipersistenkan:
- HP saat ini.
- Posisi dan rotasi player.
- Kamera, zoom, yaw/pitch, alat aktif, joystick, cooldown, dan state animasi.
- HP/posisi/timer respawn node resource dan musuh.
- State sementara minigame forge.
- Status dialog/toast dan state UI.

Tidak semua field yang tidak disimpan perlu ditambahkan. Sebagian besar adalah state sesi sementara dan wajar dibangun ulang saat startup.

## 4. Temuan teknis

### SAVE-01 — Tidak ada schema version

**Fakta:** payload tidak memiliki `version` atau `schema_version`.

**Risiko:** perubahan nama field, tipe, atau struktur di masa depan tidak dapat dibedakan dengan tegas antara save lama dan save tidak lengkap. Loader saat ini cenderung mengisi default, sehingga sebagian data bisa hilang diam-diam tanpa jalur migrasi yang eksplisit.

**Rekomendasi:** tambahkan versi skema sebelum memperluas format save. Buat migrasi per versi yang diketahui dan perlakukan versi masa depan yang tidak dikenal sebagai kondisi yang harus ditangani, bukan dipaksa dibaca.

### SAVE-02 — File utama ditulis langsung tanpa transaksi aman

**Fakta:** `FileAccess.open(save_path, FileAccess.WRITE)` menulis langsung ke file utama. Tidak terlihat temporary file, verifikasi JSON hasil tulis, backup, atau mekanisme restore.

**Risiko:** gangguan saat tulis dapat merusak satu-satunya salinan progres. Risiko ini makin relevan pada perangkat dengan ruang penyimpanan terbatas atau proses aplikasi yang dihentikan sistem.

**Rekomendasi:** rancang pola aman: serialisasi payload → tulis ke file sementara → flush/tutup → baca dan validasi hasil sementara → pertahankan backup dari save valid sebelumnya → ganti file utama. Detail operasi rename/replace harus diverifikasi pada versi Godot dan Android target. Jangan mengklaim pola ini atomik sebelum diuji pada perangkat.

### SAVE-03 — Kegagalan tulis tidak ditangani

**Fakta:** jika `FileAccess.open()` gagal, fungsi hanya melewati blok `if f`; tidak ada log, status gagal, retry, atau feedback.

**Risiko:** pemain dapat melanjutkan permainan dengan asumsi progres tersimpan, padahal penyimpanan gagal.

**Rekomendasi:** jadikan fungsi save mengembalikan status sukses/gagal, periksa error penulisan/penutupan sesuai API Godot, dan simpan pesan error yang dapat diperiksa. UI cukup memberi peringatan ketika save gagal; jangan spam notifikasi pada setiap save sukses.

### SAVE-04 — File rusak ditinggalkan tanpa pemulihan

**Fakta:** jika file tidak ada atau hasil parse bukan Dictionary, `_load()` berhenti. Tidak ada backup restore, rename file rusak, atau status load yang dikembalikan ke pemanggil.

**Risiko:** file rusak menyebabkan game berjalan dari default state. Jika save berikutnya kemudian menulis default state, progres lama berpotensi tertimpa.

**Rekomendasi:** bedakan kondisi `NO_SAVE`, `VALID`, `CORRUPT`, `UNSUPPORTED_VERSION`, dan `IO_ERROR`. Jika file utama gagal validasi, coba backup yang telah diverifikasi. Jangan otomatis menimpa file yang gagal dibaca sebelum keputusan pemulihan dibuat.

### SAVE-05 — Validasi field belum membuktikan konsistensi seluruh payload

**Fakta:** loader melakukan beberapa clamp dan pemeriksaan bentuk data, tetapi belum memvalidasi hubungan antar-field.

Contoh invariant yang belum ditegakkan secara eksplisit:
- `xp` seharusnya berada di bawah kebutuhan EXP level saat ini setelah proses level-up selesai.
- `stat_points`, level, dan total stat perlu memiliki aturan hubungan yang jelas. Namun, jangan menganggap total stat harus selalu sama dengan `(level-1)*3`, karena poin dapat tersisa dan kebijakan refund belum didefinisikan.
- `accepted` seharusnya konsisten dengan status quest yang tersedia.
- `equipped` harus menunjuk senjata yang valid, bukan hanya indeks yang berada dalam rentang.
- `tier`, `quality`, `ore`, dan `dmg` pada senjata perlu memiliki aturan validitas yang konsisten dengan resep forge.

**Risiko:** JSON yang valid secara sintaksis masih dapat berisi progres yang tidak masuk akal. Nilai senjata `dmg` saat ini dikonversi menjadi integer tetapi tidak dihitung ulang dari resep. Ini adalah celah integritas data lokal, bukan bukti eksploitasi jarak jauh.

**Rekomendasi:** definisikan validator payload terpisah dari parser. Validasi struktur, rentang, tipe, dan invariant lintas-field. Untuk senjata, tentukan apakah save menyimpan hasil final sebagai sumber kebenaran atau apakah atribut senjata harus direkonstruksi dari komponen resep.

### SAVE-06 — Konversi tipe dan batas nilai belum cukup ketat

**Fakta:** sejumlah field memakai `int(...)` sebelum clamp. Level, XP, coins, dan stat_points tidak memiliki batas atas eksplisit. Damage senjata juga tidak dibatasi rentang yang ditentukan desain.

**Risiko:** data ekstrem atau tipe yang tidak sesuai dapat menghasilkan nilai yang tidak wajar atau perilaku konversi yang sulit diprediksi. Batas atas tidak boleh ditentukan asal-asalan karena level tinggi mungkin memang direncanakan.

**Rekomendasi:** validasi tipe sebelum konversi, tentukan batas yang berasal dari desain dan kapasitas angka, serta tolak atau karantina nilai yang melampaui batas. Jangan menambahkan cap gameplay tanpa persetujuan desain.

### SAVE-07 — Kebijakan HP dan posisi belum dinyatakan sebagai kontrak desain

**Fakta:** keduanya tidak ada di payload. Startup menetapkan posisi ke `SPAWN` dan HP ke `_max_hp()`.

**Dampak:** keluar dari game berfungsi seperti checkpoint desa sekaligus pemulihan HP penuh.

**Argumen penyeimbang:** ini dapat menjadi keputusan desain yang valid dan mengurangi risiko spawn di dalam geometri/area tidak valid. Menyimpan koordinat bebas sekarang justru membuka kasus pemulihan posisi yang lebih kompleks.

**Rekomendasi:** pertahankan perilaku saat ini sampai desain checkpoint diputuskan. Dokumentasikan sebagai aturan eksplisit, bukan dianggap bug. Jika kelak posisi disimpan, gunakan checkpoint/region ID dan validasi walkable, bukan menerima koordinat mentah tanpa pemeriksaan.

### SAVE-08 — State dunia di-reset pada startup

**Fakta:** resource dan musuh dibuat ulang oleh proses pembangunan world; timer respawn dan HP target berada di Dictionary runtime dan tidak masuk payload save.

**Dampak:** node yang sudah habis dikumpulkan atau dikalahkan dapat muncul kembali setelah game dibuka ulang.

**Argumen penyeimbang:** untuk game dengan resource dan musuh yang memang respawn, ini dapat diterima. Menyimpan setiap node dan timer akan menambah ukuran serta kompleksitas tanpa manfaat jelas.

**Rekomendasi:** jangan persistensikan state tiap node sebelum ada kebutuhan gameplay untuk dunia persisten. Jika dibutuhkan, simpan hanya perubahan dunia yang permanen dengan ID stabil, bukan seluruh state runtime.

### SAVE-09 — Save dipanggil dari beberapa domain dan dapat berulang

**Fakta:** fungsi domain seperti `_gain_xp()`, `_talk()`, `_impact()`, forge, equip, dan outfit dapat memanggil `_save()`. Satu aksi dapat menyebabkan lebih dari satu penulisan.

**Risiko:** tanggung jawab persistensi tersebar dan sulit memastikan satu aksi kompleks disimpan sebagai satu unit konsisten. Saat ini tidak ada transaksi yang mengelompokkan konsumsi bahan, pembuatan senjata, reward EXP, dan auto-equip.

**Rekomendasi:** pada refactor berikutnya, pisahkan pembuatan snapshot payload dari mekanisme tulis. Domain gameplay mengubah state; satu lapisan persistence menyimpan snapshot yang sudah tervalidasi. Tambahkan debounce/batching hanya jika kebutuhan dan konsistensinya jelas—jangan menunda save penting tanpa perlindungan saat aplikasi ditutup.

### SAVE-10 — Tidak ada bukti runtime untuk reliabilitas Android

**Fakta:** audit ini tidak menjalankan pengujian save/load di perangkat. Dokumen QA yang ada masih menandai pengujian save sebagai belum dijalankan.

**Belum diketahui:**
- Apakah file tetap valid setelah force-close pada berbagai titik.
- Bagaimana perilaku saat storage hampir penuh.
- Apakah backup/rename/replace bekerja konsisten pada Android 9.
- Apakah aplikasi benar-benar memulihkan progres setelah restart.
- Apakah file save perangkat pengguna sudah pernah dicadangkan.

**Rekomendasi:** semua hal tersebut harus diuji dengan profil uji dan salinan save. Jangan menjalankan tes file rusak atau penghapusan pada save utama.

## 5. Rancangan kontrak save yang direkomendasikan

Ini rancangan teknis awal, bukan implementasi yang sudah disetujui:

- `schema_version`: integer versi format.
- `saved_at`: timestamp untuk diagnosis dan pemilihan backup, bukan sumber progres.
- `player`: level, xp, coins, stat_points, stats, serta kebijakan HP/checkpoint bila sudah diputuskan.
- `inventory`: material.
- `progress`: quest ID/status dan kill counter yang memang dibutuhkan.
- `equipment`: weapons dan equipped weapon ID/index yang tervalidasi, outfit.
- `integrity`: opsional checksum untuk mendeteksi perubahan/kerusakan tak sengaja; checksum bukan proteksi anti-cheat jika pemain mengontrol file lokal.

Perubahan nama/kelompok field tidak perlu dilakukan sekaligus. Yang penting adalah versioning dan validator dapat ditambahkan dengan migrasi aman dari format saat ini.

## 6. Prioritas pengerjaan yang disarankan

| Urutan | Pekerjaan | Alasan | Gate selesai |
|---|---|---|---|
| P0 | Konfirmasi dan cadangkan save asli perangkat | Hindari kehilangan progres ketika tes negatif | Salinan tersimpan di luar file utama dan dapat diidentifikasi |
| P1 | Definisikan schema version + payload validator | Menjadi fondasi perubahan format berikutnya | Save saat ini dapat dibaca/migrasi; data invalid ditolak dengan jelas |
| P1 | Implementasikan backup dan safe-write | Mengurangi risiko satu file rusak menjadi kehilangan progres | Simulasi gagal tulis dan pemulihan backup lulus |
| P1 | Perjelas hasil load dan error reporting | Hindari fallback diam-diam | Status load membedakan file baru, valid, rusak, versi tak didukung, dan I/O error |
| P2 | Kelompokkan save per transaksi domain | Mengurangi penulisan berulang dan state setengah tersimpan | Aksi forge/quest/reward tersimpan sebagai snapshot konsisten |
| P2 | Putuskan HP/checkpoint dan kebijakan persistensi world | Menetapkan perilaku gameplay | Aturan tertulis dan test case acceptance disetujui |
| P2 | Jalankan regression QA Android | Membuktikan perilaku nyata | SAVE-01 s.d. SAVE-10 memiliki hasil dan bukti |

**Tidak direkomendasikan sekarang:** cloud sync, banyak slot, database, rollback historis, atau menyimpan seluruh state setiap objek dunia.

## 7. Test plan khusus Save/Load

Semua kasus di bawah berstatus **NOT RUN** sampai diuji. Jalankan pada save salinan, bukan satu-satunya save utama.

| ID | Prioritas | Skenario | Kriteria lulus |
|---|---|---|---|
| PERSIST-01 | P1 | Fresh install tanpa file save | Game memulai progres default tanpa error |
| PERSIST-02 | P1 | Progres material, senjata, quest, level, EXP, koin, dan stat; restart normal | Seluruh field permanen pulih sesuai snapshot terakhir |
| PERSIST-03 | P2 | HP tidak penuh dan player jauh dari spawn; restart | HP penuh dan posisi spawn sesuai kebijakan saat ini |
| PERSIST-04 | P1 | File kosong atau JSON terpotong | Tidak crash; status corrupt dikenali; file tidak ditimpa otomatis |
| PERSIST-05 | P1 | JSON valid tetapi root bukan Dictionary | Ditangani sebagai format tidak valid |
| PERSIST-06 | P1 | Field hilang atau tipe salah | Validator menerapkan aturan yang terdokumentasi; tidak ada progres liar |
| PERSIST-07 | P1 | Angka negatif dan angka ekstrem pada setiap field | Ditolak atau dinormalisasi sesuai batas yang disetujui |
| PERSIST-08 | P1 | Senjata dengan ore/tier/quality/damage tidak konsisten | Data invalid tidak masuk inventory/equipment |
| PERSIST-09 | P1 | Equipped index negatif, terlalu besar, dan daftar senjata kosong | Load aman; tidak ada akses indeks invalid |
| PERSIST-10 | P1 | File utama corrupt dengan backup valid tersedia | Backup dipulihkan tanpa menghapus bukti file utama |
| PERSIST-11 | P1 | Simulasikan kegagalan tulis/ruang hampir penuh pada salinan | Save lama tetap dapat dipulihkan dan kegagalan dilaporkan |
| PERSIST-12 | P1 | Force-close pada waktu berbeda di sekitar save | File utama atau backup tetap valid; tidak ada silent reset |
| PERSIST-13 | P2 | Load save versi lama | Migrasi eksplisit berhasil atau versi ditolak dengan pesan aman |
| PERSIST-14 | P2 | Buka/tutup game berulang 10+ siklus | Data tidak berubah tanpa aksi gameplay |
| PERSIST-15 | P2 | Kumpulkan/kill/forge/turn-in quest lalu restart setelah tiap aksi | Setiap transaksi permanen konsisten dan tidak memberi reward ganda |

## 8. Prasyarat keamanan pengujian perangkat

Sebelum PERSIST-04, PERSIST-07, PERSIST-08, PERSIST-10, PERSIST-11, atau PERSIST-12:
1. Buat salinan file save asli melalui metode yang tersedia pada perangkat.
2. Pastikan salinan berada terpisah dari file aktif.
3. Gunakan salinan untuk manipulasi/tes negatif.
4. Jangan hapus atau mengganti save utama sampai backup dapat dipulihkan dan proses restore terbukti.

Audit ini tidak memiliki akses ke `user://save.json` pada HP pengguna. Karena itu, status backup perangkat tetap **BELUM DIVERIFIKASI**.

## 9. Keputusan yang masih terbuka

1. Apakah keluar dari game memang selalu memulihkan HP penuh?
2. Apakah kembali ke desa saat startup merupakan checkpoint resmi?
3. Apakah resource/musuh harus respawn ulang setelah restart, atau sebagian perubahan dunia harus persisten?
4. Apakah senjata yang dimuat harus dipercaya sebagai snapshot hasil forge, atau atributnya harus divalidasi/dihitung ulang dari resep?
5. Batas maksimum level, koin, EXP, stat, dan damage yang masuk akal menurut desain belum ditentukan.

Tidak ada keputusan di atas yang diasumsikan telah disetujui.

## 10. Status akhir audit

- **Audit kode statis:** selesai untuk alur `_save()` dan `_load()` yang ada di `main.gd`.
- **Implementasi perubahan:** belum dilakukan.
- **Backup/restore perangkat:** belum diverifikasi.
- **Pengujian force-close/storage penuh/file corrupt:** belum dijalankan.
- **Optimisasi FPS/render:** tidak termasuk scope audit ini dan tetap ditunda sesuai keputusan proyek.

**Langkah engineering berikutnya:** implementasi schema version, validator, safe-write, dan backup sebagai satu pekerjaan persistence yang terukur—tetapi mulai hanya setelah save asli perangkat dicadangkan.