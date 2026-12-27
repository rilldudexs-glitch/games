# Dependency & Data Flow Audit

**Status:** Audit statis; belum diuji di runtime.  
**Branch:** `main`  
**Tanggal:** 2026-12-27  
**Sumber utama:** `main.gd`, `character.gd`, `world.gd`, `forge.gd`, `items.gd`, `ui.gd`.  
**Batas:** Tidak ada kode gameplay, aset, formula, atau save pemain yang diubah.

## 1. Ringkasan eksekutif

Arsitektur saat ini memakai `main.gd` sebagai coordinator sekaligus pemilik mayoritas state gameplay. Modul lain punya batas fungsi yang cukup terlihat, tetapi belum memiliki kontrak data yang sepenuhnya mandiri:

- `main.gd` memiliki inventory, senjata, stat, EXP, level, koin, quest, HP, target dunia, kamera, input, UI, save/load, reward, dan orkestrasi forge.
- `world.gd` membangun geometri statis, region, dan daftar obstacle; ia mengembalikan `solids` dan `regions` untuk dipakai main.
- `character.gd` mengelola visual, pose, alat yang dipegang, dan animasi. Ia memberi tahu main kapan frame hantaman terjadi melalui nilai balik `animate()`, bukan signal combat.
- `forge.gd` mengelola state minigame dan UI forge. Ia menerima Dictionary inventory dari main, menyimpan daftar ore terpilih sendiri, lalu mengirim signal `done(ores, score)`.
- `items.gd` menjadi kumpulan data dan fungsi kalkulasi hasil forge, tetapi validasi input fungsi forge masih minim.
- `ui.gd` hanya menggambar ikon; bukan pemilik state UI atau gameplay.

**Kesimpulan:** masalah utama bukan jumlah file, melainkan batas kepemilikan dan kontrak perubahan state. Ada coupling langsung antara main dan detail internal Forge, transaksi forge belum divalidasi secara menyeluruh, dan penyimpanan dilakukan dari beberapa jalur efek samping.

## 2. Peta kepemilikan state

| State | Pemilik aktual | Pembaca utama | Penulis/perubahan | Persistensi |
|---|---|---|---|---|
| Inventory `inv` | `main.gd` | UI bag, Forge, quest, gathering, save | gathering, quest turn-in, callback forge, load | Ya |
| Daftar senjata `weapons` | `main.gd` | bag, combat, forge callback, save | callback forge, load | Ya |
| Senjata aktif `equipped` | `main.gd` | combat, hotbar, bag | equip, auto-equip forge, load | Ya |
| Tool aktif `tool` | `main.gd` | input, visual karakter | select, act, forge selesai, equip/wear | Tidak |
| Outfit `outfit` | `main.gd` | Character.dress, bag | wear, load | Ya |
| Level/EXP/stat points/stats | `main.gd` | HUD, bag, combat, movement, HP | `_gain_xp`, `allocate_stat`, load | Ya |
| Coins | `main.gd` | HUD, reward, save | kill reward, quest reward, load | Ya |
| Quest index/accepted/kills | `main.gd` | HUD, NPC dialog, count() | `_talk`, `_count_kill`, load | Ya |
| HP | `main.gd` | HUD, enemy damage, level-up, VIT, quest | damage musuh, level-up, VIT, quest, load initialization | Tidak; HP diisi penuh saat startup |
| Target/node HP/dead | `main.gd` dalam `targets: Array[Dictionary]` | action selection, combat, AI, stream, collision | spawn, impact, AI movement, respawn | Tidak |
| Forge session | `forge.gd` | Forge UI/process; main membaca sebagian field | pick, press/release, process, close | Tidak |
| Kamera/yaw/pitch/zoom | `main.gd` | input, camera update, cinematic | input, camera update; Forge cinematic mengubah kamera melalui main | Tidak |
| UI state (bag tab, panel visibility, toast/dialog timer) | Terutama `main.gd`; sebagian visual di Forge | input, HUD, bag, forge | open/close bag, dialog, toast, Forge | Tidak |
| World static data | `world.gd` saat build; hasil disimpan di main | movement collision, stream | world build; main menyimpan hasil `solids/regions` | Tidak |

### Penilaian kepemilikan

1. **Confirmed:** main adalah sumber kebenaran untuk inventory dan progres pemain. Forge tidak mengurangi inventory secara langsung; ia hanya menerima referensi Dictionary untuk membaca stok dan mengembalikan daftar ore yang dipilih.
2. **Confirmed:** target dunia adalah Dictionary yang dibuat dan dimiliki main. AI, HP, respawn, reward, dan quest kill progress semuanya dikelola di main.
3. **Confirmed:** Forge memiliki state sesi sendiri (`ores`, `scores`, `step`, `hits`, `value`, dan lain-lain), tetapi main tetap mengakses sebagian detail internalnya.
4. **Confirmed:** data statis item, musuh, quest, rarity, dan kalkulasi senjata berada di `items.gd`; state aktual pemain tidak berada di sana.
5. **Risiko desain:** main menjadi satu-satunya tempat yang mengorkestrasi banyak domain. Perubahan di satu sistem dapat menimbulkan efek samping pada sistem lain karena fungsi-fungsi tersebut berbagi state yang sama.

## 3. Dependency map

```mermaid
flowchart TD
    MAIN[main.gd - coordinator dan state gameplay]
    WORLD[world.gd - world geometry dan regions]
    CHAR[character.gd - visual dan animasi]
    FORGE[forge.gd - sesi minigame]
    ITEMS[items.gd - data dan kalkulasi]
    TEX[tex.gd - material/mesh helpers]
    UI[ui.gd - ikon]

    MAIN --> WORLD
    MAIN --> CHAR
    MAIN --> FORGE
    MAIN --> ITEMS
    MAIN --> TEX
    MAIN --> UI
    WORLD --> TEX
    CHAR --> TEX
    FORGE --> ITEMS
    FORGE --> TEX
```

Catatan: diagram ini menggambarkan dependency script yang terlihat dari preload/pemanggilan langsung, bukan seluruh relasi node runtime.

### Coupling yang paling penting

- **Main → Forge internals:** main membaca `forge.step`, `forge._camera_jump`, `forge.cam_pos`, dan `forge.cam_look` untuk mengatur transisi kamera/lifecycle. Ini membuat perubahan internal Forge berpotensi mematahkan main.
- **Forge → main melalui world reference:** `Forge.setup(self, style)` menerima node main sebagai `world`; Forge memakai referensi tersebut untuk operasi scene/camera.
- **Inventory shared reference:** Forge menyimpan `inv = materials`. Ini adalah akses baca terhadap Dictionary yang sama, bukan salinan snapshot. Karena main tidak mengurangi stok saat pemilihan, konsumsi baru terjadi di callback selesai.
- **World → main melalui hasil build:** main mengambil `world.solids` dan `world.regions`, lalu mengelola collision sederhana dan visibility region.
- **Character → main melalui return value:** main memanggil `player.animate()`; nilai boolean menjadi pemicu `_impact()`. Timing combat bergantung pada kontrak implisit ini.

## 4. Alur data end-to-end

### 4.1 Serangan → damage → kematian musuh → reward → quest → save

1. Input tombol aksi memanggil `act()`.
2. `context()` menentukan aksi dari NPC, target terdekat, atau landasan.
3. Untuk serangan/gathering, main memanggil `_nearest()`, mengatur arah karakter, menyimpan Dictionary target ke `pending`, memilih tool, lalu memulai `player.start_swing()`.
4. Setiap frame, `player.animate(delta, moving)` mengembalikan `true` tepat saat melewati `Character.HIT_AT`. Main kemudian memanggil `_impact()`.
5. `_impact()` mengosongkan `pending`, memvalidasi target belum mati dan jarak saat impact tidak lebih dari 4 unit, lalu mengurangi HP target.
6. Jika target masih hidup, target musuh ditampilkan di panel HP. Jika mati, target disembunyikan dan timer respawn diisi.
7. Untuk musuh biasa/boss, main menambah koin dan EXP; boss juga menambah Inti Bara. `_count_kill()` hanya menambah counter jika quest yang cocok sedang aktif.
8. `_gain_xp()` dapat menaikkan level, menambah stat points, dan memulihkan HP. Fungsi ini memanggil `_save()`.
9. Setelah reward branch selesai, `_impact()` juga memanggil `_save()`.

**Temuan:**
- Reward, kill progress, dan save bukan satu transaksi terpusat. Save dapat terjadi dari `_gain_xp()` sebelum fungsi reward selesai, lalu disimpan lagi di akhir `_impact()`.
- Pada urutan saat ini, perubahan reward utama (koin, kill count, item boss) dilakukan sebelum `_gain_xp()`; save di akhir impact menangkap keadaan final. Namun pola ini rapuh jika kelak ada operasi baru setelah pemanggilan `_gain_xp()`.
- HP target dan status respawn tidak disimpan. Musuh/node akan dibangun ulang dengan HP penuh pada startup.
- `pending` menyimpan Dictionary target yang dipilih sebelumnya. Target divalidasi ulang berdasarkan status mati dan jarak saat impact, tetapi belum ada identitas target bertipe atau kontrak target khusus.
- Tidak ada bukti race condition multithread; alur yang diperiksa berjalan pada callback/frame Godot. Risiko utamanya adalah coupling dan urutan efek samping, bukan concurrency yang sudah terbukti.

### 4.2 Gathering → node HP → inventory → EXP → quest → save

1. Pemain memilih aksi di dekat node. Main memilih target terdekat dan menyimpan referensinya ke `pending`.
2. Animasi karakter mencapai frame hantaman, lalu `_impact()` mengurangi HP node sebesar **1**.
3. Jika HP node habis, node disembunyikan dan mendapat timer respawn **8 detik**.
4. Main menambah satu unit material ke `inv`.
5. Main memberi EXP berdasarkan tier material: `8 + tier * 4`.
6. Quest bahan membaca jumlah inventory melalui `count()`; tidak ada event khusus yang dikirim ke Quest.
7. `_gain_xp()` menyimpan progres; `_impact()` juga menyimpan setelah reward branch.

**Temuan:**
- Quest progress bahan adalah pembacaan state inventory saat HUD/dialog diperbarui, bukan counter event tersendiri. Material yang dikumpulkan sebelum quest diterima tetap dapat memenuhi objective.
- Tool yang dipilih otomatis sesuai jenis node, tetapi damage gathering tetap 1 per impact; tidak ada jalur tool mastery/efficiency.
- Node HP, timer, dan status hidup berada di Dictionary target dalam main. Tidak disimpan.
- Tidak ditemukan notifikasi/event inventory changed; UI bag dibangun ulang saat dibuka, sehingga pembaruan terlihat saat panel dibuat ulang.

### 4.3 Forge → pilih tiga ore → minigame → konsumsi → senjata → EXP → save

1. Main memeriksa total stok ore minimal tiga, lalu memanggil `_start_forge()`.
2. Main memanggil `forge.open(inv)`. Forge menyimpan referensi Dictionary inventory yang sama dan mengosongkan `ores` serta `scores`.
3. `pick(o)` memeriksa stok tersedia dikurangi jumlah ore yang sudah dipilih. Pemilihan hanya mengubah array sesi Forge, bukan inventory.
4. Forge menjalankan tahap lebur, tuang, tempa enam pukulan, celup, dan hasil. Score disimpan dalam `scores`.
5. `_result()` memanggil `Items.forge(ores, _total())` untuk preview hasil. Ini menghitung hasil tanpa mengubah inventory.
6. Saat pemain menekan Ambil, `finish()` menyalin daftar ore dan score, memanggil `close()`, lalu mengirim signal `done(used, score)`.
7. Main menerima signal di `_forged()`, mengurangi stok tiap ore, membuat Dictionary senjata lewat `Items.forge()`, menambah senjata, memberi EXP, melakukan auto-equip, memperbarui visual/hotbar, lalu save.

**Temuan:**
- **Kekuatan saat ini:** pembatalan sebelum Ambil tidak mengonsumsi material karena pengurangan hanya terjadi di callback `done`.
- **Risiko integritas:** `_forged()` mengurangi inventory sebelum hasil `Items.forge()` divalidasi. Fungsi `Items.forge()` mengasumsikan tiga ore valid dan score masuk akal; tidak ada guard menyeluruh untuk jumlah, key, stok, atau rentang score.
- **Risiko transaksi:** konsumsi ore, pembuatan senjata, auto-equip, EXP, dan save tersebar dalam satu callback tanpa validasi awal/rollback. Jalur UI normal membatasi input, tetapi kontrak signal dapat dipanggil dengan data invalid oleh perubahan kode lain.
- Preview dan hasil final menghitung resep dua kali. Ini bukan bug dengan fungsi deterministik saat ini, tetapi dapat menghasilkan ketidaksamaan bila formula atau input berubah di antara preview dan commit.
- Signal `done` hanya membawa ore dan score; tidak membawa hasil yang sudah divalidasi atau ID transaksi.
- Forge mengelola close dan mengirim signal secara sinkron. Tidak ditemukan bukti race condition pada callback ini.
- Main mengamati `forge.step == ""` dan posisi NPC untuk memanggil cleanup `_end_forge()`. Lifecycle sesi Forge jadi terbagi antara Forge dan main.

### 4.4 Level-up → stat points → HP → HUD → save

1. Reward aktivitas memanggil `_gain_xp(amount, reason)`.
2. EXP ditambahkan ke `player_xp`; loop menghitung beberapa level-up jika EXP mencukupi.
3. Setiap level memberi 3 stat points.
4. Jika naik level, HP diisi ke `_max_hp()`.
5. `_gain_xp()` memanggil `_save()`.
6. HUD membaca level, EXP threshold, stat points, HP, dan coins langsung dari state main setiap update.
7. Bag Status dibangun dari nilai `stats`, `stat_points`, dan formula helper. Setelah alokasi stat, jika bag terbuka, tab Status dibangun ulang.

**Temuan:**
- Progresi dan formula stat seluruhnya dimiliki main, bukan Items/Character.
- Perubahan EXP memiliki efek samping level-up, stat points, dan HP heal dalam satu fungsi; caller tidak menerima hasil terstruktur tentang jumlah level yang naik.
- HUD melakukan polling/read langsung terhadap state main, bukan menerima event perubahan state.
- Alokasi VIT menambah current HP sebesar 2 dan membatasi ke max HP. Level-up memulihkan HP penuh.
- EXP dan stat points disimpan, tetapi invariant antar level, XP, stat points, dan stat belum divalidasi penuh saat load.

### 4.5 Quest → objective → reward → save

1. `_talk()` menerima quest jika `accepted == false`.
2. Jika quest aktif, `count(key)` membaca inventory, jumlah senjata, atau kill counter.
3. Saat objective terpenuhi, material objective dikonsumsi bila key merupakan inventory key; quest index bertambah dan accepted di-reset.
4. Coins ditambah, lalu `_gain_xp()` memberi EXP dan melakukan save.
5. HP dipulihkan penuh, dialog diperbarui, dan `_save()` dipanggil lagi.

**Temuan:**
- Objective memiliki tiga semantik berbeda: inventory saat ini, total senjata yang dimiliki, dan kill yang hanya dihitung saat quest cocok aktif.
- Tidak ada event bus quest. HUD dan dialog membaca progres dari sumber state masing-masing.
- Save pertama dari `_gain_xp()` terjadi sebelum HP quest dipulihkan; save kedua di akhir `_talk()` menangkap HP final. Jika proses berhenti di antara dua save, state yang tersimpan dapat berbeda dari hasil final yang terlihat dimaksud.
- Ini adalah risiko urutan penulisan, bukan bukti bahwa kehilangan data pernah terjadi.

## 5. Hidden side effects dan notifikasi perubahan

| Fungsi/aksi | Efek samping yang terjadi |
|---|---|
| `_gain_xp()` | Mengubah EXP, level, stat points, HP, toast, dan langsung save |
| `allocate_stat()` | Mengubah stat dan poin; VIT juga mengubah HP; save; toast; dapat membangun ulang tab Status |
| `_impact()` | Mengubah target HP/dead, visual, inventory/koin/kill/EXP, toast, dan save |
| `_forged()` | Mengurangi ore, menambah senjata, EXP, auto-equip, tool, visual, hotbar, save, toast |
| `_talk()` | Mengubah accepted/quest, konsumsi bahan, koin, EXP, HP, dialog, dan save |
| `equip()` | Mengubah equipped/tool/visual/hotbar, save, dan membangun ulang bag |
| `wear()` | Mengubah outfit/visual, membatalkan swing/pending, save, menutup bag, toast |
| `Forge.finish()` | Menyalin input transaksi, menutup sesi, mengirim signal hasil |

**Notifikasi perubahan:**
- Forge memiliki signal `done` dan `hammered`.
- Character tidak mengirim signal hit; ia mengembalikan boolean dari `animate()`.
- Tidak ditemukan signal terpusat untuk inventory, stat, quest, HP, coins, atau enemy state.
- Main memperbarui HUD dengan membaca state secara langsung setiap frame.
- Tidak ada pola event-driven yang konsisten. Ini masih dapat diterima untuk prototype kecil, tetapi membuat perubahan UI dan sistem saling mengetahui struktur state internal.

## 6. Risiko integritas dan lifecycle

| Prioritas | Temuan | Status | Dampak |
|---|---|---|---|
| P1 | Forge callback mengonsumsi ore sebelum validasi defensif menyeluruh terhadap payload dan hasil resep | Risiko nyata dari kode; belum direproduksi | Payload invalid dapat merusak inventory atau menyebabkan error saat kalkulasi |
| P1 | Save langsung menimpa file utama dan tidak melaporkan kegagalan ke UI | Temuan statis terkonfirmasi | Gangguan saat penulisan berpotensi meninggalkan save tidak lengkap; kegagalan tidak terlihat pemain |
| P1 | State progres tersebar dalam main dan beberapa fungsi melakukan save sebagai efek samping | Temuan statis terkonfirmasi | Urutan perubahan dan save sulit diaudit; penambahan operasi dapat menyimpan snapshot antara |
| P1 | Main membaca field internal Forge untuk kamera/lifecycle | Coupling terkonfirmasi | Refactor Forge dapat merusak transisi kamera atau cleanup |
| P2 | Dictionary target tidak memiliki tipe/kontrak eksplisit | Temuan statis terkonfirmasi | Salah key/type dapat menjadi error runtime dan memperbesar biaya perubahan |
| P2 | Forge menerima shared Dictionary inventory dan mengirim hanya ore/score saat selesai | Temuan statis terkonfirmasi | Batas transaksi bergantung pada asumsi bahwa state inventory tidak berubah selama sesi |
| P2 | Quest progress menggunakan beberapa semantik yang berbeda | Temuan statis terkonfirmasi | Pemain dapat menganggap semua objective menghitung aksi setelah quest diterima, padahal tidak |
| P2 | Save dilakukan di tengah alur reward lalu diulang setelah caller selesai | Temuan statis terkonfirmasi | Save dapat merekam state antara jika proses terhenti di timing tertentu |
| P3 | UI polling state main dan panel tertentu dibangun ulang secara manual | Temuan statis terkonfirmasi | Risiko tampilan stale jika ada jalur perubahan yang lupa memperbarui panel |
| P3 | Target/node HP, respawn, dan posisi musuh tidak persisten | Perilaku kode terkonfirmasi; apakah desain salah belum diputuskan | Dunia reset saat restart; dapat menjadi masalah jika desain mengharapkan dunia persisten |
| P3 | Camera state dan Forge camera state saling diorkestrasi main | Coupling terkonfirmasi | Perubahan urutan close/cinematic berpotensi meninggalkan kamera dalam state salah |

Tidak ada bukti dari audit statis ini tentang:
- race condition multithread;
- duplikasi reward yang benar-benar terjadi saat runtime;
- kehilangan save yang pernah dialami pemain;
- crash ketika payload forge invalid;
- node leak atau orphan node yang sudah terbukti.

Semua hal tersebut tetap menjadi target pengujian, bukan fakta yang diklaim terjadi.

## 7. Rekomendasi perbaikan berurutan

### Tahap 1 — Tetapkan kontrak transaksi Forge

Sebelum refactor besar:
1. Validasi jumlah ore tepat tiga, semua key termasuk dalam `Items.ORES`, stok cukup, dan score finite dalam rentang 0..1.
2. Hitung hasil resep sekali setelah validasi.
3. Terapkan perubahan inventory dan penambahan senjata sebagai satu operasi commit yang jelas.
4. Jika validasi gagal, jangan ubah inventory, senjata, EXP, atau equipped.
5. Ganti akses main ke field internal Forge dengan API publik seperti status sesi, camera request, dan signal selesai/batal.
6. Pastikan close/cancel selalu membersihkan state visual, input, kamera, dan posisi NPC melalui satu lifecycle yang jelas.

### Tahap 2 — Pisahkan save dari fungsi reward

1. Buat satu fungsi transaksi progres yang mengubah state terlebih dahulu, lalu meminta satu save setelah operasi selesai.
2. Hindari `_gain_xp()` menulis save sendiri; jadikan ia menghitung/mengubah progres dan mengembalikan hasil level-up.
3. Pemanggil menentukan kapan seluruh reward selesai dan kapan menyimpan.
4. Tambahkan penanganan error penulisan, file sementara/atomic replace, dan backup sesuai kebutuhan.
5. Tetapkan invariant save/load untuk level, XP, stat points, stat, senjata, dan equipped index.

### Tahap 3 — Perjelas kontrak data target

1. Tentukan bentuk data target yang wajib dan validasi saat spawn.
2. Jika jumlah jenis target dan perilakunya bertambah, pertimbangkan class/resource typed untuk target; jangan migrasikan seluruh Dictionary sekaligus.
3. Pisahkan data definisi musuh/material dari state runtime HP, respawn, dan posisi.
4. Pertahankan main sebagai coordinator selama masih efektif; pindahkan tanggung jawab hanya jika batas modul memberi manfaat nyata.

### Tahap 4 — Kurangi coupling UI dan progression

1. Buat fungsi API untuk membaca snapshot status/inventory/quest, bukan membiarkan modul lain mengakses field internal.
2. Untuk sekarang, polling HUD boleh dipertahankan jika terbukti ringan; event bus global tidak wajib.
3. Pastikan semua panel yang terbuka memperbarui data setelah mutasi terkait.
4. Pertahankan aturan quest yang ada sampai semantiknya diputuskan secara desain dan diuji.

## 8. Argumen tandingan: jangan terlalu cepat memecah semua sistem

Untuk prototype, coordinator tunggal sering lebih mudah dipahami daripada banyak manager dan signal. Polling HUD juga belum tentu menjadi bottleneck, dan Dictionary belum tentu bermasalah selama struktur kecil serta konsisten.

Karena itu, rekomendasi bukan membuat event bus, Autoload, atau manager untuk setiap sistem. Prioritas yang paling berdasar adalah:
1. kontrak API Forge;
2. validasi dan batas transaksi forge;
3. satu titik save setelah perubahan progres lengkap;
4. invariant data saat load.

Refactor lain menunggu bukti bahwa kompleksitas atau bug benar-benar membutuhkannya.

## 9. Validasi runtime yang belum dilakukan

Semua poin ini **NOT RUN**:
- Godot parser dan startup pada project saat ini.
- Membatalkan forge di setiap tahap dan memeriksa stok.
- Menguji payload ore invalid atau stok berubah selama sesi forge.
- Memastikan satu forge menghasilkan tepat satu senjata, satu konsumsi bahan, dan satu reward EXP.
- Memaksa kegagalan penulisan save dan memeriksa feedback.
- Mematikan aplikasi pada beberapa titik transaksi quest/reward.
- Menguji save/load setelah beberapa level-up sekaligus.
- Menguji target yang bergerak keluar jarak antara pemilihan dan frame impact.
- Menguji transisi kamera dan posisi NPC saat forge dibuka, dibatalkan, dan selesai.
- Mengukur dampak polling HUD atau perubahan struktur data pada perangkat target.

## 10. Keputusan yang belum diambil

Dokumen ini tidak menganggap rekomendasi sebagai keputusan desain atau instruksi implementasi. Belum ada perubahan kode.

**Urutan kerja yang direkomendasikan selanjutnya:** buat **Risk Register & Refactor Roadmap** yang menggabungkan temuan audit sistem, QA, arsitektur, dan data flow; urutkan berdasarkan dampak, bukti, ketergantungan, serta kriteria selesai. Setelah roadmap disepakati, implementasi dilakukan per tahap dengan test/regression gate.
