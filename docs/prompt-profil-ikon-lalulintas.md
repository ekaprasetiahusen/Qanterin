# Prompt: Rating Terkini, Profil Kurir, Ikon Bintang & Lalu Lintas Kota

> Status: **sudah dikerjakan** (7 Des 2026).

Salin semua isi blok di bawah ini ke Claude (bisa sekaligus atau per bagian A–D).

```
Lanjutkan proyek game Qanterin (Godot 4.7.2 GDScript, renderer Mobile, Android landscape
1280x720, aset low-poly dibuat dengan skrip Blender blender/buat_aset.py). Repo:
C:\Users\ADMIN\Documents\Qanterin. Semua nama, model, dan desain harus orisinal (tidak
meniru merek/aplikasi nyata). Kerjakan bagian A sampai D, lalu uji, build APK, commit, push.

A. RATING SELALU TERKINI DI HALAMAN AWAL
- Rating di menu utama, HUD, kartu Rating Kurir, dan profil harus selalu angka terkini:
  rata-rata SEMUA ulasan sejak awal (bukan bintang pesanan terakhir).
- Semua tampilan rating membaca dari satu sumber (GameData.rating()/review_count()) dan
  ikut diperbarui otomatis lewat sinyal GameData.changed, termasuk setelah kembali dari
  game ke menu, setelah memakai item Layanan, dan saat game dibuka ulang.
- Tambahkan uji otomatis: antar beberapa pesanan dengan bintang berbeda, kembali ke menu,
  pastikan angka di menu = rata-rata semua ulasan.

B. PROFIL KURIR
- Layar baru "Profil Kurir", dibuka dari menu utama (tombol/avatar) dan dari menu pause.
- Isi profil:
  1. Nama kurir yang bisa diganti (default "Kurir Qanterin", maks. 16 huruf, disimpan).
  2. Pratinjau 3D kurir + motor dengan skin yang sedang dipakai.
  3. Gelar kurir, level + bilah progres ke level berikutnya, rating dengan ikon bintang
     dan jumlah ulasan.
  4. Statistik sepanjang masa: total antar, sukses, telat, persentase tepat waktu,
     total uang didapat, jarak tempuh (km), waktu main, antar tercepat (detik),
     rekor beruntun bintang 5, tabrakan, warung favorit, pelanggan paling sering.
  5. Koleksi: jumlah item Garasi Gaya dimiliki (x/y), tingkat Qanterin Pass,
     streak quest harian.
  6. Lencana pencapaian (contoh: Antar Pertama, 100 Antar, Bintang 5 x10,
     Tanpa Nabrak 10x, Jutawan Rp 1.000.000, Kolektor 10 Item). Yang belum didapat
     tampil abu-abu dengan syaratnya.
- Statistik baru disimpan di save.json; save lama tetap bisa dibuka (nilai awal 0).

C. IKON BINTANG DI DALAM GAME
- Jangan hanya teks "Rating": tampilkan ikon bintang (digambar sendiri, tidak bergantung
  font) di HUD, menu utama, kartu Rating Kurir, profil, dan daftar ulasan.
- Setelah antar: notifikasi menampilkan deretan 5 ikon bintang (terisi sesuai bintang
  pesanan) dengan animasi muncul satu per satu + suara, lalu rating terkini.
- Daftar pesanan di HUD: ikon bintang perkiraan yang turun seiring waktu habis/makanan
  terguncang, supaya pemain tahu kualitas pengantaran saat itu.

D. ORANG & KENDARAAN BERJALAN DI KOTA
- Model low-poly orisinal di blender/buat_aset.py: 3–4 warga (variasi baju/warna),
  motor warga, mobil kecil, angkot/minibus kota, gerobak dagang. Ekspor .glb.
- Kendaraan NPC berjalan di lajur kiri jalan (Indonesia), mengikuti grid jalan kota,
  belok acak di perempatan, melambat/berhenti kalau ada kendaraan atau pemain di depan.
- Pejalan kaki berjalan di trotoar, kadang berhenti di warung/rumah, sesekali
  menyeberang di perempatan (kendaraan berhenti untuknya).
- Menabrak NPC dihitung tabrakan (makanan terguncang), NPC tidak rusak/hilang
  (game ramah semua umur, tidak ada kekerasan).
- Kepadatan naik sesuai level pemain. Pengaturan baru "Lalu lintas: Sepi / Normal /
  Ramai" untuk HP kentang.
- Optimasi mobile: batas jumlah NPC (mis. 10 kendaraan, 14 orang), hanya yang dekat
  kamera yang dianimasikan penuh, NPC jauh disembunyikan dan dipindah ke area lain,
  target tetap 60 fps (minimal 30 fps di HP menengah).
- Minimap menampilkan kendaraan NPC sebagai titik kecil abu-abu.

PENYELESAIAN
- Perbarui tests/autotest.gd: rating terkini (A), profil & statistik tersimpan (B),
  ikon bintang ada di HUD/menu (C), NPC muncul, bergerak, dan tabrakan terdeteksi (D).
  Simpan screenshot tiap layar baru.
- Jalankan ulang skrip Blender, import aset, uji otomatis harus 0 gagal.
- Build APK debug, perbarui README/docs, commit (pesan bahasa Indonesia) dan push ke main.
- Laporkan hasilnya dalam bahasa Indonesia dengan screenshot.
```
