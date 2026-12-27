# Tutorial, Onboarding & First-Session Experience Analysis

**Status:** Dokumen analisis/referensi. Rekomendasi belum disetujui dan belum diimplementasikan.  
**Branch audit:** `main`  
**Metode:** Audit statis `main.gd`, `items.gd`, `forge.gd`, `world.gd`, `character.gd`, dan `ui.gd`. Tidak ada playtest atau pengujian runtime.

## 1. Ringkasan

Prototipe sudah mempunyai jalur pengenalan berbasis NPC Master Brom dan lima quest berurutan. Jalur ini memperkenalkan gathering, combat, dan forge secara bertahap. HUD juga menyediakan objective, progress, contextual action button, dan petunjuk arah berupa papan di dunia.

Namun, sistem tersebut lebih tepat disebut **quest pengarah awal**, belum tutorial interaktif yang mengajarkan kontrol dan aturan permainan. Kontrol sentuh, kamera, pemilihan alat, jarak interaksi, dan mekanik minigame belum dijelaskan secara eksplisit dalam alur yang ditemukan.

Risiko terbesar sesi pertama adalah pemain menerima tujuan tetapi belum tentu tahu cara menjalankannya. Audit kode tidak dapat memastikan apakah pemain benar-benar bingung; itu perlu dibuktikan lewat playtest.

## 2. Alur pemain baru yang benar-benar ditemukan

### A. Saat permainan dimulai

**Fakta kode:**
- `_ready()` membangun dunia, membuat karakter dan NPC, memuat save, mengatur HP penuh, memasang outfit, lalu membangun HUD.
- Setelah HUD siap, game menampilkan toast: **"Temui Master Brom di bengkel."**
- Jika save tidak ada, nilai awal quest adalah indeks 0 dan status belum diterima.
- Jika save lama ada, indeks quest dan status diterima dipulihkan.

**Implikasi:** pemain baru langsung diberi tujuan berbasis NPC, tetapi belum ditemukan langkah tutorial kontrol sebelum atau bersamaan dengan toast tersebut. Pemain lama yang memuat save juga menerima toast yang sama, meskipun bisa jadi sudah melewati tahap itu.

### B. Kontrol dasar

**Fakta kode:**
- Area kiri layar menjadi joystick virtual yang muncul saat disentuh.
- Geser jari lain mengubah yaw/pitch kamera.
- Dua jari digunakan untuk zoom.
- Tombol aksi kontekstual menjalankan Bicara, Tebang, Tambang, Serang, atau Tempa.
- Slot alat ada di bagian bawah; tas ada di kanan atas.
- Ketika aksi gathering/combat dilakukan, alat yang sesuai dipilih otomatis. Pemain tidak harus memilih kapak/beliung/pedang secara manual untuk aksi tersebut.

**Temuan:** penjelasan kontrol hanya terlihat sebagai komentar developer di kode, bukan petunjuk dalam UI permainan. Tidak ditemukan layar tutorial, overlay kontrol, atau prompt yang menjelaskan joystick, geser kamera, pinch zoom, tombol aksi, dan tas.

**Risiko:** pemain bisa melihat tombol tanpa memahami fungsi dan cara menggunakannya. Ini hipotesis yang harus diuji, bukan hasil observasi pemain.

### C. Quest pertama — kayu

Urutan data quest:
1. Kumpulkan 3 kayu dari Hutan Barat.
2. Tambang 3 batu.
3. Kalahkan 2 Slime di Rawa Utara.
4. Tempa 1 pedang.
5. Kalahkan Golem Bara di Gua Timur.

Master Brom memberikan dialog sesuai tahap. HUD menampilkan judul misi dan progress. Papan dunia memberi petunjuk arah Hutan, Tambang, dan Rawa.

**Kekuatan:**
- Tujuan konkret dan berurutan.
- Pemain tidak dibebani semua sistem sekaligus.
- Progress material dihitung otomatis dari inventory.
- Tindakan yang relevan memunculkan tombol aksi kontekstual.
- Gathering/combat otomatis memilih alat yang cocok.

**Kekurangan yang terlihat dari kode:**
- Tidak ditemukan waypoint, penanda target, panah arah, atau quest marker dinamis.
- Tidak ada penjelasan eksplisit bahwa alat otomatis dipilih.
- Tidak ada jurnal quest yang menyimpan instruksi panjang; panel hanya menampilkan satu objective dan angka progress.
- Dialog NPC hanya tampil selama 4,5 detik, lalu hilang otomatis.
- Toast umum tampil sekitar 3 detik.

### D. Gathering dan combat

**Fakta kode:**
- Interaksi dilakukan dalam jarak tertentu; target terdekat dipilih.
- Tombol aksi berubah sesuai objek terdekat.
- Gathering memicu animasi ayunan dan dampak dihitung pada frame hit.
- Musuh mengejar ketika pemain cukup dekat.
- HP musuh ditampilkan sementara setelah terkena serangan.
- Quest Slime menghitung kill hanya ketika quest terkait aktif.

**Temuan:** mekanik dasar dapat ditemukan melalui tombol kontekstual dan HUD, tetapi tidak ditemukan tutorial yang menjelaskan jarak serang, timing animasi, target terpilih, pola musuh, atau fakta bahwa kill sebelum quest aktif tidak dihitung ke quest.

**Risiko:** pemain mungkin mengira semua musuh yang sudah dikalahkan sebelum menerima quest akan otomatis dihitung. Sistem saat ini tidak demikian untuk kill quest.

### E. Forge sebagai pelajaran crafting

Forge memiliki tahap:
1. Pilih 3 bahan.
2. Lebur dengan menahan tombol Pompa agar berada pada zona target.
3. Tuang dengan menahan dan melepas pada timing yang sesuai.
4. Pukul enam kali saat indikator mendekati posisi ideal.
5. Celup dan lihat hasil.

**Fakta kode:**
- UI menampilkan nama tahap, progress pukulan, zona indikator, dan verdict seperti Sempurna/Bagus/Meleset.
- Pada tahap pukul, sentuhan layar di luar tombol batal memicu pukulan.
- Tahap hasil menampilkan nama, rarity, kualitas, dan damage senjata.
- Tombol Ambil menyelesaikan proses.

**Temuan:** ada feedback visual dan indikator, tetapi teks tahap seperti "LEBUR", "TUANG", "TEMPA", dan "CELUP" belum menjelaskan instruksi tindakan secara lengkap. Kontrol sentuh khusus tahap pukul juga berbeda dari tombol besar yang digunakan pada tahap lain.

**Risiko:** tahap forge dapat terasa seperti trial-and-error, terutama bagi pemain yang belum memahami hubungan timing dan kualitas hasil.

## 3. Masalah desain onboarding yang perlu diuji

| Prioritas | Temuan | Kepastian |
|---|---|---|
| Tinggi | Tidak ditemukan tutorial kontrol sentuh yang terlihat pemain | Fakta pada cakupan file audit |
| Tinggi | Instruksi dialog dan toast menghilang otomatis | Fakta kode |
| Tinggi | Tidak ada waypoint/quest marker dinamis yang ditemukan | Fakta pada cakupan file audit |
| Menengah | Pemain tidak diberi tahu bahwa alat dipilih otomatis | Fakta pada cakupan file audit |
| Menengah | Kill sebelum quest aktif tidak masuk hitungan quest | Fakta kode |
| Menengah | Instruksi tahap forge lebih berupa label tahap daripada tutorial langkah | Fakta UI yang diaudit |
| Menengah | Pemain lama juga menerima toast awal "Temui Master Brom" | Fakta kode |
| Belum diketahui | Pemain baru benar-benar gagal memahami kontrol atau tujuan | Perlu playtest |

## 4. Rekomendasi (belum disetujui)

1. **Tambahkan tutorial kontrol singkat dan kontekstual.** Tunjukkan joystick untuk bergerak, geser layar untuk kamera, tombol aksi untuk interaksi, dan pinch untuk zoom. Hindari satu layar teks panjang.
2. **Gunakan objective yang bisa dibuka kembali.** Dialog NPC dan instruksi penting sebaiknya tidak hanya muncul beberapa detik. Pemain perlu dapat membaca ulang objective saat lupa.
3. **Berikan arahan tahap pertama yang lebih jelas.** Setelah berbicara dengan Brom, jelaskan lokasi Hutan Barat dan tunjukkan papan arah yang relevan. Waypoint dinamis hanya diperlukan jika playtest menunjukkan papan arah tidak cukup.
4. **Ajarkan aksi otomatis.** Saat pemain mendekati pohon atau batu, beri petunjuk singkat bahwa tombol aksi akan menebang/menambang dan alat dipilih otomatis.
5. **Jelaskan aturan hitungan quest.** Saat quest Slime dimulai, beri tahu bahwa hanya kill selama quest aktif yang dihitung. Jangan mengubah aturan hitungan tanpa keputusan desain.
6. **Buat instruksi forge per tahap.** Misalnya: tahan untuk menjaga indikator di zona, tahan lalu lepas saat tuang, ketuk saat ring mendekati target. Instruksi harus sesuai mekanik aktual setelah diuji.
7. **Bedakan first-time toast dan resume toast.** Pemain baru mendapat tujuan awal; pemain yang sudah punya progress mendapat objective sesuai quest aktif atau tidak diberi toast jika tidak relevan.
8. **Uji dengan pemain yang belum pernah melihat game.** Amati apakah mereka bisa bergerak, memutar kamera, bicara dengan Brom, menyelesaikan gathering, menyerang, dan menyelesaikan forge tanpa bantuan verbal.

## 5. Argumen penyeimbang

Tutorial yang terlalu banyak dapat mengganggu eksplorasi, menutupi layar kecil, dan membuat game terasa seperti daftar instruksi. Sistem saat ini sudah memiliki quest berurutan, papan arah, tombol aksi kontekstual, serta progress HUD; pemain yang terbiasa dengan game mobile mungkin dapat memahaminya tanpa tutorial panjang.

Karena itu, jangan langsung membangun sistem tutorial besar. Mulai dari petunjuk singkat yang muncul saat relevan dan instruksi yang dapat dibuka kembali. Pertahankan opsi untuk melewati petunjuk setelah pemain memahaminya.

## 6. Rencana playtest first-session

Lakukan sesi tanpa memberi arahan lisan. Catat waktu, kesalahan, dan titik pemain berhenti.

1. Apakah pemain memahami cara bergerak?
2. Apakah pemain menemukan cara memutar kamera dan zoom?
3. Apakah pemain menemukan Master Brom?
4. Apakah pemain memahami objective pertama dan arah Hutan Barat?
5. Apakah pemain menemukan tombol aksi untuk mengumpulkan kayu?
6. Apakah pemain menyadari progress quest berubah?
7. Apakah pemain memahami bahwa alat dipilih otomatis?
8. Apakah pemain memahami quest Slime dan aturan kill count?
9. Apakah pemain mampu menemukan forge dan memilih tiga bahan?
10. Apakah pemain memahami timing lebur, tuang, dan pukul?
11. Apakah pemain tahu cara melihat kembali tujuan jika lupa?
12. Di titik mana pemain meminta bantuan atau berhenti?

**Ukuran keberhasilan:** pemain dapat menyelesaikan alur awal tanpa bantuan verbal, bukan sekadar menekan tombol sampai quest selesai. Tetapkan target waktu setelah baseline playtest pertama, bukan mengarang angka sebelum data ada.

## 7. Batas audit

Analisis ini berdasarkan kode statis. Tidak ada rekaman sesi pemain, usability test, pengujian ukuran layar, atau verifikasi runtime. Tidak ada kode gameplay maupun aset yang diubah.

## 8. Topik analisis berikutnya

**World Content, Activity Variety & Replayability** — mengaudit apakah area, resource, musuh, quest, forge, dan reward memberi alasan berbeda untuk menjelajah dan bermain ulang, tanpa mengulang kesimpulan dari analisis progression sebelumnya.
