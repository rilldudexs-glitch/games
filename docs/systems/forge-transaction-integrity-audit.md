# Forge Transaction Integrity — Deep Audit

**Status:** Audit statis selesai; tidak ada kode gameplay yang diubah. Rekomendasi belum dianggap keputusan desain.  
**Branch:** `main`  
**Source revisions:** `forge.gd` blob `54dc6c52fa9d7e1cfc2dc4863cb5fbe9fd4b28f1`; `main.gd` blob `70ef35c45ae399491b69b6720ca0ce5aa853232c`; `items.gd` blob `8d3839b177a7828c9f8a871e997693e6b393ba2f`.  
**Metode:** inspeksi statis alur pembukaan forge, pemilihan material, minigame, hasil, pembatalan, callback, reward, dan save. Tidak ada pengujian runtime atau manipulasi save perangkat.

## 1. Ringkasan

Forge saat ini menggunakan pola dua tahap:
1. `forge.gd` memilih tiga material dan menjalankan minigame tanpa mengurangi inventory.
2. Setelah pemain menekan **Ambil**, Forge mengirim sinyal `done(ores, score)`; `main.gd` mengurangi material, membuat senjata, memberi EXP, dan menyimpan progres.

Pemisahan ini punya dasar yang baik: pembatalan sebelum hasil tidak mengonsumsi material. Namun, batas transaksi belum kuat. Callback utama mempercayai data yang dikirim Forge tanpa validasi ulang, dan penyimpanan terjadi dua kali pada jalur sukses karena `_gain_xp()` menyimpan sebelum auto-equip selesai.

**Prioritas tertinggi:** validasi ulang input dan jumlah material di sisi pemilik inventory (`main.gd`), lalu jadikan commit hasil forge satu operasi yang tidak dapat diterapkan dua kali. Jangan mengubah formula resep, score, kualitas, damage, atau reward dalam pekerjaan hardening ini.

## 2. Alur aktual

### Membuka sesi

- `main.gd::_start_forge()` mengatur posisi/animasi karakter lalu memanggil `forge.open(inv)`.
- `forge.gd::open(materials)` menyimpan referensi Dictionary inventory pada `inv`, mengosongkan `ores` dan `scores`, mengatur `step = "pilih"`, membangun stage, lalu menampilkan UI.
- Sebelum membuka forge, `act()` hanya memeriksa apakah total material pada `Items.ORES` sekurangnya tiga.

### Memilih material

- `pick(o)` hanya menerima input ketika `step == "pilih"`.
- Fungsi memeriksa `inv[o] - ores.count(o) > 0`, sehingga material yang sama tidak dapat dipilih melebihi stok yang terlihat.
- Ketika tiga pilihan terkumpul, sesi berpindah ke tahap lebur.
- Inventory belum dikurangi pada tahap ini.

### Minigame dan hasil

- Minigame mencatat score lebur/tuang dan pukulan.
- `_result()` menghitung preview dengan `Items.forge(ores, _total())`.
- Tombol **Ambil** memanggil `finish()`.
- `finish()` menyalin `ores`, menghitung score lagi, memanggil `close()`, lalu memancarkan `done(used, score)`.
- `main.gd` menghubungkan sinyal `forge.done` ke `_forged`.

### Commit di main

`main.gd::_forged(ores, score)` saat ini:
1. Mengurangi inventory satu per satu untuk setiap item dalam `ores`.
2. Membuat Dictionary senjata melalui `Items.forge(ores, score)`.
3. Menambahkan senjata ke `weapons`.
4. Memanggil `_gain_xp()`, yang menyimpan save.
5. Melakukan auto-equip jika senjata baru lebih kuat atau belum ada senjata terpasang.
6. Memperbarui tampilan alat/hotbar.
7. Memanggil `_save()` lagi.

## 3. Temuan

### FORGE-01 — Callback commit mempercayai payload tanpa validasi ulang

**Fakta:** `_forged()` tidak memeriksa bahwa `ores.size() == 3`, semua key ada di `Items.ORES`, score berada pada rentang 0–1, atau stok inventory masih mencukupi. Ia langsung mengurangi inventory lalu memanggil `Items.forge()`.

**Risiko:** jika callback dipanggil dengan payload invalid, material dapat menjadi negatif atau kalkulasi resep dapat mengakses data yang tidak valid. Jalur UI normal saat ini membatasi pilihan, tetapi batas transaksi seharusnya tetap memvalidasi input pada sisi pemilik inventory.

**Rekomendasi:** tambahkan validator di `main.gd` sebelum perubahan state. Validasi tepat tiga ore yang dikenal, jumlah per ore tidak melebihi stok, dan score finite dalam rentang 0–1. Jika gagal, batalkan seluruh operasi tanpa mutasi inventory, senjata, EXP, atau save.

### FORGE-02 — Tidak ada perlindungan eksplisit terhadap commit ganda

**Fakta:** `finish()` tidak memeriksa bahwa `step == "hasil"` dan tidak memiliki flag sesi yang sudah di-commit. Ia menutup UI dan memancarkan `done` setiap kali dipanggil.

**Risiko:** jalur UI normal menyembunyikan panel setelah satu klik, sehingga tidak ada bukti bahwa pemain dapat dengan mudah memicu duplikasi. Namun, metode publik tanpa guard tetap dapat memancarkan hasil lebih dari sekali jika dipanggil ulang oleh jalur lain atau perubahan UI di masa depan. Callback `_forged()` juga tidak memiliki token/ID sesi untuk menolak pengulangan.

**Rekomendasi:** buat penyelesaian sesi idempotent: hanya sesi aktif di tahap hasil yang boleh selesai, tandai selesai sebelum sinyal dipancarkan, dan pastikan satu sesi menghasilkan maksimal satu callback commit. Di sisi main, validasi payload tetap wajib; guard pada UI saja tidak cukup.

### FORGE-03 — Penulisan save terjadi di tengah transaksi

**Fakta:** `_forged()` memanggil `_gain_xp()`; fungsi tersebut langsung memanggil `_save()`. Setelah itu `_forged()` mungkin mengubah `equipped`, lalu menyimpan lagi.

**Risiko:** snapshot pertama sudah memuat material yang dikurangi, senjata baru, dan EXP, tetapi dapat belum memuat auto-equip. Jika proses berhenti setelah snapshot pertama, hasil utama tidak hilang, tetapi keadaan akhir transaksi tidak sepenuhnya tercermin (senjata baru mungkin tidak terpasang otomatis).

**Rekomendasi:** pisahkan pemberian EXP dari persistensi. Buat operasi reward yang mengubah state tanpa menyimpan, lalu simpan satu snapshot setelah seluruh perubahan forge (material, weapon, EXP/level-up, auto-equip) selesai dan tervalidasi. Perubahan ini harus menjaga pesan UI dan formula level-up yang ada.

### FORGE-04 — Preview dan commit menghitung resep pada dua tempat

**Fakta:** `_result()` menghitung preview melalui `Items.forge()`; `main.gd::_forged()` menghitung ulang senjata dengan fungsi yang sama berdasarkan `ores` dan `score`.

**Risiko:** saat ini formula deterministik, sehingga dua hasil seharusnya sama untuk input identik. Tetapi dua kalkulasi meningkatkan kemungkinan preview dan commit berbeda jika kelak formula berubah atau ada input yang tidak konsisten.

**Rekomendasi:** pertahankan satu sumber kebenaran untuk kalkulasi resep. Forge boleh membuat preview, tetapi hasil commit harus dihitung ulang di pemilik state dari input yang sudah divalidasi, atau mengirim hasil preview yang diverifikasi ulang. Jangan menerima Dictionary senjata mentah dari UI sebagai state final.

### FORGE-05 — Pembatalan tidak mengonsumsi material (perilaku yang benar dan perlu dipertahankan)

**Fakta:** `close()` mengosongkan step/held, menyembunyikan UI dan menghapus stage. Ia tidak mengurangi inventory dan tidak memancarkan `done`. Material baru dikurangi di `_forged()` setelah sinyal sukses.

**Kesimpulan:** cancel pada tahap pemilihan/minigame tidak mengonsumsi material. Ini adalah kontrak perilaku yang baik. Jangan memindahkan pengurangan material ke `pick()` kecuali ada rancangan refund/transaksi terpisah yang disetujui.

### FORGE-06 — Validasi pembukaan dan validasi commit berada pada tingkat berbeda

**Fakta:** `act()` memeriksa total ore sekurangnya tiga, sedangkan pemilih material membatasi tiap pilihan dengan stok. Tidak ada pemeriksaan ulang stok di callback commit.

**Risiko:** pemeriksaan saat membuka UI bukan jaminan input masih valid ketika transaksi di-commit. Selain itu, pemeriksaan total ore tidak menjelaskan bahan mana yang dipilih.

**Rekomendasi:** pertahankan pemeriksaan awal sebagai feedback cepat, tetapi jadikan validator commit sebagai penjaga final. Jangan mengandalkan state UI sebagai satu-satunya perlindungan inventory.

### FORGE-07 — Close/cancel dan hasil sukses memakai satu fungsi close

**Fakta:** `close()` mengatur `step = ""`, `held = false`, hide, dan queue_free stage. `finish()` memanggil close sebelum mengirim sinyal sukses. Tombol cancel memanggil close langsung.

**Risiko:** saat ini fungsi close tidak membedakan alasan keluar. Jika cleanup masa depan menambahkan refund atau callback pada close, cancel dan sukses bisa tercampur.

**Rekomendasi:** pertahankan close sebagai cleanup UI murni. Jalur sukses harus secara eksplisit menyelesaikan/commit sesi; jalur cancel harus hanya membuang sesi. Hindari menambahkan konsumsi material atau reward ke `close()`.

### FORGE-08 — State inventory dibagikan sebagai Dictionary

**Fakta:** `forge.open(inv)` menyimpan Dictionary yang sama ke `Forge.inv`; Forge membaca stok untuk menampilkan sisa dan memilih ore. Mutasi inventory terjadi di main pada callback sukses.

**Risiko:** kepemilikan data kurang eksplisit. Perubahan Forge di masa depan dapat tanpa sengaja memutasi inventory langsung, melewati validasi/commit utama.

**Rekomendasi:** tetapkan `main.gd` sebagai satu-satunya pemilik inventory. Forge sebaiknya menerima snapshot jumlah material yang dibutuhkan untuk UI, bukan referensi mutable ke Dictionary utama. Ini dapat dilakukan saat refactor terarah, bukan perlu rewrite besar.

## 4. Kontrak transaksi yang direkomendasikan

Transaksi forge yang valid harus memenuhi seluruh syarat berikut sebelum mutasi:
1. Sesi Forge masih aktif dan belum pernah diselesaikan.
2. Tepat tiga ore dipilih.
3. Setiap ore adalah anggota `Items.ORES`.
4. Frekuensi setiap ore tidak melebihi stok inventory saat commit.
5. Score adalah angka finite di rentang 0–1.
6. Hasil resep dapat dihitung tanpa error dan semua atribut hasil berada dalam rentang yang ditetapkan oleh formula saat ini.

Jika semua valid:
1. Buat hasil senjata dari input tervalidasi.
2. Hitung perubahan inventory, weapons, EXP/level-up, dan auto-equip sebagai satu rencana perubahan.
3. Terapkan perubahan satu kali.
4. Simpan snapshot satu kali setelah state final terbentuk.
5. Perbarui UI dan tampilkan hasil.

Jika satu validasi gagal: tidak ada perubahan parsial, tidak ada reward, dan tidak ada save dari transaksi tersebut.

## 5. Hal yang tidak boleh berubah dalam hardening

Kecuali ada keputusan desain terpisah, pertahankan:
- Pemilihan tepat tiga material.
- Daftar ore dan tier yang ada.
- Urutan tahapan minigame.
- Jumlah pukulan dan cara penghitungan score.
- Ambang kualitas 0.45 dan 0.75.
- Formula tier, nama senjata, dan damage.
- EXP forge `20 + int(score * 20)`.
- Aturan auto-equip untuk senjata pertama atau senjata dengan damage sama/lebih tinggi.
- Cancel tidak mengonsumsi material.

## 6. Test plan

Semua kasus berstatus **NOT RUN**. Tes negatif harus memakai profil uji dan tidak boleh memanipulasi satu-satunya save asli.

| ID | Prioritas | Skenario | Kriteria lulus |
|---|---|---|---|
| FORGE-01 | P1 | Buka forge dengan 0–2 total ore | Tidak dapat memulai sesi |
| FORGE-02 | P1 | Pilih ore sampai tiga, termasuk kombinasi ore berulang | Tidak dapat memilih melebihi stok; tepat tiga pilihan masuk tahap lebur |
| FORGE-03 | P1 | Cancel pada tahap pilih | Inventory tidak berubah; tidak ada weapon/EXP |
| FORGE-04 | P1 | Cancel saat lebur, tuang, tempa, atau celup | Inventory tidak berubah; tidak ada weapon/EXP |
| FORGE-05 | P1 | Selesaikan minigame dan tekan Ambil sekali | Tepat tiga bahan terpakai; satu senjata dan EXP sesuai formula |
| FORGE-06 | P1 | Panggil jalur finish/commit dua kali pada sesi yang sama (uji internal) | Hanya satu hasil dan satu pengurangan material |
| FORGE-07 | P1 | Payload kosong, jumlah bukan tiga, ore tidak dikenal, score NaN/Inf/di luar 0–1 | Ditolak sebelum state berubah |
| FORGE-08 | P1 | Stok berubah sebelum commit (uji internal) | Commit ditolak tanpa inventory negatif |
| FORGE-09 | P1 | Senjata baru lebih lemah dari senjata terpasang | Senjata tersimpan, senjata lama tetap terpasang |
| FORGE-10 | P1 | Senjata baru sama/lebih kuat atau belum ada senjata | Auto-equip sesuai aturan sekarang |
| FORGE-11 | P1 | Tutup game setelah transaksi sukses lalu buka kembali | Material, senjata, EXP, level, dan equipped konsisten |
| FORGE-12 | P2 | Selesaikan beberapa sesi forge berurutan | Tidak ada callback lama, duplikasi, atau sisa state sesi |
| FORGE-13 | P2 | Cancel lalu langsung buka sesi baru | Sesi baru dimulai dengan pilihan/score/animasi bersih |
| FORGE-14 | P2 | Penyimpanan gagal ketika transaksi sukses | Kegagalan terdeteksi; state tidak dilaporkan sebagai tersimpan |

## 7. Prioritas implementasi

1. **P1 — Validator commit di main:** validasi jumlah ore, key, stok, dan score sebelum mutasi.
2. **P1 — Guard penyelesaian sesi:** cegah satu sesi memancarkan `done` lebih dari sekali.
3. **P1 — Satu commit state dan satu save:** hilangkan save bersarang dari jalur reward forge tanpa mengubah rumus EXP/level-up.
4. **P2 — Pisahkan snapshot inventory:** Forge hanya menerima data jumlah material untuk UI.
5. **P2 — Test harness transaksi:** jalankan kasus valid/invalid tanpa menggunakan save perangkat utama.

Urutan ini membatasi perubahan pada dua skrip utama (`forge.gd` dan `main.gd`) serta menjaga formula di `items.gd` tetap utuh.

## 8. Batas audit dan keputusan berikutnya

- Audit kode statis: selesai untuk alur forge yang diperiksa.
- Implementasi: belum dilakukan.
- Pengujian runtime: belum dijalankan.
- Pengujian integrasi dengan save: menunggu backup/restore save perangkat atau profil uji terpisah.
- Performa: tidak termasuk scope dan tetap ditunda.

**Rekomendasi:** setelah save asli perangkat dicadangkan dan restore-nya diverifikasi, implementasikan FORGE-01 sampai FORGE-03 sebagai hardening terukur, lalu jalankan test plan sebelum melanjutkan refactor sistem lain.