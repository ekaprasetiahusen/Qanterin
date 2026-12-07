# Konsep: Rating Bintang Kurir (gaya Play Store)

> Status: **disetujui & sudah dibuat** (7 Des 2026). Kode: `scripts/reviews.gd`, `scripts/rating_card.gd`, `scripts/star_row.gd`, data di `scripts/game_data.gd`.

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

## Keputusan (disetujui)

1. Rating dihitung dari **semua pesanan sejak awal**.
2. Pesanan telat tetap dihitung **1 bintang**.
3. **Ulasan terbaru** dan **gelar kurir** dipakai.

---

## 5. Reset rating dengan item dari Garasi Gaya

Item baru di toko, tab baru **"Layanan"** (item sekali pakai, beda dengan skin yang dimiliki selamanya):

| Item | Fungsi | Harga (uang game) |
|---|---|---|
| **Kupon Maaf Pelanggan** | Hapus **1 ulasan terburuk** (bintang paling rendah) dari rating | Rp 15.000 |
| **Paket Mulai Bersih** | **Reset semua rating**: sebaran bintang & ulasan dikosongkan, jadi "Belum ada rating" | Rp 100.000, naik Rp 50.000 tiap kali dipakai (maks. Rp 300.000) |

Aturan:
- Dibeli lalu **langsung dipakai** (tidak disimpan di tas), dengan dialog konfirmasi:
  *"Reset rating 3,2 (85 ulasan)? Tidak bisa dibatalkan."*
- Tombol beli **mati** kalau belum ada ulasan (atau tidak ada ulasan di bawah 5 bintang untuk Kupon Maaf).
- Yang **tidak** ikut direset: uang, level, upgrade, skin, quest, Pass, dan **total pesanan sepanjang masa** (tetap tampil di kartu sebagai "Total antar: 312").
- Setelah reset, **gelar kurir** hilang dulu sampai terkumpul lagi 20 ulasan, supaya gelar tetap terasa hasil kerja.
- Hanya pakai **uang game**, tidak ada versi uang asli (sesuai keputusan sebelumnya: uang asli cuma untuk Pass).
- Membeli item ini ikut dihitung di quest "Upgrade atau beli 1 item".

Tampilan di kartu Rating Kurir: tombol kecil **"Perbaiki Rating"** yang langsung membuka tab Layanan di Garasi Gaya.

## Keputusan item reset (disetujui)

- Pakai kedua item: Kupon Maaf Rp 15.000 dan Paket Mulai Bersih Rp 100.000 (+Rp 50.000 tiap pakai, maks. Rp 300.000).

## Catatan implementasi

- Notifikasi memakai kata "naik/turun" (bukan simbol ▲▼) dan bintang digambar sendiri, supaya tampil sama di semua HP.