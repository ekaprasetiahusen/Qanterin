# Konsep: Rating Bintang Kurir (gaya Play Store)

> Status: **konsep, menunggu persetujuan**. Belum ada kode yang diubah.

## Kondisi sekarang

- Setiap pesanan memberi 1–5 bintang (60% kecepatan + 40% kondisi makanan). Pesanan telat dihitung 1 bintang.
- Rating = total bintang ÷ jumlah pesanan, tampil sebagai angka saja ("Rating 4.3 / 5") di HUD dan menu.
- Yang belum ada: **sebaran bintang** (berapa kali dapat 5, 4, 3, 2, 1), jumlah ulasan, tampilan bintang, dan info naik/turun.

## Cara hitung (sama seperti Play Store)

- Setiap pesanan = **1 ulasan** dari pelanggan (1–5 bintang). Pesanan telat = ulasan 1 bintang.
- Disimpan **jumlah ulasan per bintang**: `ulasan = {5: 120, 4: 40, 3: 12, 2: 5, 1: 8}`.
- **Rating = rata-rata semua ulasan**, dibulatkan 1 angka di belakang koma, ditulis gaya Indonesia: **4,3**.

  Contoh: (5×120 + 4×40 + 3×12 + 2×5 + 1×8) ÷ 185 = 814 ÷ 185 = **4,4**
- Belum ada pesanan: tampil **"Belum ada rating"** (bukan 0).
- Rating dihitung dari **semua pesanan sejak awal** (tidak ada bobot waktu), supaya gampang dipahami pemain.

## Tampilan

### 1. Kartu "Rating Kurir" (baru, dibuka dari menu utama, klik statistik rating)

Mirip bagian "Rating dan ulasan" di Play Store:

```
  4,4          5 ████████████████████  120
 ★★★★☆        4 ███████                40
185 ulasan     3 ██                     12
               2 █                       5
               1 █                       8

  Ulasan terbaru:
  ★★★★★  Rumah Bu Ani  "Masih panas, mantap!"
  ★★☆☆☆  Kos Melati    "Lama banget, Kak..."
  ★★★★☆  Rumah Pak Budi "Cepat, makasih!"
```

- Bintang besar terisi sebagian sesuai angka (4,4 = 4 penuh + 1 terisi 40%).
- Batang tiap bintang panjangnya sesuai persentase.
- **Ulasan terbaru**: 5 ulasan terakhir dengan nama pelanggan dan komentar pendek otomatis sesuai bintang (kumpulan kalimat lucu, misal 5★ "Masih panas, mantap!", 1★ "Pesanannya nggak datang...").

### 2. Di HUD saat main

- Baris statistik: **★ 4,4** (bukan "Rating 4.3 / 5").
- Setelah antar: notifikasi menampilkan perubahan, misal **"★★★★★ dari Rumah Bu Ani · Rating 4,4 ▲0,1"** (hijau kalau naik, merah ▼ kalau turun).

### 3. Di menu utama

- Statistik: **"Dompet Rp 71.000 • Level 3 • ★ 4,4 (185)"**. Disentuh = buka kartu Rating Kurir.

## Gelar kurir (bonus kecil, kosmetik)

Muncul di kartu rating & menu, supaya rating terasa berarti tanpa mengubah keseimbangan game:

| Rating (min. 20 ulasan) | Gelar |
|---|---|
| 4,8 ke atas | Kurir Bintang Lima |
| 4,5 – 4,7 | Kurir Andalan |
| 4,0 – 4,4 | Kurir Terpercaya |
| 3,0 – 3,9 | Kurir Pemula |
| di bawah 3,0 | Kurir Perlu Belajar |

## Simpanan lama

Save yang sudah ada hanya punya total bintang & jumlah pesanan (tanpa sebaran). Saat pertama kali diperbarui, rating lama tetap dipertahankan:
sebaran dibuat perkiraan dari rata-rata lama (misal rata-rata 3,7 dari 3 pesanan dibagi ke bintang 4 dan 3), jadi angka rating tidak berubah.

## Pertanyaan untuk disetujui

1. Rating dari **semua pesanan sejak awal** (saran), atau hanya **100 pesanan terakhir** supaya bisa cepat naik lagi setelah banyak telat?
2. Pesanan telat tetap dihitung **1 bintang** (saran: ya, seperti pelanggan kecewa)?
3. Pakai **ulasan terbaru dengan komentar lucu** dan **gelar kurir**? (Saran: ya, keduanya hanya tampilan.)
