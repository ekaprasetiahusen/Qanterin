# Panduan Aset Blender Qanterin

![Pratinjau aset](preview-aset.png)

Semua aset low-poly Qanterin dibuat oleh satu script Python: `blender/buat_aset.py`.
Script ini membuat 6 aset, menyimpan file sumber `.blend`, lalu mengekspor `.glb` yang langsung dipakai Godot.

| Aset | File | Segitiga | Dipakai di game |
|---|---|---|---|
| Motor | `motor.glb` | ~340 | Kendaraan pemain |
| Kurir | `kurir.glb` | ~190 | Pengendara (pose duduk, dipasang di atas motor) |
| Warung | `warung.glb` | ~250 | Tempat jemput pesanan |
| Rumah | `rumah.glb` | ~150 | Tujuan antar |
| Jalan | `jalan.glb` | ~50 | Ubin jalan 8 x 8 m, diulang dengan MultiMesh |
| Pohon | `pohon.glb` | ~60 | Hiasan sudut blok, diulang dengan MultiMesh |

Total di bawah 1.000 segitiga per aset, jadi sangat ringan untuk HP.

## 1. Membuat ulang semua aset (1 perintah)

Buka PowerShell di folder repo `Qanterin`, lalu jalankan:

```powershell
blender -b --factory-startup -P blender/buat_aset.py
```

Hasilnya:
- `blender/qanterin_aset.blend` (file sumber, bisa dibuka di Blender)
- `game/assets/models/*.glb` (otomatis diimpor ulang saat Godot dibuka)

## 2. Mengubah aset

**Cara cepat (lewat script):** buka `blender/buat_aset.py`.
- Ganti warna di bagian `PALET` (kode hex, misalnya `"oranye": "ff7a1a"`).
- Ubah ukuran/posisi bagian di fungsi `buat_motor()`, `buat_warung()`, dan seterusnya. Format `box(koleksi, nama, (lebar_x, panjang_y, tinggi_z), (x, y, z), warna)`.
- Jalankan lagi perintah di langkah 1.

**Cara manual (di Blender):** buka `blender/qanterin_aset.blend`, edit modelnya, lalu ekspor
lewat **File → Export → glTF 2.0 (.glb)** dengan pengaturan:
- Format: **glTF Binary (.glb)**
- Include: centang **Selected Objects** (pilih satu aset saja)
- Transform: **+Y Up** dicentang
- Geometry: **Apply Modifiers** dicentang
- Simpan ke `game/assets/models/` dengan nama yang sama (misalnya `rumah.glb`)

> Catatan: kalau aset diedit manual, menjalankan script lagi akan menimpa hasil editan.
> Pilih salah satu cara saja untuk tiap aset.

## 3. Aturan supaya aset pas di game

- **Satuan meter**, Z ke atas, origin (titik pusat) di tanah di tengah aset.
- **Bagian depan menghadap +Y** di Blender. Setelah ekspor, ini menjadi arah maju (-Z) di Godot.
- Warna pakai material polos (tanpa tekstur) supaya ukuran game kecil.
- Gabungkan bagian-bagian jadi 1 objek per aset (script sudah melakukannya) supaya ringan di HP.

## 4. Impor & pakai di Godot

Godot otomatis mengimpor file `.glb` yang ada di folder `game/assets/models/`.
Cara pakai di kode:

```gdscript
# Pasang model sebagai node (contoh: motor dan kurir di scripts/motor.gd)
var model: Node3D = load("res://assets/models/rumah.glb").instantiate()
add_child(model)
```

Untuk benda yang muncul banyak (jalan, pohon), game mengambil mesh-nya lalu
menggandakannya dengan `MultiMeshInstance3D` (lihat `_build_roads()` dan `_build_trees()` di `scripts/main.gd`).

Kalau ingin melihat model di editor: buka Godot, klik dua kali file `.glb` di panel FileSystem.
