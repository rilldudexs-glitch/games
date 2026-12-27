# Audio, Visual Feedback & Performance Budget Analysis

**Status:** Dokumen analisis/referensi. Semua rekomendasi masih usulan; belum menjadi keputusan desain dan belum diimplementasikan.  
**Branch audit:** `main`  
**Metode:** Pembacaan statis `main.gd`, `character.gd`, `world.gd`, `items.gd`, `forge.gd`, `tex.gd`, dan `ui.gd`. Tidak ada pengujian runtime, profiler, atau pengukuran perangkat.

## 1. Ringkasan

Prototipe sudah memiliki feedback visual yang cukup beragam: animasi karakter, gerakan ayunan, camera shake, reaksi skala objek, debris, efek cahaya, percikan forge, fog, dan perubahan warna lingkungan saat memasuki gua. Dunia statis juga menggunakan MultiMesh per wilayah untuk mengurangi jumlah node/render submission dibanding membuat setiap dekorasi sebagai MeshInstance terpisah.

Namun, audit menemukan dua kekosongan yang perlu dipisahkan:

1. **Audio:** pada file yang diperiksa tidak ditemukan sistem audio, pemutar suara, atau pemanggilan playback. Ini hanya berarti belum terlihat pada cakupan file audit, bukan bukti bahwa tidak ada audio di seluruh proyek.
2. **Performa:** teknik optimasi sudah ada, tetapi belum ada angka FPS, frame time, penggunaan RAM, waktu startup, draw call, atau ukuran build. Karena itu belum sah menyebut game sudah ringan atau sudah memenuhi target perangkat.

Prioritas yang paling aman bukan menambah efek. Ukur beban aktual terlebih dahulu, lalu kendalikan efek yang membuat node dan tween sementara.

## 2. Inventaris feedback yang ditemukan

### A. Animasi karakter

**Fakta kode:**
- `Character.animate()` memperbarui idle, gerak badan, kaki, lutut, tangan, jubah, dan ring setiap frame.
- Gerak berjalan memakai fungsi sinus dan interpolasi blend.
- Ayunan memakai fase angkat, hantam, dan pemulihan; event hit dipicu saat melewati `HIT_AT`.
- NPC Master Brom juga dianimasikan setiap frame dan sesekali melakukan ayunan palu.

**Dampak:** biaya animasi saat ini tampak berbasis transform beberapa node, bukan skeleton/animator kompleks. Biaya per karakter kemungkinan relatif sederhana, tetapi jumlah karakter dan perangkat belum diuji.

### B. Feedback serangan dan pengumpulan

**Fakta kode:**
- Saat hit valid, `_impact()` memberi camera shake sekitar 0,25 detik.
- Target berubah skala menjadi lebih lebar/pendek lalu tween kembali selama 0,25 detik.
- Setiap impact valid membuat 8 objek debris; tiap debris memakai tween posisi, skala, dan callback untuk dihapus.
- HP musuh ditampilkan sementara selama 4 detik setelah terkena serangan.

**Risiko:** setiap hit menghasilkan alokasi node dan tween baru. Pada prototipe jumlah target rendah, ini mungkin tidak bermasalah. Jika serangan cepat, banyak musuh, atau efek bertumpuk, alokasi dan penghapusan berulang dapat menjadi overhead dan menghasilkan lonjakan frame time.

### C. Efek forge

**Fakta kode:**
- Tahap lebur mengubah skala api dan energi cahaya setiap frame.
- Tahap tuang memutar crucible dan menampilkan aliran cairan.
- Tahap hasil memutar blade setiap frame.
- `_sparks()` membuat node efek sebanyak `20 + tier * 20`; tiap partikel memakai tween dan dihapus setelah selesai.
- Efek pukulan forge juga memicu camera shake dan debris.

**Risiko:** jumlah percikan meningkat berdasarkan tier. Satu hasil forge dapat membuat puluhan node sementara. Belum ada batas jumlah efek global atau pengujian ketika efek lain terjadi bersamaan.

### D. Lingkungan dan pencahayaan

**Fakta kode:**
- Environment memakai background color, ambient light, fog depth, dan satu DirectionalLight3D.
- Saat pemain masuk/keluar gua, `cave_mix` bergerak menuju nilai target; `_sky()` mengubah background, fog color, dan ambient color.
- Objek dengan material `glow` memakai shading unshaded.

**Risiko:** tidak ditemukan pengaturan shadow quality, shadow distance, atau opsi pengurangan efek pada file yang diaudit. Shadow setting aktual dari renderer/project configuration belum dapat dipastikan hanya dari file ini. Satu directional light tidak otomatis berarti biaya shadow kecil; status shadow perlu diperiksa dari project settings dan diuji di perangkat.

### E. Audio

**Fakta cakupan audit:** tidak ditemukan pemanggilan `AudioStreamPlayer`, pemuatan audio stream, atau pemutaran SFX/BGM pada file yang diperiksa.

**Dampak desain:** aksi seperti tebasan, pukulan, tambang, material terkumpul, level-up, interaksi, dan proses forge belum memiliki bukti feedback audio pada cakupan ini.

**Rekomendasi:** jika audio ditambahkan, mulai dari SFX pendek untuk aksi penting dan volume/mute control. Musik latar bukan prioritas sebelum performa, ukuran file, dan kebutuhan audio dasar diketahui. Hindari memutar suara baru setiap frame atau menumpuk suara identik tanpa batas.

## 3. Struktur performa yang sudah membantu

### A. Static world batching dengan MultiMesh

**Fakta kode:** `world.gd` mengumpulkan transform dan warna ke dalam batch berdasarkan pasangan tekstur/shape, lalu membuat `MultiMeshInstance3D` per batch dalam tiap wilayah. Dekorasi seperti pepohonan, rumput, batu, rumah, dan jalan masuk ke sistem ini.

**Nilai positif:** banyak benda statis digabung ke instancing sehingga tidak perlu satu MeshInstance3D terpisah untuk setiap dekorasi.

**Batas:** batching dilakukan per wilayah dan kombinasi material/shape, jadi tetap ada sejumlah MultiMeshInstance3D. MultiMesh mengurangi overhead instance, tetapi tidak menghilangkan biaya vertex, fragment, overdraw, material, atau shadow.

### B. Penyembunyian wilayah

**Fakta kode:** `_stream()` mengatur `visible` wilayah berdasarkan jarak pemain dan radius wilayah.

**Koreksi istilah:** ini visibility culling sederhana, bukan streaming aset atau pemuatan wilayah bertahap. Semua wilayah dibangun saat `World.build()` dipanggil di awal; node hanya disembunyikan/ditampilkan setelahnya.

**Risiko:** waktu startup dan memori awal tetap menanggung pembuatan semua wilayah. Benda yang disembunyikan juga tetap berada dalam struktur scene dan memakai memori.

### C. Pembuatan tekstur prosedural

**Fakta kode:**
- `tex.gd` membuat tekstur grayscale berukuran 1024×1024 untuk beberapa jenis permukaan.
- Pembuatan tekstur melibatkan ribuan operasi pengisian pixel dan mipmap.
- Hasil tekstur dan material disimpan dalam cache statis agar tidak dibuat ulang untuk key yang sama.

**Risiko utama:** biaya pembuatan pertama dapat menambah waktu startup dan penggunaan memori. Cache mengurangi pembuatan ulang, tetapi tidak menghilangkan biaya tekstur yang sudah dibuat. Ukuran memori aktual bergantung format, mipmap, kompresi, dan penggunaan renderer; belum diukur.

### D. Beban per frame

**Fakta kode:** `main.gd` menjalankan gerakan pemain, animasi, iterasi target, AI musuh, timer, camera, visibility wilayah, dan pembaruan HUD melalui `_process(delta)`. Saat ini jumlah target yang dibuat pada awal permainan relatif sedikit dan tetap.

**Risiko skala:** loop target dan wilayah bersifat linear terhadap jumlah entri. Pada ukuran prototipe sekarang hal ini tampak terkendali, tetapi penambahan ratusan NPC/musuh/objek dinamis akan mengubah profil beban. Jangan menambah populasi besar sebelum pengukuran.

## 4. Temuan dan prioritas

| Prioritas | Temuan | Status |
|---|---|---|
| Tinggi | Belum ada hasil profiling FPS/frame time di perangkat target | Belum tervalidasi |
| Tinggi | Semua wilayah dibuat saat startup; visibility bukan streaming | Fakta kode |
| Tinggi | Tekstur prosedural 1024×1024 dibuat saat pertama dibutuhkan | Fakta kode |
| Menengah | Debris dan sparks membuat node/tween sementara | Fakta kode |
| Menengah | Tidak ditemukan audio playback pada cakupan file audit | Cakupan terbatas |
| Menengah | Pengaturan shadow/renderer belum diperiksa | Belum diketahui |
| Menengah | Tidak ada opsi reduce effects yang terlihat pada file yang diperiksa | Cakupan terbatas |
| Rendah | Animasi karakter memperbarui beberapa transform setiap frame | Fakta kode; biaya belum diukur |

## 5. Rekomendasi (belum disetujui)

1. **Buat baseline pengukuran sebelum optimasi.** Catat FPS dan frame time saat diam di desa, bergerak di hutan, memasuki gua, melawan banyak target, dan menyelesaikan forge.
2. **Ukur startup dan memori.** Catat waktu dari launch sampai kontrol aktif, penggunaan RAM setelah masuk dunia, serta perubahan saat berpindah wilayah.
3. **Profiling GPU dan CPU secara terpisah.** Jangan menganggap semua penurunan FPS berasal dari shader; proses CPU, draw call, shadow, fill rate, dan alokasi node dapat menjadi penyebab berbeda.
4. **Uji shadow sebagai variabel tersendiri.** Bandingkan shadow aktif/nonaktif dan kualitas/distance yang tersedia pada renderer. Pilih berdasarkan hasil visual dan frame time.
5. **Batasi efek sementara bila profiling menunjukkan spike.** Kandidat pertama adalah jumlah debris/sparks bersamaan, bukan menghapus semua feedback.
6. **Pertimbangkan pooling hanya jika terbukti perlu.** Untuk frekuensi efek rendah, pooling menambah kompleksitas dan bisa lebih buruk daripada pembuatan node sederhana.
7. **Evaluasi biaya startup tekstur.** Jika startup terlalu lama atau memori tinggi, pertimbangkan tekstur lebih kecil/terkompresi atau aset siap pakai; jangan mengubah sebelum pengukuran.
8. **Audio bertahap.** Tambahkan SFX inti setelah jalur audio dan kontrol volume tersedia. Uji ukuran aset, latensi, overlap suara, dan penggunaan memori.
9. **Sediakan opsi pengurangan efek hanya jika dibutuhkan.** Prioritas kandidat: matikan camera shake, kurangi debris/sparks, dan turunkan shadow. Jangan membuat menu grafis kompleks sebelum tahu bottleneck.

## 6. Argumen penyeimbang

Menghapus efek secara agresif memang dapat mengurangi beban, tetapi juga menghilangkan kejelasan benturan, rasa berat serangan, dan kepuasan proses forge. Sebaliknya, menambah audio, partikel, glow, dan animasi tanpa batas dapat membebani perangkat.

Jadi sasaran bukan efek sesedikit mungkin. Sasaran adalah feedback yang terbaca dengan biaya terukur. MultiMesh dan cache sudah merupakan fondasi optimasi yang baik, tetapi belum membuktikan performa di ponsel kelas rendah.

## 7. Rencana validasi runtime

- Jalankan build pada perangkat target dan catat model, versi Android, renderer, resolusi, serta mode baterai.
- Ukur FPS/frame time selama minimal beberapa menit pada tiap skenario yang sama.
- Uji desa, hutan, rawa, gua, boss fight, dan forge.
- Bandingkan scene diam dengan scene saat semua efek aktif.
- Catat spike ketika debris/sparks dibuat dan saat tekstur pertama kali dibuat.
- Catat RAM setelah startup dan setelah eksplorasi beberapa wilayah.
- Bandingkan shadow aktif/nonaktif; jangan mengubah beberapa variabel sekaligus.
- Periksa apakah wilayah jauh benar-benar tidak dirender ketika disembunyikan.
- Jika audio ditambahkan, uji beberapa SFX bersamaan dan kontrol mute/volume.
- Ulangi pengujian setelah perubahan agar regresi terlihat.

## 8. Batas audit

Audit ini statis. Tidak ada klaim angka FPS, RAM, waktu startup, konsumsi baterai, draw call, atau ukuran build. Pengaturan project/renderer yang tidak termasuk file yang diperiksa belum dapat dinilai. Tidak ada kode gameplay atau aset yang diubah.

## 9. Topik analisis berikutnya

**Tutorial, Onboarding & First-Session Experience** — memeriksa bagaimana pemain baru memahami kontrol, tujuan awal, gathering, combat, forge, quest, dan sistem progres tanpa bantuan pengembang.
