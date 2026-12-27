# Runtime QA & Test Plan

**Status:** Test plan/reference. Belum dieksekusi di runtime.  
**Branch sumber:** `main`  
**Tanggal penyusunan:** 2026-12-27  
**Tujuan:** Mengubah temuan audit statis menjadi pengujian yang dapat diulang, dengan hasil yang diharapkan dan kriteria lulus/gagal.  
**Batas:** Tidak ada kode gameplay atau aset yang diubah dalam pekerjaan ini.

## 1. Cara menggunakan dokumen

1. Jalankan build yang sesuai dengan commit branch `main` yang sedang diuji.
2. Catat commit/build ID, perangkat, resolusi, FPS, dan apakah save lama atau save baru digunakan.
3. Buat salinan `user://save.json` sebelum pengujian yang mengubah progres.
4. Jalankan satu test case dalam satu waktu; jangan mencampur hasil beberapa kasus.
5. Catat hasil aktual, bukti (video/log/screenshot), dan status: **PASS**, **FAIL**, **BLOCKED**, atau **NOT RUN**.
6. Jika gagal, buat issue dengan langkah reproduksi. Jangan langsung mengubah formula sebelum hasil dan expected behavior disepakati.

**Penting:** nilai expected di bawah adalah pemeriksaan terhadap perilaku yang saat ini dimaksudkan/tercatat, bukan persetujuan bahwa semua perilaku tersebut adalah desain final.

## 2. Prioritas dan definisi severity

| Severity | Makna |
|---|---|
| P0 — Blocker | Progres hilang/rusak secara luas, crash, atau loop utama tidak dapat dimainkan |
| P1 — Critical | Progres/pertarungan dapat rusak secara signifikan atau keseimbangan inti runtuh |
| P2 — Major | Sistem penting tidak konsisten, reward salah, atau alur utama membingungkan |
| P3 — Minor | Masalah UI, feedback, atau kasus tepi dengan dampak terbatas |
| P4 — Observation | Perilaku perlu diputuskan/diukur; belum tentu bug |

## 3. Setup dan data uji

### Perangkat/build
Catat:
- Commit SHA dan versi APK.
- Model perangkat, versi Android, resolusi, orientasi.
- FPS rata-rata dan apakah terjadi stutter/crash.
- Save baru atau save hasil progres.
- Kondisi jaringan tidak relevan untuk loop offline, tetapi catat bila build memiliki dependensi eksternal.

### Profil karakter uji
Siapkan atau buat save terpisah untuk:
- **Fresh:** level 1, STR/VIT/AGI 0, tanpa senjata.
- **STR-heavy:** mayoritas/semua poin ke STR.
- **VIT-heavy:** mayoritas/semua poin ke VIT.
- **AGI-heavy:** mayoritas/semua poin ke AGI.
- **Balanced:** pembagian poin relatif merata.
- **High-level:** save uji khusus untuk menguji batas nilai dan interaksi level tinggi.

Jangan gunakan satu-satunya save utama untuk pengujian negatif atau manipulasi file.

## 4. Test cases

### A. Startup, save, dan pemulihan

| ID | Prioritas | Langkah | Hasil yang diharapkan | Kriteria gagal |
|---|---|---|---|---|
| SAVE-01 | P1 | Jalankan game tanpa file save | Game membuat sesi baru, level 1, inventory kosong, quest awal tersedia | Crash, nilai null, atau progres tidak terinisialisasi |
| SAVE-02 | P1 | Kumpulkan material, dapatkan EXP/koin, alokasikan stat, lalu tutup dan buka game | Semua field yang tercakup save kembali sesuai nilai terakhir | Material, EXP, koin, stat, atau quest hilang/berubah |
| SAVE-03 | P2 | Tutup game ketika HP tidak penuh, lalu buka lagi | Sesuai kode sekarang, HP diisi penuh setelah load | HP menjadi nilai acak/di luar 0..max HP |
| SAVE-04 | P2 | Pindah jauh dari desa, tutup, lalu buka game | Sesuai kode sekarang, posisi kembali ke SPAWN | Posisi di luar area, jatuh, atau spawn tidak konsisten |
| SAVE-05 | P1 | Hapus/ubah satu field opsional pada salinan save, lalu load | Field yang hilang memakai default aman; game tetap berjalan | Crash atau nilai tak terduga |
| SAVE-06 | P1 | Uji JSON rusak pada salinan save | Game mengabaikan save tidak valid dan memulai keadaan aman; kegagalan tidak membuat crash | Crash, softlock, atau data baru langsung tertimpa tanpa penanganan |
| SAVE-07 | P1 | Uji tipe salah: string untuk level, array untuk stats, angka negatif untuk inventory | Nilai invalid ditangani secara aman dan konsisten | Cast menghasilkan progres tidak masuk akal atau crash |
| SAVE-08 | P1 | Uji level/XP/stat/stat_points yang saling tidak konsisten | Load menerapkan aturan validasi yang ditetapkan; saat ini belum ada invariant lengkap | XP/level/stat menjadi state yang tidak dapat dijelaskan |
| SAVE-09 | P1 | Ubah damage senjata pada salinan save tanpa mengubah tier/quality, lalu load | QA mencatat apakah damage tidak sesuai resep; perilaku saat ini menerima angka tersimpan | Nilai tidak tervalidasi dan memberi damage tidak sah; catat sebagai temuan integritas |
| SAVE-10 | P2 | Uji equipped index -1, sangat besar, dan weapons kosong | Index dibatasi ke -1 atau indeks senjata yang valid | Error saat menyerang atau membaca senjata |

**Catatan:** SAVE-09 adalah uji integritas save lokal. Untuk game offline single-player, ini mungkin bukan blocker. Jika kelak ada kompetisi atau multiplayer, data client tidak boleh menjadi sumber progres tepercaya.

### B. EXP dan level

| ID | Prioritas | Langkah | Hasil yang diharapkan | Kriteria gagal |
|---|---|---|---|---|
| XP-01 | P1 | Dapatkan EXP di bawah ambang level | EXP bertambah tepat sesuai sumber; level tidak berubah | EXP salah atau level naik sebelum ambang |
| XP-02 | P1 | Dapatkan EXP tepat sampai ambang | Level naik satu, sisa EXP benar, +3 stat points | Poin/level/sisa EXP salah |
| XP-03 | P1 | Berikan EXP cukup untuk beberapa level sekaligus pada save uji | Loop level-up menaikkan level berulang dan memberi 3 poin per level | Hanya satu level dihitung atau poin hilang |
| XP-04 | P2 | Bandingkan EXP dari semua aktivitas | Nilai cocok dengan tabel reward di audit sistem | Ada reward yang hilang/terhitung dua kali |
| XP-05 | P2 | Catat durasi gathering, kill, forge, dan perjalanan untuk sesi terukur | Data EXP/menit dapat dihitung tanpa mengabaikan waktu tunggu/perjalanan | Kesimpulan farming dibuat dari angka nominal saja |

**Nilai acuan saat ini:** kayu/batu 8 EXP; besi 12; emas 16; kristal 20; Inti Bara 24; Slime 10; Golem Gua 15; boss 100; forge 20–40; quest 50–130 tergantung tahap. Verifikasi ulang terhadap source jika angka berubah.

### C. Stat dan combat balance

| ID | Prioritas | Langkah | Hasil yang diharapkan | Kriteria gagal |
|---|---|---|---|---|
| STAT-01 | P1 | Alokasikan 1 STR, serang musuh dengan senjata yang sama | Damage bertambah tepat 1 dibanding sebelum alokasi | Damage tidak sesuai formula |
| STAT-02 | P1 | Alokasikan 1 VIT | Max HP bertambah 2 dan current HP bertambah 2 tanpa melewati max HP | HP melebihi maksimum atau max HP salah |
| STAT-03 | P2 | Alokasikan 1 AGI, ukur kecepatan gerak | Kecepatan bertambah 0.08 dari nilai sebelumnya | Perubahan tidak sesuai formula |
| STAT-04 | P1 | Bandingkan STR-heavy, VIT-heavy, AGI-heavy, dan balanced pada musuh yang sama | Hit-to-kill, survival time, dan damage diterima tercatat konsisten | Satu build tak dapat diuji atau damage tidak konsisten |
| COMBAT-01 | P1 | Serang musuh di dalam dan di luar jarak hit | Hanya target valid dalam jarak impact menerima damage | Target jauh/invalid terkena hit |
| COMBAT-02 | P1 | Bunuh Slime, Golem Gua, dan boss; catat HP dan reward | Reward dan respawn sesuai data musuh | Reward salah, ganda, atau musuh tidak respawn |
| COMBAT-03 | P2 | Dekati musuh, keluar dari radius aggro, lalu kembali | Musuh mengejar dalam radius 7 unit dan kembali ke home ketika jauh | Musuh tersangkut atau mengejar tanpa batas |
| COMBAT-04 | P1 | Biarkan HP pemain mencapai nol | Pemain pulih ke max HP dan kembali ke SPAWN; tidak ada progres yang hilang | Crash, karakter tertinggal dalam state menyerang, atau progres berubah tak semestinya |
| COMBAT-05 | P2 | Buka bag/forge saat musuh dekat | Musuh tidak memberi damage ketika bag/forge terbuka sesuai kondisi kode | HP terus berkurang saat UI tersebut aktif |
| COMBAT-06 | P1 | Uji STR tinggi melawan seluruh roster | Catat hit-to-kill aktual dan apakah boss masih memberi tantangan | Temuan: musuh/boss dapat dikalahkan satu hit terlalu dini atau tidak sesuai tujuan desain |

**Perhatian khusus:** formula STR tidak memiliki cap runtime, sedangkan HP musuh tetap. Jangan menyimpulkan masalah hanya dari hitungan teori; jalankan profil uji dan rekam hasil.

### D. Gathering dan respawn

| ID | Prioritas | Langkah | Hasil yang diharapkan | Kriteria gagal |
|---|---|---|---|---|
| GATH-01 | P2 | Kumpulkan satu node tiap jenis | Satu node memberi satu item dan EXP sesuai tier setelah HP habis | Item/EXP lebih dari sekali atau tidak diberikan |
| GATH-02 | P2 | Pukul node dengan tool yang sesuai dan tidak sesuai | Perilaku sesuai implementasi saat ini: tiap impact gathering mengurangi 1 HP; tool tidak memberi bonus damage | Node menerima damage ganda/negatif |
| GATH-03 | P2 | Habisakan node lalu tunggu 8 detik | Node muncul kembali dengan HP penuh di home position | Node hilang permanen, muncul ganda, atau HP tidak pulih |
| GATH-04 | P2 | Keluar jauh dari node selama respawn | Node kembali aktif dan terlihat ketika wilayah dimuat/terlihat | Node aktif tetapi tidak dapat ditemukan/interaksi |
| GATH-05 | P3 | Uji node di batas area dan dekat obstacle | Node dapat dipukul tanpa membuat pemain terjebak | Collision/posisi menghalangi akses |

### E. Forge dan konsumsi material

| ID | Prioritas | Langkah | Hasil yang diharapkan | Kriteria gagal |
|---|---|---|---|---|
| FORGE-01 | P1 | Buka forge dengan kurang dari 3 ore | Pemain tidak dapat memulai resep; inventory tidak berubah | Forge menerima bahan yang tidak dimiliki |
| FORGE-02 | P1 | Pilih tiga ore valid | Pilihan tidak melebihi jumlah inventory | Bahan terpilih melebihi stok |
| FORGE-03 | P1 | Pilih tiga bahan lalu tekan Cancel sebelum Ambil | Forge tertutup dan material belum dikonsumsi | Material hilang sebelum hasil diterima |
| FORGE-04 | P1 | Selesaikan minigame dan tekan Ambil | Tepat tiga ore dikonsumsi, satu senjata ditambahkan, EXP 20–40 diberikan sekali | Bahan terpotong ganda, senjata ganda, atau EXP ganda |
| FORGE-05 | P2 | Uji campuran ore dengan tier berbeda | Tier hasil sesuai pembulatan rata-rata tier tiga bahan | Tier atau ore dominan salah |
| FORGE-06 | P2 | Uji kombinasi tie untuk ore dominan | Tie memilih ore tier lebih tinggi sesuai fungsi forge | Nama/ore utama tidak konsisten |
| FORGE-07 | P2 | Uji score 0.449, 0.45, 0.749, 0.75, dan 1.0 | Kualitas berpindah pada threshold yang tepat | Kualitas salah di batas threshold |
| FORGE-08 | P2 | Selesaikan tahap tuang dengan menahan sampai penuh dan dengan melepas pada nilai berbeda | Score tuang sesuai desain yang ditetapkan; rekam perbedaan jalur penuh vs pelepasan manual | Jalur penuh selalu mendapat score 0.2 padahal UI/tujuan desain menjanjikan kualitas lebih tinggi |
| FORGE-09 | P2 | Ulangi forge beberapa kali, termasuk cancel dan buka ulang | State tahap, score, dan bahan ter-reset dengan benar | Score/hit/bahan dari percobaan lama terbawa |
| FORGE-10 | P2 | Hasilkan senjata damage lebih rendah, sama, dan lebih tinggi dari senjata terpasang | Auto-equip mengikuti aturan saat ini: equip bila belum ada senjata atau damage baru >= damage saat ini | Index equipped salah atau senjata yang dipakai tidak cocok |

**Kandidat investigasi khusus dari source:** ketika tahap tuang mencapai nilai penuh, `_poured(0.2)` dipanggil langsung. Jika pemain melepas input lebih awal, score dihitung dari posisi saat dilepas. Ini perlu diuji sebagai perilaku minigame; belum dinyatakan bug sampai target desain kualitas tuang diputuskan.

### F. Quest dan reward

| ID | Prioritas | Langkah | Hasil yang diharapkan | Kriteria gagal |
|---|---|---|---|---|
| QUEST-01 | P1 | Jalankan lima quest dari awal secara berurutan | Urutan, jumlah target, reward, dan unlock sesuai data quest | Quest lompat, terkunci permanen, atau reward salah |
| QUEST-02 | P2 | Kumpulkan bahan sebelum menerima quest bahan | Progress langsung terpenuhi karena quest membaca inventory saat ini | Perilaku berbeda dari keputusan desain yang telah ditetapkan |
| QUEST-03 | P2 | Tempa pedang sebelum menerima quest forge | Progress terpenuhi jika total senjata sudah >= 1 | Progress tidak sesuai aturan count weapon |
| QUEST-04 | P1 | Bunuh Slime/boss sebelum quest terkait diterima, lalu sesudah diterima | Kill sebelum quest tidak dihitung; kill saat quest aktif dihitung | Kill counter bertambah ketika quest tidak cocok/aktif |
| QUEST-05 | P1 | Turn-in quest bahan | Bahan yang dibutuhkan dikonsumsi tepat sekali; quest maju satu tahap | Bahan hilang ganda atau quest tidak maju |
| QUEST-06 | P2 | Selesaikan quest ketika HP tidak penuh | HP pulih ke max HP sesuai implementasi saat ini | HP tidak pulih atau melebihi max |
| QUEST-07 | P2 | Tutup/buka game setelah menerima quest dan setelah turn-in | Quest index dan accepted state pulih dengan benar | Quest kembali/maju tanpa tindakan pemain |

### G. UI, input, dan sesi perangkat

| ID | Prioritas | Langkah | Hasil yang diharapkan | Kriteria gagal |
|---|---|---|---|---|
| UI-01 | P2 | Uji HUD pada resolusi layar target dan orientasi yang didukung | HP, EXP, quest, action button, dan bag tetap terlihat | Elemen penting keluar layar/tertutup |
| UI-02 | P2 | Buka/tutup bag pada tiap tab setelah perubahan inventory/stat | Angka dan daftar sesuai state terbaru | UI menampilkan data lama |
| UI-03 | P2 | Gunakan joystick sambil menggeser kamera dengan jari lain | Gerak dan kamera tidak saling mengambil input | Kontrol macet atau salah arah |
| UI-04 | P2 | Gunakan tombol aksi dekat NPC, resource, dan musuh | Konteks aksi sesuai target terdekat yang valid | Aksi salah target |
| UI-05 | P3 | Periksa toast/dialog saat combat dan saat bag/forge terbuka | Pesan penting terbaca dan tidak menghalangi input | Informasi tertutup atau tidak muncul |
| UI-06 | P2 | Uji forge pada layar kecil | Picker, tombol tahap, dan Cancel dapat disentuh | Tombol keluar layar atau tidak dapat dijangkau |

### H. Performa dan stabilitas

| ID | Prioritas | Langkah | Hasil yang diharapkan | Kriteria gagal |
|---|---|---|---|---|
| PERF-01 | P1 | Jalankan sesi 15 menit dengan eksplorasi, combat, gathering, dan forge | Tidak crash, tidak ada penurunan performa progresif yang parah | Crash, freeze, atau FPS turun terus |
| PERF-02 | P2 | Lakukan banyak hit dan kill berulang | Efek sementara dibersihkan setelah tween selesai | Node efek menumpuk tanpa batas |
| PERF-03 | P2 | Masuk/keluar area berkali-kali | Visibilitas wilayah stabil, tidak ada node duplikat | Objek terus bertambah atau hilang permanen |
| PERF-04 | P2 | Buka forge berulang kali lalu Cancel | Stage lama dibersihkan dan tidak tertinggal | Stage/efek menumpuk atau kamera tidak kembali |
| PERF-05 | P2 | Ukur startup pada fresh install dan save besar | Waktu startup dan penggunaan memori tercatat | Startup memburuk tajam seiring ukuran save |

## 5. Pengukuran wajib untuk balancing

Jangan hanya menulis “terasa mudah/sulit”. Catat metrik berikut:

| Metrik | Cara mencatat |
|---|---|
| Hits-to-kill | Jumlah impact valid sampai musuh kalah |
| Time-to-kill | Detik dari hit pertama sampai musuh kalah |
| Damage received | Total HP pemain yang hilang dalam encounter |
| Survival time | Durasi sampai pemain kalah pada encounter terkontrol |
| EXP/minute | EXP yang didapat dibagi total waktu aktivitas termasuk perjalanan/waiting |
| Coins/minute | Koin yang didapat dibagi total waktu aktivitas |
| Material/minute | Material bersih yang diperoleh dibagi total waktu |
| Forge efficiency | Damage senjata dan EXP hasil dibanding ore serta waktu yang dipakai |
| Respawn uptime | Waktu node/musuh tidak tersedia dibanding waktu sesi |
| Save reliability | Jumlah siklus save/load berhasil dari total percobaan |

## 6. Urutan eksekusi yang disarankan

1. **Gate 1 — Progress integrity:** SAVE-01 sampai SAVE-10, XP-01 sampai XP-03, QUEST-07.
2. **Gate 2 — Core combat:** STAT-01 sampai STAT-04 dan COMBAT-01 sampai COMBAT-06.
3. **Gate 3 — Resource and forge economy:** GATH-01 sampai GATH-05 dan FORGE-01 sampai FORGE-10.
4. **Gate 4 — Quest flow:** QUEST-01 sampai QUEST-06.
5. **Gate 5 — Mobile usability and stability:** UI-01 sampai UI-06 dan PERF-01 sampai PERF-05.
6. Baru setelah gate relevan lulus, tentukan perubahan desain dan implementasi.

P0/P1 yang gagal harus ditangani sebelum fitur baru ditambahkan. P2/P3 dapat diprioritaskan berdasarkan dampak nyata dan cakupan perangkat.

## 7. Template laporan hasil

Salin format ini untuk setiap kasus:

| Field | Isi |
|---|---|
| Test ID | Contoh: FORGE-08 |
| Build/commit | SHA yang diuji |
| Device | Model + Android + resolusi |
| Save profile | Fresh / STR-heavy / lainnya |
| Status | PASS / FAIL / BLOCKED / NOT RUN |
| Actual result | Apa yang benar-benar terjadi |
| Evidence | Screenshot/video/log |
| Reproducibility | Selalu / kadang / sekali |
| Severity | P0–P4 |
| Notes | Kondisi tambahan |

## 8. Temuan yang wajib diuji lebih dulu

Urutan paling bernilai berdasarkan audit statis:
1. **STAT-01/COMBAT-06:** STR dan HP musuh tetap.
2. **SAVE-08/SAVE-09:** konsistensi stat/XP/weapon damage saat load.
3. **FORGE-03/FORGE-04/FORGE-08:** konsumsi bahan, reward sekali saja, dan score tahap tuang.
4. **XP-05:** EXP per menit dari gathering, combat, dan forge.
5. **QUEST-02/QUEST-03/QUEST-04:** perbedaan hitungan inventory, jumlah senjata, dan kill aktif.
6. **PERF-01/PERF-04:** stabilitas sesi panjang dan cleanup stage forge.

## 9. Batas dan status

Dokumen ini adalah rencana QA, bukan hasil QA. Tidak ada test case yang diklaim PASS atau FAIL karena build tidak dijalankan di perangkat dalam audit ini. Expected behavior yang masih merupakan keputusan desain harus disepakati sebelum dijadikan acceptance criteria final.

**Tidak ada kode gameplay, aset, formula, atau save pemain yang diubah.**

## 10. Topik berikutnya

**Architecture & Code Quality Audit** — petakan tanggung jawab antar-script, coupling, duplikasi state, lifecycle node, error handling, dan titik rawan regresi. Tujuannya menentukan struktur perbaikan yang paling aman sebelum perubahan sistem dilakukan.
