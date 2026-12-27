# World & Exploration Progression Analysis

**Status:** Dokumen analisis/referensi. Belum menjadi keputusan desain dan belum disetujui untuk implementasi.  
**Sumber audit:** `world.gd`, `main.gd`, `items.gd` pada branch `main`.  
**Metode:** Pembacaan statis kode. Tidak ada runtime test, pengukuran navigasi, atau pemeriksaan build pada perangkat.

## 1. Ringkasan

World saat ini adalah satu area terbuka yang tersambung ke gua melalui koridor sempit. Desa Bara menjadi titik awal dan pusat layanan; hutan, tambang, rawa, ladang, danau, reruntuhan, perbukitan, serta Gua Bara membentuk area-area tematik di sekitarnya.

Struktur ini sudah memberi orientasi geografis dasar, tetapi belum membentuk progression eksplorasi yang kuat. Sebagian besar area luar dapat dicapai sejak awal, tidak ada mekanisme pembukaan wilayah yang ditemukan, dan batas jalan kaki ditentukan oleh beberapa persegi panjang besar, bukan jalur atau geometri medan yang mengikuti bentuk lingkungan.

## 2. Struktur world yang benar-benar ada

### Area dan posisi

| Area | Posisi/perkiraan dari kode | Fungsi yang terlihat |
|---|---|---|
| Desa Bara | sekitar (0, 0) | Spawn, Master Brom, pusat awal |
| Bengkel | sekitar (0, -9) | Forge dan interaksi pandai besi |
| Hutan Barat | sekitar (-38, 0) | Kayu |
| Tambang | sekitar (22, 0) | Batu |
| Rawa Utara | sekitar (0, -40) | Slime |
| Ladang | sekitar (-32, 28) | Dekorasi/area tematik |
| Danau | sekitar (20, 28) | Dekorasi/area tematik |
| Reruntuhan | sekitar (-36, -38) | Dekorasi/area tematik |
| Perbukitan timur laut | sekitar (30, -38) | Dekorasi/area tematik |
| Gua Bara | x sekitar 35–84 | Besi, emas, kristal, golem, inti bara, boss |

Daftar ini menjelaskan lokasi dari kode, bukan klaim bahwa seluruh area telah diuji bisa dijelajahi dengan nyaman.

### Jalur dan batas gerak

- Area jalan kaki utama adalah `Rect2(-58, -58, 91, 100)`, sehingga secara matematis mencakup x -58 sampai 33 dan z -58 sampai 42.
- Akses gua memakai koridor `Rect2(32, -3.6, 4, 7.2)`, lalu area gua `Rect2(35, -10, 46, 20)`.
- Koridor dan area gua saling tumpang tindih pada x 35–36, sehingga secara koordinat ada sambungan.
- Tidak ditemukan sistem pintu, kunci, portal, level gate, atau event yang membuka area baru.
- Pergerakan dibatasi oleh fungsi `_walkable()` dan daftar lingkaran `solids`; ini bukan collision mesh yang mengikuti bentuk semua objek.

### Jalur visual

- Jalan dari desa menuju hutan barat dan tambang timur dibuat secara eksplisit.
- Ada jalan memutar menuju rawa, jalan ke ladang, dan jalan menuju reruntuhan.
- Danau memiliki dermaga, tetapi tidak ditemukan jalur jalan yang secara eksplisit menghubungkannya ke pusat desa.
- Jalur menuju gua lebih banyak ditandai oleh arah koridor, mulut gua, dan lantai gua; tidak ada sistem navigasi atau penanda tujuan dinamis.

## 3. Penempatan resource dan musuh

| Target | Jumlah | Area |
|---|---:|---|
| Kayu | 8 | Hutan Barat |
| Batu | 6 | Tambang |
| Slime | 4 | Rawa Utara |
| Besi | 4 | Gua, bagian awal |
| Emas | 3 | Gua, bagian tengah |
| Kristal | 2 | Gua, bagian lebih dalam |
| Inti Bara | 1 | Dekat arena boss |
| Golem Gua | 3 | Sepanjang gua |
| Golem Bara | 1 | Arena ujung gua |

Penempatan ini menciptakan urutan geografis yang cukup terbaca: material dasar berada di luar, material bernilai lebih tinggi berada lebih dalam di gua, dan inti bara berada dekat boss. Namun, urutan tersebut belum sama dengan akses terkunci: seluruh titik berada pada world yang terbuka dan tidak ada syarat level untuk melewati area.

Musuh dan node resource kembali muncul setelah timer. Jadi lokasi yang sama dapat dipanen atau dilawan berulang kali; world tidak memakai depletion permanen pada node.

## 4. Temuan utama

### A. Geografi memberi arah, tetapi belum memberi progression akses

**Fakta kode:** Area luar dan gua ditentukan oleh koordinat walkable. Tidak ditemukan gate berdasarkan level, quest, item kunci, atau progres boss.

**Dampak:** Pemain mendapat kebebasan bergerak, tetapi eksplorasi belum punya tahapan akses yang jelas. Tantangan gua lebih bergantung pada musuh dan daya tahan pemain daripada sistem pembukaan wilayah.

**Risiko:** Jika nanti level gate ditambahkan tanpa kebutuhan yang terukur, eksplorasi bisa berubah menjadi sekadar menunggu level, bukan menemukan rute atau memahami lingkungan.

### B. Batas walkable terlalu sederhana dibanding bentuk world

**Fakta kode:** Sebagian besar area luar memakai satu persegi panjang besar. Objek yang menghalangi gerak ditangani melalui daftar lingkaran `solids` yang ditambahkan manual untuk objek tertentu.

**Dampak:** Batas gerak tidak selalu mengikuti bentuk visual hutan, bukit, reruntuhan, rumah, atau tepi danau. Objek dekoratif yang tidak masuk daftar solid tidak otomatis menghalangi pemain.

**Risiko:** Pemain dapat menemukan celah menembus dekorasi atau mencapai bagian yang secara visual tampak tidak bisa dilewati. Ini perlu dibuktikan lewat runtime test sebelum diputuskan sebagai bug yang pasti terjadi.

### C. Konektivitas area belum merata

**Fakta kode:** Hutan, tambang, rawa, ladang, dan reruntuhan memiliki jalan visual yang dibuat eksplisit. Danau tidak memiliki jalan eksplisit dari pusat desa. Koridor gua merupakan sambungan walkable khusus.

**Dampak:** Tidak semua area samping memiliki petunjuk rute yang sama kuat. Area yang terlihat dari jauh belum tentu terasa sebagai tujuan yang jelas.

**Rekomendasi:** Evaluasi keterbacaan rute dari spawn. Jangan menambah jalan ke semua tempat secara otomatis; area opsional boleh sengaja ditemukan melalui eksplorasi, asalkan pemain punya petunjuk lingkungan yang cukup.

### D. Urutan material gua sudah punya pola kedalaman

**Fakta kode:** Besi berada lebih dekat mulut gua, emas lebih dalam, kristal lebih jauh, dan inti bara dekat arena boss. Golem ditempatkan sepanjang rute.

**Dampak:** Ada dasar progression berbasis kedalaman tanpa perlu sistem level gate baru.

**Risiko/kontra-argumen:** Pola ini belum membuktikan bahwa pemain memahami bahaya atau kesiapan yang dibutuhkan. Menambah banyak zona atau portal sekarang bisa memperlebar world sebelum rute gua yang sudah ada terasa menarik.

### E. Landmark ada, tetapi fungsi navigasinya belum konsisten

**Fakta kode:** Desa punya papan arah untuk hutan, tambang, dan rawa; gua memiliki label Gua Bara. Tidak ditemukan peta world, minimap, waypoint, atau penanda tujuan quest di dunia.

**Dampak:** Papan dan landmark membantu orientasi lokal, tetapi pemain masih harus mengingat lokasi tujuan dan kembali ke Master Brom secara manual.

**Rekomendasi:** Uji dulu apakah papan, bentuk jalan, dan landmark sudah cukup. Jika tidak, pertimbangkan penanda quest yang ringan dan opsional, bukan langsung membuat minimap penuh.

### F. Streaming wilayah hanya mengatur visibilitas

**Fakta kode:** `_stream()` mengatur `visible` wilayah berdasarkan jarak dari pusat dan radius region, serta mengatur visibilitas target. Ini bukan sistem pemuatan area, pembukaan area, atau streaming level yang terpisah.

**Dampak:** Struktur world tetap satu scene dengan objek yang dibuat saat startup. Radius streaming visual tidak menentukan akses pemain.

## 5. Rekomendasi (belum disetujui)

1. **Validasi navigasi world saat ini sebelum memperluas peta.** Jalankan dari spawn menuju hutan, tambang, rawa, ladang, danau, reruntuhan, serta ujung gua; catat jalur yang membingungkan atau terhalang.
2. **Audit collision dan batas walkable.** Bandingkan bentuk visual dengan `WALK` dan `solids`; prioritaskan celah yang memungkinkan pemain menembus rumah, pohon, tebing, atau batas area.
3. **Pertahankan progression kedalaman gua sebagai kandidat struktur awal.** Ukur apakah urutan besi → emas → kristal → inti/boss terasa alami sebelum menambahkan level gate.
4. **Perjelas rute hanya pada titik yang terbukti membingungkan.** Papan, landmark, bentuk jalan, atau penanda quest ringan bisa diuji satu per satu.
5. **Tentukan fungsi area samping.** Ladang, danau, reruntuhan, dan perbukitan saat ini terutama dekoratif; jangan memberi reward atau sistem baru sebelum peran tiap area diputuskan.
6. **Pisahkan akses geografis dari tingkat bahaya.** Area bisa tetap terbuka, sementara ancaman dan kualitas reward memberi alasan untuk kembali saat karakter lebih kuat.

## 6. Argumen penyeimbang

World terbuka tanpa gate bukan otomatis desain buruk. Untuk prototipe kecil, kebebasan bergerak dapat lebih baik daripada banyak kunci level dan portal. Begitu pula, tidak semua area dekoratif harus langsung memiliki quest atau resource.

Karena itu, rekomendasi utama bukan memperbesar peta atau menambah sistem akses. Prioritasnya adalah memastikan world yang sudah ada bisa dinavigasi, batas geraknya konsisten, dan kedalaman gua benar-benar memberi pengalaman progression.

## 7. Hal yang perlu divalidasi saat runtime

- Apakah pemain dapat mencapai seluruh area yang dimaksud tanpa keluar dari batas world?
- Apakah ada objek visual yang dapat ditembus atau area yang tampak terbuka tetapi tidak bisa dilewati?
- Apakah koridor gua terasa cukup jelas dan tidak membuat pemain tersangkut di mulut gua?
- Apakah kamera dan fog tetap nyaman di seluruh area, khususnya transisi luar–gua?
- Apakah jalur dari spawn ke tiap resource mudah dipahami tanpa bantuan eksternal?
- Apakah musuh di gua memberi tekanan yang meningkat secara wajar sesuai kedalaman?
- Apakah jarak kembali ke Master Brom terasa wajar setelah menyelesaikan tujuan?
- Apakah area samping yang dekoratif punya nilai eksplorasi meski belum memiliki reward?

## 8. Batas audit

Analisis ini tidak membuktikan performa, kenyamanan kamera, kualitas navigasi, atau collision secara langsung. Tidak ada perubahan pada gameplay code maupun asset. Seluruh rekomendasi masih berupa usulan.

## 9. Topik analisis berikutnya

**UI/UX & Information Feedback Progression** — menilai apakah HUD, quest progress, status karakter, inventory, informasi target, dan petunjuk interaksi cukup membantu pemain memahami sistem tanpa membebani layar.
