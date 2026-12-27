# World Content, Activity Variety & Replayability Analysis

**Status:** Dokumen analisis/referensi. Semua rekomendasi adalah usulan, bukan keputusan desain yang disetujui.  
**Branch audit:** `main`  
**Metode:** Audit statis `world.gd`, `main.gd`, `items.gd`, `forge.gd`, serta dokumen analisis world, quest, economy, combat, resource, dan equipment yang sudah ada. Tidak ada playtest atau pengukuran runtime.

## 1. Ringkasan

World saat ini memiliki beberapa identitas area: desa, bengkel, hutan, tambang, gua, rawa, ladang, danau, reruntuhan, serta perbukitan. Namun, jumlah area visual tidak sama dengan jumlah aktivitas gameplay.

Aktivitas aktif yang benar-benar terhubung ke sistem saat ini terkonsentrasi pada:
- Mengumpulkan kayu dan batu.
- Mengumpulkan ore bertingkat di gua.
- Melawan Slime, Golem Gua, dan boss Golem Bara.
- Menempa pedang melalui minigame.
- Menyelesaikan lima quest linear Master Brom.
- Menaikkan level dan stat melalui EXP.

Sebagian area lain terutama berfungsi sebagai dekorasi/landmark. Musuh dan resource muncul kembali pada posisi tetap dengan timer tetap. Karena tidak ada variasi spawn, event, rotasi objective, atau banyaknya pilihan build/gear, aktivitas berulang cenderung mengulang tindakan dan hasil yang sama.

**Diagnosis:** prototipe sudah mempunyai kerangka eksplorasi dan beberapa aktivitas inti, tetapi replayability jangka panjang belum terbentuk. Ini bukan berarti perlu langsung memperbesar map. Masalah utama adalah kedalaman dan variasi aktivitas yang sudah ada.

## 2. Peta konten aktif berdasarkan kode

| Area | Konten/aktivitas yang ditemukan | Status gameplay |
|---|---|---|
| Desa Bara | Spawn, Master Brom, quest, rumah, pasar dekoratif, papan arah | Hub utama; satu NPC quest |
| Bengkel | Forge, pemilihan 3 ore, minigame, hasil pedang | Aktivitas crafting aktif |
| Hutan Barat | 8 node kayu, dekorasi pepohonan | Gathering aktif |
| Tambang timur | 6 node batu, dekorasi rel/gerobak | Gathering aktif |
| Rawa Utara | 4 Slime | Combat aktif; quest Slime |
| Gua Bara bagian awal | 4 node besi dan 3 Golem Gua di keseluruhan area gua | Gathering/combat aktif |
| Gua Bara bagian dalam | 3 node emas, 2 kristal, 1 Inti Bara, boss | Gathering/combat dengan tier lebih tinggi |
| Ladang | Dekorasi lingkungan | Tidak ditemukan aktivitas gameplay khusus |
| Danau | Dekorasi lingkungan | Tidak ditemukan aktivitas gameplay khusus |
| Reruntuhan | Dekorasi lingkungan | Tidak ditemukan aktivitas gameplay khusus |
| Perbukitan timur laut | Dekorasi lingkungan | Tidak ditemukan aktivitas gameplay khusus |

Catatan: jumlah dan posisi node/musuh diambil dari pemanggilan `_spawn()` pada `main.gd`; fungsi dekorasi area berada di `world.gd`. Tidak semua objek dekoratif adalah resource yang bisa dikumpulkan.

## 3. Variasi aktivitas aktual

### A. Gathering

**Fakta kode:**
- Resource aktif terdiri dari kayu, batu, besi, emas, kristal, dan Inti Bara.
- Node memiliki HP berbeda: kayu/batu 3, besi 4, emas 5, kristal 6, Inti Bara 8.
- Setiap impact mengurangi HP satu poin; jenis alat tidak mengubah damage gathering.
- Node yang habis memberi satu material, EXP sesuai tier, lalu respawn setelah 8 detik di posisi semula.
- Kayu tidak masuk daftar bahan forge; ore lainnya digunakan untuk membuat pedang.

**Evaluasi:** perbedaan resource terutama berada pada lokasi, jumlah hit, tier, dan nilai untuk forge. Tidak ditemukan mini-activity gathering yang berbeda untuk tiap material, deposit langka yang berubah lokasi, atau pilihan cara ekstraksi.

### B. Combat

**Fakta kode:**
- Tiga tipe musuh: Slime, Golem Gua, dan Golem Bara.
- Ketiganya menggunakan pola AI sederhana yang sama: mengejar pemain ketika dekat dan kembali ke posisi asal ketika jauh.
- Musuh memberi EXP dan koin tetap; boss juga memberi satu Inti Bara.
- Musuh respawn di titik awal setelah timer.
- Tidak ditemukan variasi gelombang, patrol route, encounter acak, elite modifier, atau event serangan area pada cakupan kode.

**Evaluasi:** perbedaan roster terutama HP, damage, kecepatan, ukuran, dan reward. Golem Gua dan boss belum memiliki pola encounter yang cukup berbeda dari musuh biasa menurut audit combat sebelumnya.

### C. Forge

**Fakta kode:**
- Forge selalu memakai alur pilih 3 bahan → lebur → tuang → 6 pukulan → celup → hasil.
- Kombinasi bahan memengaruhi tier dan identitas senjata.
- Kualitas minigame memengaruhi bonus damage.
- Tidak ditemukan kategori crafting selain pedang, resep alternatif, atau jalur upgrade senjata yang sudah dibuat.

**Evaluasi:** forge memberi variasi hasil melalui bahan dan kualitas, tetapi struktur aktivitasnya tetap sama setiap kali. Tanpa kebutuhan senjata/build berbeda atau sink lain, motivasi mengulang forge dapat turun setelah pemain memperoleh senjata yang cukup kuat.

### D. Quest dan eksplorasi

**Fakta kode/dokumen audit:**
- Hanya ada lima quest berurutan dari Master Brom.
- Quest mengarahkan pemain ke hutan, tambang, rawa, forge, dan boss cave.
- Tidak ditemukan side quest, repeatable contract, bounty, discovery objective, atau quest area samping.
- Pemain kembali ke NPC yang sama untuk turn-in dan menerima quest berikutnya.

**Evaluasi:** quest menghubungkan beberapa aktivitas untuk sesi pengenalan, tetapi tidak membangun tujuan jangka panjang setelah rantai lima quest selesai.

## 4. Sumber replayability yang ada dan batasnya

### A. Respawn membuat aktivitas dapat diulang

Resource respawn 8 detik; Slime 8 detik; Golem Gua 15 detik; boss 60 detik. Hal ini menjaga area tetap dapat digunakan setelah dikosongkan.

Namun, respawn hanya mengulang node atau musuh yang sama di tempat yang sama. Respawn bukan variasi konten dengan sendirinya.

### B. Forge memberikan hasil yang berbeda

Kombinasi ore dan kualitas minigame dapat menghasilkan tier, rarity, dan damage yang berbeda. Ini adalah variasi hasil yang nyata.

Namun, sistem equipment saat ini berpusat pada senjata, dan senjata baru otomatis dipakai jika damage-nya tidak lebih rendah dari senjata yang dipakai. Tidak ditemukan kebutuhan situasional yang membuat beberapa senjata berbeda sama-sama berguna.

### C. Level dan stat memberi perkembangan numerik

EXP berasal dari gathering, musuh, boss, forge, dan quest. Level-up memberi tiga poin status. Ini memberi tujuan peningkatan karakter, tetapi belum otomatis membuka area atau aktivitas baru.

### D. Area dekoratif memberi konteks visual, bukan loop aktivitas

Ladang, danau, reruntuhan, dan bukit dapat memperluas rasa tempat, tetapi tidak ditemukan interaksi atau tujuan khusus di sana. Tidak perlu memaksa setiap area menjadi area quest; sebagian boleh tetap menjadi ruang visual.

## 5. Masalah utama

| Prioritas | Temuan | Dampak potensial |
|---|---|---|
| Tinggi | Aktivitas aktif terkonsentrasi pada gathering, combat, forge, dan quest linear | Loop cepat terasa repetitif setelah tutorial |
| Tinggi | Respawn mengulang lokasi, tipe, dan reward yang sama | Pengulangan tidak memberi kejutan atau keputusan baru |
| Tinggi | Setelah lima quest, tidak ditemukan tujuan quest lanjutan | Tujuan jangka panjang tidak jelas |
| Menengah | Area samping belum punya aktivitas khusus | Ruang eksplorasi belum memberi alasan gameplay |
| Menengah | Forge hanya menghasilkan pedang dan pola minigame tetap | Crafting dapat kehilangan nilai setelah senjata memadai |
| Menengah | Reward musuh tetap dan tidak ada variasi encounter | Kegiatan berburu kurang punya target berbeda |
| Menengah | Koin belum memiliki sink | Reward berulang tidak membuka pilihan ekonomi |
| Belum diketahui | Durasi sampai pemain bosan atau berhenti | Harus diuji lewat playtest |

## 6. Rekomendasi (belum disetujui)

1. **Jangan memperbesar map dulu.** Validasi kepadatan dan fungsi area yang sudah ada. Lebih banyak area dekoratif tidak otomatis menambah replayability.
2. **Tentukan satu aktivitas berulang yang punya keputusan nyata.** Kandidat paling dekat dengan fondasi saat ini adalah berburu musuh atau forge; pilih berdasarkan hasil playtest, bukan asumsi.
3. **Beri identitas encounter sebelum menambah jumlah musuh.** Perbedaan pola serangan, perilaku, atau kondisi arena dapat memberi variasi lebih besar daripada sekadar menaikkan HP.
4. **Pertimbangkan objective opsional yang memanfaatkan konten yang sudah ada.** Contohnya target berburu atau pengumpulan terukur, tetapi jangan membuat kontrak harian/rotasi sebelum ada kebutuhan dan desain reward.
5. **Pertahankan kedalaman gua sebagai urutan eksplorasi saat ini.** Pastikan kualitas material dan ancaman meningkat secara terbaca, tanpa menambah gate level yang belum diperlukan.
6. **Buat area samping punya fungsi hanya bila fungsi itu memperkaya loop.** Satu area bisa menjadi tempat landmark, suasana, atau navigasi; tidak semuanya perlu toko, NPC, resource, dan quest.
7. **Hubungkan reward ke keputusan pemain.** Koin belum punya penggunaan; material punya fungsi forge yang sempit. Tentukan tujuan reward sebelum menambah kuantitas drop.
8. **Perluas crafting hanya jika pilihan senjata saat ini tidak cukup.** Menambah armor, aksesori, puluhan resep, atau durability sekaligus akan memperbesar balancing dan UI tanpa bukti kebutuhan.
9. **Ukur replayability melalui sesi berulang.** Amati apakah pemain kembali ke area karena ingin mengejar target/hasil tertentu atau hanya mengulang aktivitas demi EXP.

## 7. Argumen penyeimbang

Tidak semua game membutuhkan konten acak, quest harian, dunia sangat luas, atau puluhan aktivitas. Prototipe kecil dapat terasa memuaskan jika satu loop inti memiliki kontrol yang baik, target yang jelas, tantangan yang meningkat, dan hasil yang bermakna.

Sebaliknya, menambah aktivitas baru tanpa memperbaiki combat, gathering, dan forge yang ada hanya menyebarkan masalah ke lebih banyak sistem. Karena itu, fokus yang lebih aman adalah memperdalam satu atau dua aktivitas inti, bukan menambah banyak fitur paralel.

## 8. Rencana validasi

- Selesaikan lima quest pertama dan catat apakah pemain memahami tujuan setelah quest terakhir.
- Habiskan seluruh node resource, lalu amati apakah pemain punya alasan untuk kembali setelah respawn.
- Ulangi encounter Slime, Golem Gua, dan boss pada level/gear berbeda; catat apakah pendekatan pemain berubah.
- Tempa beberapa pedang dengan kombinasi ore dan kualitas berbeda; catat apakah hasilnya mengubah keputusan pemakaian.
- Kunjungi ladang, danau, reruntuhan, dan bukit; tanyakan apa yang pemain harapkan dan apakah area terasa sengaja dekoratif atau tidak lengkap.
- Catat aktivitas yang paling sering dipilih pemain tanpa diminta.
- Catat kapan pemain berhenti bermain dan alasan yang mereka sebutkan.
- Ukur EXP/menit, koin/menit, waktu gathering, waktu kill, dan waktu forge; jangan menyimpulkan aktivitas terbaik dari reward nominal saja.

## 9. Batas audit

Audit ini statis dan tidak mengukur retensi, kebosanan, durasi sesi, atau preferensi pemain. Peta yang terlihat di kode bukan bukti bahwa navigasi dan jarak tempuh terasa baik saat dimainkan. Tidak ada kode gameplay atau aset yang diubah.

## 10. Topik analisis berikutnya

**System Integration, Progression Balance & Exploit Audit** — menilai hubungan antar sistem yang sudah dianalisis: EXP, material, forge, combat, quest, coin, save, dan world. Fokusnya menemukan jalur farming dominan, reward yang tidak seimbang, state yang bisa dieksploitasi, serta sistem yang berdiri sendiri.
