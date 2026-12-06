# Antar Kilat

Game mobile 3D low-poly untuk Android. Pemain adalah kurir motor yang mengambil pesanan makanan di warung dan mengantarnya ke rumah pelanggan sebelum waktu habis.

## Versi tools

| Tool | Versi |
|---|---|
| Godot | 4.7.2 stable (standar, GDScript) |
| Blender | 5.3 |
| Git LFS | 3.6+ |

## Struktur repo

```
game/      Proyek Godot (buka game/project.godot)
blender/   File .blend sumber aset
docs/      Dokumen desain dan aset toko Play Store
```

## Cara membuka proyek

1. Clone repo ini, lalu jalankan `git lfs install` sekali di PC.
2. Buka Godot 4.7.2, klik **Import**, pilih `game/project.godot`.
3. Tekan **F5** untuk menjalankan game.

## Aturan repo

- File besar (.blend, .glb, tekstur, audio) disimpan dengan Git LFS.
- Keystore rilis, password, dan `export_credentials.cfg` **tidak boleh** di-commit.
- Semua nama, logo, dan aset orisinal, tidak meniru merek nyata.
