# UI/UX & Information Feedback Progression Analysis

**Status:** Dokumen analisis/referensi. Rekomendasi belum menjadi keputusan desain dan belum disetujui untuk implementasi.  
**Sumber audit:** `main.gd`, `items.gd`, `forge.gd`, `character.gd` pada branch `main`.  
**Metode:** Pembacaan statis kode. Tidak ada runtime test pada resolusi/perangkat berbeda.

## 1. Ringkasan

UI saat ini sudah menyampaikan informasi inti: HP, level, EXP, koin, poin status, misi aktif, HP musuh, notifikasi, dialog, tas, pilihan alat, dan proses menempa. Ini bukan UI kosong; prototipe sudah memiliki lapisan feedback yang cukup lengkap untuk loop dasarnya.

Masalah utamanya adalah **keterbacaan dan prioritas informasi**, bukan sekadar kurangnya panel. Banyak ukuran dan posisi UI ditetapkan dalam pixel, sementara beberapa panel besar menggunakan ukuran minimum tetap. Pada layar ponsel dengan rasio berbeda, elemen berpotensi terlalu besar, bertumpuk, atau keluar dari area nyaman. Selain itu, sejumlah informasi penting hanya muncul sementara melalui toast/dialog, dan sistem tas tidak selalu memperbarui isinya secara langsung setelah perubahan status.

## 2. Informasi yang sudah ditampilkan

### HUD utama

- HP ditampilkan dengan ikon hati, bar, dan angka saat ini/maksimum.
- Level, jumlah koin, dan poin status ditampilkan dalam satu baris.
- EXP ditampilkan melalui bar terpisah.
- Panel misi menampilkan judul, progress bar, dan hitungan.
- Panel musuh menampilkan nama dan HP target terakhir.
- Toast menampilkan pesan singkat selama sekitar tiga detik.
- Dialog Master Brom menampilkan teks sementara sekitar 4,5 detik.
- Tombol aksi kontekstual muncul saat pemain dekat objek/NPC yang dapat diinteraksikan.
- Tombol tas dan tiga slot alat tersedia pada HUD.

### Tas / inventory

Tab yang tersedia:
- **Bahan:** daftar material dan jumlah.
- **Senjata:** daftar senjata, kualitas, damage, rarity, serta penanda senjata yang dipakai.
- **Kostum:** daftar outfit dan rarity.
- **Status:** poin status, efek STR/VIT/AGI, tombol alokasi, dan total damage/HP/speed.

### UI menempa

Alur UI menempa memiliki tahap:
1. Pilih tiga bahan.
2. Lebur.
3. Tuang.
4. Tempa enam kali.
5. Celup.
6. Hasil dan tombol Ambil.

Tahap memiliki judul dan feedback visual. Hasil menampilkan nama senjata, rarity, kualitas, dan damage.

## 3. Temuan utama

### A. HUD memakai banyak ukuran pixel tetap

**Fakta kode:** Ikon hati, HP bar, EXP bar, panel misi, tombol aksi, slot alat, dialog, dan tas memakai ukuran/offset pixel yang ditetapkan langsung. Contohnya panel misi memiliki lebar minimum 368 px, dialog 720×150 px, tombol aksi 200×200 px, tas lebar minimum 780 px.

**Dampak potensial:** Pada layar kecil, rasio aspek berbeda, atau area aman sistem Android, elemen bisa mengambil terlalu banyak ruang atau berpotensi terpotong. Ini belum dapat dipastikan tanpa menjalankan game pada beberapa resolusi.

**Rekomendasi:** Uji layout pada resolusi ponsel target dan rasio yang berbeda sebelum mengubah desain. Gunakan anchor, container, dan skala yang konsisten; jangan mengecilkan semua elemen secara membabi buta karena kontrol sentuh tetap perlu mudah disentuh.

### B. Hierarki informasi belum memisahkan kondisi normal dan kondisi bahaya

**Fakta kode:** HP, EXP, level/koin/poin, misi, dan tombol aksi tampil sebagai elemen HUD utama. HP musuh baru terlihat selama timer informasi musuh aktif. Toast dan dialog bersifat sementara.

**Dampak:** Informasi penting dapat bersaing untuk ruang visual yang sama. Ketika bertarung, pemain perlu membaca HP sendiri, HP musuh, dan aksi yang tersedia; ketika eksplorasi, informasi tersebut tidak semuanya sama penting.

**Rekomendasi:** Evaluasi prioritas berdasarkan konteks:
- Eksplorasi: HP, level/EXP, misi, dan petunjuk interaksi.
- Pertarungan: HP pemain, HP target, dan aksi.
- Menu: informasi detail dan pengelolaan.
Ini usulan pengelompokan, bukan desain final.

### C. Feedback aksi banyak bergantung pada toast singkat

**Fakta kode:** `_say()` mengatur toast sekitar tiga detik. Beberapa hasil penting seperti level-up, material didapat, alat dipakai, atau hasil forge disampaikan melalui pesan sementara. Dialog juga menghilang setelah sekitar 4,5 detik.

**Dampak:** Pemain yang tidak sempat membaca dapat kehilangan informasi. Toast cocok untuk konfirmasi singkat, tetapi kurang ideal sebagai satu-satunya tempat untuk informasi yang perlu diingat.

**Rekomendasi:** Bedakan feedback sementara dari informasi persisten. Jumlah material, status senjata, EXP, dan progres misi harus tetap bisa diperiksa melalui panel yang relevan. Jangan menambah log notifikasi besar sebelum kebutuhan terbukti.

### D. Progress misi tampil, tetapi instruksi dan konteksnya terbatas

**Fakta kode:** HUD menampilkan satu misi aktif dan hitungannya. Sebelum quest diterima, panel mengarahkan pemain untuk menemui Master Brom. Detail instruksi quest tersimpan di `Items.QUESTS` dan disampaikan melalui dialog.

**Dampak:** Pemain bisa melihat target hitungan, tetapi tidak selalu melihat kembali penjelasan lokasi atau konteks tugas setelah dialog hilang. Tidak ditemukan quest journal terpisah atau penanda lokasi tujuan.

**Rekomendasi:** Pertimbangkan detail misi yang bisa dibuka kembali dari panel misi. Penanda dunia/minimap bukan keharusan; uji dahulu apakah teks misi dan landmark sudah cukup.

### E. Tas menampilkan data inti, tetapi kedalaman informasi tidak seragam

**Fakta kode:**
- Material menampilkan ikon, nama, dan jumlah.
- Senjata menampilkan nama, kualitas, damage, rarity, serta status dipakai.
- Kostum menampilkan nama dan rarity.
- Status menampilkan efek atribut dan nilai total.

**Dampak:** Informasi senjata dan status lebih informatif daripada kostum. Tab material tidak menjelaskan penggunaan atau lokasi material. Tidak ditemukan detail perbandingan senjata atau riwayat perubahan atribut.

**Rekomendasi:** Tambahkan detail hanya jika membantu keputusan nyata. Contohnya perbandingan damage senjata yang dipilih dengan senjata aktif; bukan menambah banyak statistik yang belum memiliki fungsi gameplay.

### F. Perubahan data tidak selalu tercermin pada panel yang sedang terbuka

**Fakta kode:** `open_bag()` membangun ulang isi tas saat dipanggil. Alokasi status memanggil `allocate_stat()`, tetapi fungsi tersebut tidak terlihat memanggil `open_bag()` atau memperbarui label tab Status secara langsung.

**Dampak potensial:** Setelah tombol alokasi status ditekan, angka pada panel yang sudah terbuka bisa tetap menampilkan nilai lama sampai panel dibuka ulang. Perlu konfirmasi runtime, tetapi alur pembaruan UI pada kode mengindikasikan risiko ini.

**Rekomendasi:** Jadikan UI membaca state terbaru setelah setiap perubahan data, atau bangun fungsi refresh khusus untuk panel Status. Terapkan pola serupa pada material, senjata, koin, dan quest saat ada perubahan.

### G. UI menempa memberi feedback visual, tetapi instruksi tahap belum selalu eksplisit

**Fakta kode:** Tahap lebur dan tuang menggunakan tombol tekan/tahan dan indikator bar. Tahap tempa meminta enam ketukan, dengan cincin timing dan teks hasil setiap pukulan. Hasil menampilkan kualitas dan damage.

**Dampak:** Pemain baru mungkin belum memahami kapan harus menahan, melepas, atau mengetuk. Tahap tempa memiliki feedback hasil, tetapi tidak terlihat instruksi teks permanen yang menjelaskan aturan timing pada setiap tahap.

**Rekomendasi:** Uji tanpa instruksi lisan dari pengembang. Jika pemain gagal memahami kontrol, tambahkan instruksi singkat kontekstual seperti “tahan untuk menaikkan”, “lepas pada zona hijau”, atau “ketuk saat cincin bertemu”. Pastikan teks tidak menutupi indikator.

### H. Kontrol sentuh memiliki fungsi, tetapi belum ada audit ergonomi

**Fakta kode:** Sisi kiri layar digunakan untuk joystick virtual; sentuhan lain mengatur kamera; tombol aksi dan slot alat ditangani melalui area sentuh. Saat tas atau forge terbuka, input gerak dilepas dan input sentuh utama dihentikan.

**Dampak:** Struktur kontrol sudah disesuaikan untuk layar sentuh, tetapi jarak jangkau ibu jari, tumpang tindih area sentuh, dan keterbacaan ikon belum bisa dinilai dari kode saja.

**Rekomendasi:** Lakukan uji ergonomi di perangkat nyata. Periksa apakah tombol aksi, tas, slot alat, dan joystick mudah dijangkau tanpa menghalangi pandangan atau menyebabkan sentuhan kamera tidak sengaja.

### I. Aksesibilitas dan opsi tampilan belum terlihat

**Fakta kode yang diperiksa:** Tidak ditemukan pengaturan ukuran UI, transparansi HUD, posisi tombol, sensitivitas kamera, atau pilihan mengurangi efek visual dalam bagian yang diaudit.

**Dampak:** Pemain memiliki sedikit kendali untuk menyesuaikan UI dengan ukuran layar dan preferensi kontrol.

**Rekomendasi:** Jangan langsung membuat menu pengaturan besar. Prioritaskan opsi yang terbukti dibutuhkan dari pengujian, terutama sensitivitas kamera dan skala/posisi kontrol jika layout memang bermasalah.

## 4. Rekomendasi prioritas (belum disetujui)

1. **Uji layout pada perangkat dan resolusi target.** Catat elemen yang terpotong, menutupi permainan, atau terlalu kecil untuk disentuh.
2. **Perbaiki sinkronisasi panel Status.** Pastikan alokasi atribut langsung memperbarui angka dan tombol yang relevan.
3. **Perjelas instruksi tahap forge.** Lakukan uji pemahaman pemain sebelum menambah tutorial panjang.
4. **Buat informasi penting dapat diperiksa ulang.** Minimal detail quest dan data karakter harus tersedia tanpa menunggu toast.
5. **Atur hierarki HUD berdasarkan konteks.** Pastikan pertarungan tidak dipenuhi informasi yang tidak relevan.
6. **Audit area sentuh dan ergonomi.** Uji joystick, kamera, tombol aksi, tas, dan slot alat dalam sesi bermain nyata.
7. **Tunda fitur UI besar.** Minimap, quest journal kompleks, notification center, dan pengaturan HUD penuh belum terbukti menjadi kebutuhan.

## 5. Argumen penyeimbang

UI yang lebih ramai tidak otomatis lebih jelas. Menambah minimap, journal, damage number, combat log, indikator status, dan banyak panel sekaligus dapat mengurangi ruang pandang, terutama pada ponsel.

Prototipe saat ini sudah menyampaikan banyak informasi dasar. Prioritas yang lebih aman adalah memperbaiki pembaruan data, keterbacaan, instruksi kontrol, dan layout responsif sebelum menambah fitur UI baru.

## 6. Validasi runtime yang diperlukan

- Uji pada resolusi dan rasio layar ponsel yang berbeda.
- Pastikan semua elemen berada dalam safe area dan tidak tertutup notch/navigation bar.
- Periksa apakah angka HP, EXP, level, koin, dan poin status selalu sinkron.
- Alokasikan STR/VIT/AGI saat tab Status terbuka dan amati apakah panel langsung berubah.
- Ambil material, tempa senjata, ganti senjata, dan selesaikan quest; pastikan setiap panel menampilkan data terbaru.
- Uji apakah pemain memahami kontrol lebur, tuang, dan timing tempa tanpa bantuan pengembang.
- Uji kontrol sentuh saat bergerak, memutar kamera, membuka tas, dan bertarung.
- Pastikan dialog/toast tidak menutupi tombol atau informasi penting.
- Uji keterbacaan teks dan kontras pada layar ponsel di kondisi terang.

## 7. Batas audit

Analisis ini didasarkan pada kode dan tidak membuktikan hasil visual di perangkat. Tidak ada perubahan gameplay code atau asset. Temuan tentang layout, ergonomi, dan sinkronisasi UI yang memerlukan runtime diberi status risiko/indikasi, bukan bug terkonfirmasi.

## 8. Topik analisis berikutnya

**Save/Load, Persistence & Data Integrity** — menilai konsistensi penyimpanan progres, validasi data, pemulihan save, kompatibilitas perubahan versi, dan risiko kehilangan atau duplikasi progres.
