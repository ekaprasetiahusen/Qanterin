# Prompt untuk AI lain: melanjutkan game Qanterin

Salin semua teks di bawah garis ini ke AI yang akan melanjutkan.

---

Kamu akan melanjutkan pengembangan **Qanterin**, game mobile 3D low-poly tentang kurir pengantar makanan (Android, landscape). Nama, logo, dan aset harus orisinal: jangan pakai merek Gojek, GoFood, Grab, atau merek nyata lain. Pemilik proyek menulis dalam Bahasa Indonesia, jadi balas dalam Bahasa Indonesia.

## Repo & folder
- GitHub: https://github.com/ekaprasetiahusen/Qanterin (branch `main`, Git LFS aktif untuk .glb/.png/.wav)
- Clone lokal: `C:\Users\ADMIN\Documents\Qanterin`
  - `game/`: proyek Godot (buka `game/project.godot`)
  - `blender/`: skrip pembuat & pengimpor aset
    - `buat_aset.py`: model buatan sendiri (aksesoris motor, jalan, pohon, pagar, papan menu, dll.)
    - `impor_pack.py`: impor paket aset dari folder blender (lihat di bawah)
    - `buat_helm.py`: helm & topi kurir (ruang "kepala satuan")
  - `tools/buat_audio.py`: suara & musik disintesis lewat Python Blender
  - `docs/`: logo asli & dokumen
  - `README.md`: panduan lengkap (versi tools, struktur, cara membuat ulang aset, aturan repo)
- Paket aset sumber (di luar repo): `C:\Users\ADMIN\Documents\blender`
  - `Animated Men Characters - Feb 2019`, `Animated Women Characters - Feb 2019`: karakter berkerangka (Quaternius, CC0), dipakai untuk kurir & warga
  - `Realistic Car Pack - Nov 2018`: mobil lalu lintas
  - `Public Transport Pack - Feb 2017`: bus, bus sekolah, ambulans, lampu lalin, rambu, kerucut
  - `Buildings pack - Aug 2017`: rumah, toko (warung), rumah sakit, bank (apartemen/flat BELUM dipakai)
  - `Motorcycle - Des 2026`: 9 motor kurir buatan sendiri (`buat_motor.py`, hasil di `GLB/`, `Blends/Motorcycles.blend`, `Preview.png`)
  - `Helmet - Des 2026`: folder konsep helm per motor (lihat "Pekerjaan terbuka")

## Tools (Windows)
- Godot 4.7.2 standard: `C:\Users\ADMIN\Documents\Aplikasi\Godot_v4.7.2-stable_win64_console.exe` (export template 4.7.2 sudah terpasang)
- Blender 5.3: `C:\Program Files\Blender Foundation\Blender 5.3\blender.exe`
- JDK 17 Temurin & Android SDK (`C:\Users\ADMIN\Android\Sdk`), sudah diatur di editor Godot
- HP uji: Redmi Android 15 arm64. Pemilik menjalankan `adb install` sendiri, jadi cukup beri perintahnya.

## Perintah penting (jalankan dari folder `game/`)
- Impor ulang aset: `godot --headless --path . --import`
- Uji otomatis (wajib 0 gagal; mereset save di PC): `godot --headless --path . res://tests/autotest.tscn`
  Jalankan lewat Start-Process dengan batas waktu, karena error parse membuat tes menggantung.
- Foto cek kurir & motor: `godot --path . res://tests/foto_karakter.tscn` (hasil `user://foto_karakter.png`; env `FOTO_DEKAT`, `FOTO_DEPAN=<n>`, `FOTO_SEMUA`)
- Cek struktur node .glb: `CEK=res://assets/models/pack/bus.glb godot --headless --path . -s tests/cek_aset.gd`
- APK debug: `godot --headless --path . --export-debug Android build/qanterin-debug.apk`
- Install (dijalankan pemilik): `adb install -r C:\Users\ADMIN\Documents\Qanterin\game\build\qanterin-debug.apk`
- Aset paket: `blender -b --factory-startup -P blender/impor_pack.py -- [motor kendaraan bangunan properti karakter]`
- Motor: `blender -b --factory-startup -P "C:\Users\ADMIN\Documents\blender\Motorcycle - Des 2026\buat_motor.py"`, lalu `impor_pack.py -- motor`
- Helm: `blender -b --factory-startup -P blender/buat_helm.py`

## Struktur game (game/scripts)
- `main.gd`: kota 4x4 blok (`CITY_LAYOUT`: W warung, R rumah, F pengisi), pesanan, kamera, lampu lalin & properti (MultiMesh)
- `motor.gd`, `motor_fx.gd`, `touch_controls.gd`, `hud.gd`, `minimap.gd`, `speed_lines.gd`
- `rider_visual.gd`: merakit motor + kurir + helm + aksesoris dari item Catalog; roda berputar, setang berbelok, suspensi
- `catalog.gd`: data item Garasi Gaya (slot kurir, motor, warna, kepala, jaket, spion, tas, kaca, knalpot, lampu) & `PAINT` (nama material yang bisa dicat)
- `game_data.gd` (autoload): save `user://save.json`, uang, level, upgrade, rating, misi
- `traffic.gd`, `npc_vehicle.gd`, `npc_walker.gd`: lalu lintas lajur kiri & warga beranimasi
- `quests.gd`, `quest_pass_screen.gd`, `pass_store.gd` (Qanterin Pass, pembelian masih stub untuk Google Play Billing)
- `menu.gd`, `garasi_gaya.gd`, `profile_screen.gd`, `settings_panel.gd`, `showcase.gd`, `ui_theme.gd`, `ui_kit.gd`, `sound.gd`
- `tests/autotest.gd`: uji alur lengkap (tambahkan cek baru setiap menambah fitur)

## Konvensi aset
- Hasil impor: `game/assets/models/motor/<jenis>_<n>.glb`, `game/assets/models/pack/*.glb`, `game/assets/textures/pack/`
- Arah: depan model = +Y di Blender = -Z di Godot. Blender (x, y, z) menjadi Godot (x, z, -y).
- Motor: node `<Nama>_Body`, `_WheelFront`, `_WheelBack` (titik asal di as roda), `_Handlebar` (anak `_Mirrors`, empty `_Grip`), empty `_Seat`. Material `Body` (cat bodi) & `Box` (box makanan).
- Kurir: `kurir_<karakter>.glb` berisi aksi `Ride_<Motor>` (mis. `Ride_Matic_1`), titik asal di pantat, diletakkan di Seat + (0, 0, -0.1). Baju `Q_jaket`, aksen `Q_jaket_aksen`, sarung tangan `Q_sarung`, celana `Q_celana`.
- Warga: `warga_<karakter>.glb` dengan aksi `Walk` & `Idle`, baju `Q_baju`.
- Helm: matriks `helm` per karakter & motor di `pack/karakter.json`; material `Q_cat_helm` (dicat), `Q_helm_list`, `Q_visor`.
- Mobil: material `Q_cat_mobil` (dicat acak); roda bernama `*Wheel*` berputar.
- Material paket lama memakai Diffuse BSDF: `impor_pack.py` membangun ulang jadi Principled (kalau tidak, tampil putih di Godot).

## Sudah selesai
Tahap 1–5 (greybox, aset, sistem inti, UI & audio), Garasi Gaya, misi harian, Qanterin Pass, rating, profil, lalu lintas. Integrasi paket aset: 9 motor (Matic/Bebek/Sport × 3), 4 pilihan kurir dengan baju kurir, warga beranimasi, mobil/taksi/bus/ambulans, kota dengan rumah acak, warung (toko), rumah sakit, bank, lampu lalin. Pesanan aktif maksimal = kapasitas tas. Commit terakhir saat prompt ini dibuat: e30028f.

## Pekerjaan terbuka
1. Helm per motor (9 desain di folder `Helmet - Des 2026`, satu untuk tiap motor). Konsepnya sudah diusulkan; cek status folder itu & `blender/buat_helm.py` sebelum mulai.
2. Bersihkan aset lama yang tidak terpakai (karakter chibi `warga_badan/kaki/lengan`, `kurir*`, motor & roda lama, `warung.glb`, `rumah.glb`, `mobil.glb`, `angkot.glb`, helm lama di `assets/models`) supaya APK lebih kecil (sekarang ±35 MB).
3. Apartemen ditunda: dibuat nanti bersamaan dengan kota baru.
4. Tahap 6: optimasi mobile (FPS, draw call, LOD, kamera menembus gedung).
5. Tahap 7: rilis Play Store (AAB, keystore rilis, Google Play Billing untuk Pass `qanterin_pass_s1`, listing toko).

## Aturan kerja
- Commit & push ke `main` setelah tiap tahap selesai; jangan buat PR kecuali diminta.
- Jangan pernah commit keystore rilis, password, atau `export_credentials.cfg`.
- Menyetujui lisensi/terms baru harus izin pemilik dulu.
- Tidak perlu kirim screenshot game saat uji; gambar desain (mis. pratinjau model) boleh.
- Uji dengan autotest sampai 0 gagal sebelum build APK.
- Jika `project.godot` berubah sendiri karena editor (urutan baris), jangan ikut di-commit kecuali memang diubah sengaja.
