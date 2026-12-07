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

- Model 3D: `blender -b --factory-startup -P blender/buat_aset.py`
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

- Karakter bergaya chibi: kepala kotak-membulat dengan wajah rata & mulus (mata, alis, mulut tanpa garis tepi), rambut pendek (kurir, muat di bawah helm) atau jabrik (warga), lengan & kaki kapsul. Helm & topi terbuka di depan supaya wajah terlihat.
- Tingkat tumpul sudut tiap aset diatur di tabel `gaya` dalam `blender/buat_aset.py` (karakter paling bulat, perabot kota tetap tajam supaya ringan).
- Garis tepi kartun: `assets/shaders/garis_tepi.gdshader`, dipasang lewat `RiderVisual.add_outline()`.
- Cek bentuk & wajah dari depan: `godot --path . res://tests/foto_karakter.tscn` (hasil di user://foto_karakter.png).

## Aturan repo

- File besar (.blend, .glb, tekstur, audio) disimpan dengan Git LFS.
- Keystore rilis, password, dan `export_credentials.cfg` **tidak boleh** di-commit.
- Semua nama, logo, dan aset orisinal, tidak meniru merek nyata.
