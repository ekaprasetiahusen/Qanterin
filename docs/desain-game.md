# Qanterin: Dokumen Desain (1 halaman)

> **Pesanan panas, antar secepat kilat!**

## Ringkasan
Game arcade 3D low-poly untuk Android (landscape). Pemain adalah kurir motor di kota kecil yang mengantar makanan dari warung ke rumah pelanggan sebelum waktu habis.

## Core loop (30 detik sampai 2 menit per pesanan)
1. Pesanan muncul di HUD (warung asal, alamat tujuan, batas waktu, bayaran).
2. Pemain berkendara ke warung, berhenti di zona ambil, makanan masuk tas.
3. Panah arah dan minimap menunjukkan rumah tujuan.
4. Pemain antar sebelum waktu habis. Benturan keras menurunkan kondisi makanan.
5. Layar hasil: bayaran + tip + rating bintang 1 sampai 5.
6. Uang dipakai untuk upgrade, lalu ambil pesanan berikutnya.

## Penilaian
- **Bintang**: sisa waktu (60%) + kondisi makanan (40%).
- **Tip**: hanya untuk 4 sampai 5 bintang.
- Telat: pesanan gagal, tanpa bayaran, rating turun.

## Progres
- Level naik setiap X pesanan sukses. Level tinggi berarti pesanan lebih banyak (maks. sesuai kapasitas tas) dan waktu lebih ketat.
- Upgrade motor: **Kecepatan**, **Rem**, **Kapasitas tas** (1 lalu 2 lalu 3 pesanan sekaligus).

## Kontrol (sentuh)
- Kiri: joystick virtual untuk setir.
- Kanan: tombol **Gas** dan **Rem/Mundur**.
- Tombol **Ambil/Antar** muncul hanya saat berada di zona.
- UI mengikuti safe area (poni/notch).

## Gaya visual & audio
- Low-poly, warna cerah, palet sendiri (oranye-jingga + kuning kilat + krem). Logo: huruf Q berbentuk piring/roda dengan uap hangat dan ekor petir.
- Musik santai bebas royalti, efek suara motor, klakson, ding saat sukses.

## Teknis
- Godot 4.7.2, GDScript, renderer **Mobile**, target 60 FPS di HP kelas menengah.
- Android 8+ (API 26), ekspor **AAB**, target ukuran < 150 MB.
- Simpan progres lokal di `user://save.json`, tanpa login, tanpa internet.

## Ruang lingkup versi 1.0
- 1 kota kecil (sekitar 6 warung, 20 rumah), 10 level, 3 jenis upgrade.
- Di luar lingkup: multiplayer, iklan, pembelian dalam aplikasi (bisa ditambah nanti).

## Struktur folder proyek
```
game/
  project.godot
  scenes/      (main, level, ui)
  scripts/     (player, order, game manager)
  assets/
    models/    (.glb dari Blender)
    textures/
    audio/
    fonts/
blender/       (.blend sumber)
docs/          (desain, aset Play Store)
```
