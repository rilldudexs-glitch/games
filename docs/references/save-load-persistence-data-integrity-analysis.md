# Save/Load, Persistence & Data Integrity Analysis

**Status:** Dokumen analisis/referensi. Rekomendasi belum menjadi keputusan desain dan belum disetujui untuk implementasi.  
**Sumber audit:** `main.gd`, `items.gd`, `character.gd` pada branch `main`.  
**Metode:** Pembacaan statis kode. Tidak ada pengujian force-close, file rusak, atau migrasi save saat runtime.

## 1. Ringkasan

Game sudah memiliki save lokal berbasis JSON di `user://save.json`. Data progres utama ditulis saat sejumlah aksi penting terjadi, lalu dibaca saat game mulai. Sistem ini cukup untuk prototipe, tetapi belum memiliki versioning, backup, penulisan atomik, atau validasi menyeluruh terhadap isi file.

Temuan paling penting: **HP dan posisi pemain tidak disimpan**. Saat startup, game memuat progres lalu menetapkan HP ke maksimum. Artinya, kondisi HP sebelum keluar tidak dipulihkan; pemain selalu memulai sesi dengan HP penuh. Posisi pemain juga selalu kembali ke spawn. Ini bisa merupakan keputusan desain, tetapi harus dinyatakan secara eksplisit karena perilakunya berbeda dari sistem save penuh.

## 2. Data yang disimpan

Fungsi `_save()` menulis field berikut:

| Field | Isi |
|---|---|
| `inv` | Jumlah tiap material |
| `kills` | Hitungan kill yang digunakan quest |
| `quest` | Indeks quest |
| `accepted` | Status penerimaan quest |
| `weapons` | Daftar senjata hasil forge |
| `equipped` | Indeks senjata yang dipakai |
| `outfit` | Indeks kostum |
| `level` | Level pemain |
| `xp` | EXP saat ini |
| `coins` | Jumlah koin |
| `stat_points` | Poin status tersisa |
| `stats` | STR, VIT, AGI |

Data yang tidak ditemukan dalam payload save:
- HP saat ini.
- Posisi dan rotasi pemain.
- Pilihan alat aktif dan keadaan kamera.
- Kondisi node resource/musuh yang sedang respawn.
- Riwayat notifikasi/dialog.
- Status sementara minigame forge.

Sebagian data tersebut memang cocok menjadi data sementara dan tidak wajib disimpan. HP dan posisi memerlukan keputusan desain tersendiri.

## 3. Kapan save dipanggil

Pemanggilan save ditemukan pada:
- Perubahan atribut.
- Perolehan EXP dan level-up.
- Hasil forge.
- Pergantian senjata.
- Pergantian kostum.
- Kematian musuh/resource dan pemberian reward.
- Interaksi quest, termasuk menerima dan menyelesaikan quest.

Ini memberi cakupan penyimpanan yang cukup luas untuk progres utama. Namun, belum ada mekanisme save berkala atau save eksplisit ketika aplikasi masuk background/ditutup. Tidak ditemukan juga sinyal kegagalan penulisan yang ditampilkan kepada pemain.

## 4. Temuan utama

### A. HP tidak dipersistenkan dan selalu dipulihkan penuh saat startup

**Fakta kode:** HP tidak termasuk payload `_save()`. Setelah `_load()`, `_ready()` menetapkan `hp = _max_hp()`.

**Dampak:** HP saat sesi sebelumnya berakhir tidak dipulihkan. Setiap startup dimulai dengan HP maksimum.

**Keputusan yang perlu ditentukan:** Apakah keluar dari game memang dimaksudkan untuk memulihkan HP, atau pemain seharusnya melanjutkan dengan HP terakhir? Keduanya valid, tetapi konsekuensi gameplay-nya berbeda.

### B. Posisi pemain tidak disimpan

**Fakta kode:** Posisi pemain selalu diatur ke `SPAWN` sebelum data save dimuat. Tidak ada field posisi dalam payload.

**Dampak:** Pemain kembali ke desa setiap membuka game, meskipun sesi sebelumnya berakhir di gua atau area lain.

**Kontra-argumen:** Kembali ke desa dapat menjadi checkpoint yang sederhana dan aman untuk prototipe. Menyimpan koordinat bebas berisiko memunculkan pemain di dalam objek, di luar batas walkable, atau di lokasi yang tidak lagi valid setelah perubahan world. Jangan menyimpan posisi sebelum aturan checkpoint dan validasinya diputuskan.

### C. Format save tidak memiliki versi skema

**Fakta kode:** JSON tidak menyertakan `version` atau `schema_version`. Loader membaca field berdasarkan nama dan memakai nilai default jika sebagian field tidak tersedia.

**Dampak:** Perubahan struktur data di masa depan akan sulit dibedakan dari file lama, file parsial, atau file yang rusak. Default sederhana dapat membuat data lama tampak berhasil dimuat padahal sebagian progres hilang.

**Rekomendasi:** Tambahkan versioning sebelum format save berkembang lebih jauh. Migrasi versi lama harus eksplisit dan dapat diuji.

### D. Penulisan file belum atomik dan tidak memiliki backup

**Fakta kode:** `_save()` membuka file utama dengan mode `WRITE` lalu menulis JSON langsung ke file tersebut. Tidak ditemukan file sementara, penggantian atomik, atau salinan backup.

**Dampak potensial:** Jika proses terhenti saat file sedang ditulis, file utama berisiko menjadi kosong atau tidak lengkap. Loader saat ini akan mengabaikan JSON yang tidak bisa diparse, sehingga progres bisa kembali ke nilai default.

**Rekomendasi:** Pertimbangkan pola tulis ke file sementara, validasi hasilnya, lalu ganti file utama; simpan satu backup valid. Implementasi harus mengikuti kemampuan API filesystem Godot yang dipakai proyek dan diuji pada Android.

### E. Validasi loader sudah ada, tetapi belum menyeluruh

**Fakta kode:**
- JSON harus menghasilkan Dictionary.
- Inventory dan kill count dibaca per key yang sudah dikenal, lalu dibatasi minimum nol.
- Quest dibatasi ke rentang indeks yang tersedia.
- Level minimum satu; EXP, koin, dan poin status minimum nol.
- Statistik dibatasi 0–999.
- Outfit dan indeks senjata dibatasi sesuai jumlah data.
- Senjata hanya diterima jika memiliki field wajib dan ore dikenal; tier dan quality dibatasi.

**Celah yang ditemukan:**
- EXP tidak dinormalisasi terhadap kebutuhan EXP level saat ini.
- Level, EXP, koin, dan poin status tidak memiliki batas atas yang ditetapkan.
- Damage senjata dikonversi ke integer tetapi tidak dibatasi rentang yang masuk akal.
- Nama senjata hanya dikonversi ke string; panjang dan isi tidak divalidasi.
- Tier senjata tidak diperiksa konsistensinya dengan ore.
- `equipped` dibatasi terhadap array, tetapi loader tidak memverifikasi bahwa senjata yang dirujuk valid secara semantik.
- `accepted` hanya diperiksa sebagai boolean; konsistensinya dengan status quest tidak diperiksa.
- Statistik, level, dan poin status dapat tidak konsisten satu sama lain.

**Dampak:** File yang valid secara sintaks JSON masih dapat berisi kombinasi data yang tidak masuk akal. Ini bukan bukti bahwa pemain dapat dengan mudah memanipulasi save; ini adalah kelemahan integritas data yang perlu diperhitungkan.

### F. Kegagalan baca/tulis tidak dilaporkan

**Fakta kode:** Jika file tidak dapat dibuka, `_save()` tidak memberi feedback. Jika JSON tidak valid atau bukan Dictionary, `_load()` langsung berhenti tanpa laporan atau pemulihan.

**Dampak:** Pemain tidak tahu apakah progres berhasil disimpan atau apakah save rusak. Tidak ada jalur pemulihan yang terlihat.

**Rekomendasi:** Catat kegagalan secara internal dan berikan pesan yang jelas hanya saat perlu. Jangan menampilkan pesan save berhasil pada setiap aksi; feedback harus informatif tanpa mengganggu permainan.

### G. Progress quest dan kill count memerlukan konsistensi

**Fakta kode:** Quest index dan accepted disimpan. Kill count disimpan untuk `slime` dan `boss`. Saat quest aktif, kill yang cocok menambah counter. Quest berikutnya mengubah index dan mengatur accepted menjadi false.

**Dampak:** Struktur saat ini cukup untuk rantai lima quest yang linear. Jika quest bercabang, dapat diulang, atau memiliki ID yang berubah, penyimpanan berbasis indeks array menjadi rapuh.

**Rekomendasi:** Untuk sistem quest yang lebih besar, gunakan ID stabil per quest dan simpan status per ID. Belum perlu membangun framework quest kompleks selama rantai lima misi masih menjadi scope.

### H. State dunia yang tidak disimpan perlu dibedakan dari progres permanen

**Fakta kode:** Node resource dan musuh dibuat ulang saat startup. Status dead/respawn berada di runtime; tidak dimasukkan ke save. Posisi spawn awal juga dibuat ulang.

**Dampak:** Node dan musuh kembali ke kondisi awal ketika game dibuka lagi. Ini konsisten dengan dunia yang menggunakan respawn, tetapi berarti timer respawn tidak berlanjut saat game ditutup.

**Kontra-argumen:** Menyimpan setiap node dan timer respawn akan menambah kompleksitas dan ukuran save tanpa manfaat yang jelas pada prototipe. Jangan persistensikan state dunia sementara kecuali desain game benar-benar membutuhkan dunia yang berubah permanen.

## 5. Rekomendasi prioritas (belum disetujui)

1. **Tetapkan kebijakan HP dan posisi saat melanjutkan game.** Dokumentasikan apakah pemain selalu kembali ke desa dan pulih penuh, atau melanjutkan kondisi terakhir.
2. **Tambahkan schema version sebelum format save bertambah.** Siapkan aturan migrasi untuk file versi sebelumnya.
3. **Perkuat keamanan penulisan save.** Gunakan file sementara dan backup valid agar gangguan saat menulis tidak langsung menghancurkan satu-satunya save.
4. **Perketat validasi lintas-field.** Pastikan level/EXP, statistik/poin, quest/accepted, dan indeks senjata saling konsisten.
5. **Tangani kegagalan baca/tulis.** Bedakan file belum ada, JSON rusak, versi tidak dikenal, dan kegagalan filesystem.
6. **Uji siklus save/load di Android.** Termasuk keluar normal, force-close, storage hampir penuh, file kosong, JSON terpotong, dan save versi lama.
7. **Tunda penyimpanan state dunia sementara.** Simpan hanya data yang memang diperlukan untuk pengalaman melanjutkan permainan.

## 6. Argumen penyeimbang

Save system prototipe tidak perlu langsung menjadi sistem cloud, slot berganda, rollback, atau database. Satu file JSON lokal dapat memadai untuk game offline kecil.

Risiko yang lebih mendesak bukan kurangnya fitur save, melainkan tidak adanya versioning dan backup, serta tidak jelasnya kebijakan HP/posisi. Menambah banyak sistem penyimpanan sebelum kebutuhan desain dipastikan justru memperbesar permukaan bug.

## 7. Validasi runtime yang diperlukan

- Mulai game baru, kumpulkan material, tempa senjata, naik level, ubah atribut, dan selesaikan quest; tutup lalu buka kembali.
- Pastikan semua data yang memang dimaksudkan permanen pulih sesuai nilai terakhir.
- Periksa perilaku HP dan posisi setelah startup.
- Uji file save yang tidak ada, kosong, JSON rusak, bukan Dictionary, dan hanya memiliki sebagian field.
- Uji nilai ekstrem/tipe salah pada setiap field.
- Uji senjata dengan ore tidak dikenal, tier/quality di luar rentang, damage ekstrem, dan equipped index tidak valid.
- Uji ketika storage hampir penuh dan saat aplikasi dihentikan ketika proses save berlangsung.
- Pastikan save lama dapat dimigrasikan atau ditolak dengan pesan yang aman, bukan diam-diam diubah menjadi progres baru.
- Pastikan backup dapat dipulihkan jika file utama rusak.

## 8. Batas audit

Analisis ini hanya membaca kode saat ini. Tidak ada eksperimen merusak file save, pengujian filesystem Android, atau verifikasi perilaku force-close. Risiko yang disebutkan bukan semuanya bug terkonfirmasi. Tidak ada perubahan gameplay code atau asset.

## 9. Topik analisis berikutnya

**Audio, Feedback Effects & Performance Budget** — audit suara, efek visual, kamera/shake, frekuensi efek sementara, serta biaya render dan proses yang berkaitan dengan feedback gameplay. Fokusnya memastikan feedback terasa jelas tanpa membebani perangkat Android kelas rendah.
