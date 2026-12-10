# Qanterin

**Pesanan panas, antar secepat kilat!**

Qanterin adalah game mobile 3D low-poly untuk Android. Kamu jadi kurir motor andalan kota kecil: jemput makanan hangat di warung, salip waktu, jangan sampai pesanan terguncang, lalu antar ke pintu pelanggan. Makin cepat dan makin utuh makanannya, makin banyak bintang dan tip yang kamu kumpulkan.

## Versi tools

| Tool | Versi |
|---|---|
| Godot | 4.7.2 stable (standar, GDScript) |
| Blender | 5.3 |
| Git LFS | 3.6+ |
| JDK | 17 (Temurin) |
| Android SDK | platform 36, build-tools 36.1.0 |

## Struktur repo

```
game/      Proyek Godot (buka game/project.godot)
blender/   File .blend sumber aset
docs/      Dokumen desain dan aset toko Play Store
```

## Cara membuka proyek

1. Clone repo ini, lalu jalankan `git lfs install` sekali di PC.
2. Buka Godot 4.7.2, klik **Import**, pilih `game/project.godot`.
3. Tekan **F5** untuk menjalankan game. Kontrol PC: tombol panah + Spasi.

## Membuat ulang aset

- Model 3D buatan sendiri (aksesoris, jalan, pohon, hiasan): `blender -b --factory-startup -P blender/buat_aset.py`
- Model dari paket (motor, kurir, warga, mobil, bus, bangunan, rambu): `blender -b --factory-startup -P blender/impor_pack.py -- [motor kendaraan bangunan properti karakter]`
  - Sumber paket di `C:\Users\ADMIN\Documents\blender` (ubah lewat env `QANTERIN_PACK`); hasil di `game/assets/models/motor`, `game/assets/models/pack`, `game/assets/textures/pack`.
  - Motor kurir dibuat oleh `Motorcycle - Des 2026/buat_motor.py` di folder paket (9 motor: Matic/Bebek/Sport × 3 desain, semua dengan box makanan).
  - Pose naik motor kurir dihitung otomatis dari aksi Sitting + IK ke setang & pijakan kaki; data kepala untuk helm ada di `pack/karakter.json`.
  - `--cek` merender gambar cek ke folder `QANTERIN_CEK`. Struktur node hasil impor: `CEK=res://... godot --headless --path game -s tests/cek_aset.gd`.
  - Apartemen belum dipakai (menunggu kota berikutnya).
- Helm & topi kurir (ruang "kepala satuan", ikut kepala tiap karakter): `blender -b --factory-startup -P blender/buat_helm.py`
- Baju kurir (jaket lengan panjang dua warna, sarung tangan, celana panjang) diatur `_courier_outfit()` di `impor_pack.py`; pose naik motor dibuat per motor (`Ride_Matic_1` dst.) dan telapak tangan dipaskan ke genggaman setang.
- Suara & musik (disintesis sendiri, bebas royalti): `blender -b --factory-startup -P tools/buat_audio.py`
- Tema UI (setelah mengubah `scripts/ui_theme.gd`): `godot --headless --path game res://tests/buat_tema.tscn`
- Uji otomatis: `godot --path game res://tests/autotest.tscn` (mereset progres simpanan di PC)

## Menambah item Garasi Gaya

1. (Opsional) buat model di `blender/buat_aset.py` dengan titik pasang yang sama (lihat komentar di file), lalu jalankan ulang skripnya.
   Bagian yang bisa dicat memakai material `cat_bodi`, `jaket`, `cat_helm`, `cat_tas`, atau `cat_knalpot`.
2. Tambahkan satu baris di `ITEMS` pada `game/scripts/catalog.gd` (slot, nama, harga, model, warna).
3. Untuk hadiah Pass, daftarkan juga di `PASS_FREE` / `PASS_PREMIUM_SPECIAL` pada `game/scripts/quests.gd`.

## Lalu lintas & profil

- NPC kota: `game/scripts/traffic.gd` (jumlah & jenis), `npc_vehicle.gd` (lajur kiri, belok di perempatan, berhenti kalau ada yang di depan), `npc_walker.gd` (trotoar & menyeberang).
- Profil Kurir: `game/scripts/profile_screen.gd`; lencana di `game/scripts/badges.gd` (tambah lencana = tambah satu baris).

## Animasi & efek ("bikin hidup")

- Motor dirakit dari bagian terpisah (RiderVisual): roda (oda_*.glb, diatur lewat wheel/wheel_r di item motor) berputar, badan mengayun (suspensi), kurir condong, kepala menoleh saat belok.
- Warga dirakit dari warga_badan + warga_kaki + warga_lengan, kaki & tangan berayun saat jalan.
- Kamera: sudut pandang melebar saat ngebut, miring saat belok, guncang saat tabrakan, garis kecepatan di HUD (SpeedLines).
- Partikel ringan (CPUParticles): asap knalpot, debu, uap makanan, percikan tabrakan (MotorFx), konfeti bintang 5 di HUD.
- Kota: kabut tipis, tonemap filmic + warna hangat, lampu jalan, pagar rumah, pot tanaman, papan menu warung (MultiMesh, sedikit draw call).
- UI: layar memudar masuk, panel muncul membal, semua tombol membal saat ditekan (otomatis lewat UiTheme), uang di HUD berhitung naik.
## Gaya karakter

- Kurir & warga memakai karakter low-poly berkerangka (4 pria, 4 wanita) dengan animasi asli (Walk, Idle) dan pose naik motor per jenis motor. Baju kurir = material `Q_jaket`, baju warga = `Q_baju` (dicat lewat Catalog/Traffic). Helm & topi dari `buat_helm.py` dipasang lewat matriks `helm` di `pack/karakter.json`.
- Tingkat tumpul sudut tiap aset diatur di tabel `gaya` dalam `blender/buat_aset.py` (karakter paling bulat, perabot kota tetap tajam supaya ringan).
- Garis tepi kartun: `assets/shaders/garis_tepi.gdshader`, dipasang lewat `RiderVisual.add_outline()`.
- Cek bentuk & wajah dari depan: `godot --path . res://tests/foto_karakter.tscn` (hasil di user://foto_karakter.png).

## Jok, helm, dan kontrol pengantaran

Jalankan `blender -b --factory-startup -P blender/impor_pack.py -- kurir` untuk membangun ulang pose tanpa mengekspor ulang warga. Permukaan jok diukur pada mesh di titik pengemudi. Klip Ride menggunakan lima sampel sudut kemudi dari −0,12 hingga +0,12 radian pada 24 fps. Godot memilih waktu klip sesuai sudut aktual setang. Data `seat_height` menyimpan selisih tinggi terhadap penanda jok. Untuk memeriksa empat kurir × sembilan motor, jalankan scene `tests/foto_karakter.tscn` dengan `FOTO_MATRIKS=samping` atau `FOTO_MATRIKS=serong`.

Garasi Gaya menampilkan sembilan helm pasangan yang juga dapat dibeli terpisah. Motor awal, pembelian, dan hadiah membuka helm pasangannya. Helm yang sedang dipakai tetap mengikuti pilihan pemain. Gas dan Rem ditahan sambil mengemudi. Ketuk Ambil di warung dan Antar di tujuan.

Palet warna tersedia di dalam setiap produk helm. Pilihan disimpan per produk saat pemain mengetuk Beli, Pakai, atau Simpan warna. Finis emas untuk helm full-face berasal dari hadiah Pass.

Untuk memeriksa sol sepatu, jalankan scene foto dengan variabel lingkungan FOTO_PIJAKAN berisi ID motor (misalnya motor_bebek_retro). Empat kolom menampilkan keempat kurir. Tiga baris menampilkan kedua sisi dan sudut tiga-perempat. TANDA_PIJAKAN=1 menampilkan sol (sian), jok (hijau), dan grip (magenta). FOTO_BELAKANG=1 memilih tampak belakang. Generator menguji kedua sol setelah pose dibakar, dengan toleransi 2 mm.

## Kredit aset

- Karakter, mobil, bus, dan bangunan: paket low-poly Quaternius (CC0, domain publik): Animated Men/Women Characters, Realistic Car Pack, Public Transport Pack, Buildings Pack.
- Motor kurir: dibuat sendiri dengan roda dari Realistic Car Pack.

## Aturan repo

- File besar (.blend, .glb, tekstur, audio) disimpan dengan Git LFS.
- Keystore rilis, password, dan `export_credentials.cfg` **tidak boleh** di-commit.
- Semua nama, logo, dan aset orisinal, tidak meniru merek nyata.
