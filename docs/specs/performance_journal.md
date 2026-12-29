# Jurnal performa Havfc

## Data dan status
- Match dan Venue tetap berasal dari stream repository sesuai akun. AsyncValue mewakili pemuatan, kegagalan, daftar kosong dan data siap. Riwayat menggunakan filter lokal, urutan tanggal atau metrik, serta perbandingan dua laga berbeda.
- MatchFormData.scoreRecorded menyimpan konfirmasi skor nol melalui properti opsional scoreRecorded di metricsJson yang ikut sinkronisasi. Skor positif selalu tercatat. Nol lama tanpa konfirmasi berstatus belum dicatat, dapat dikonfirmasi melalui edit. Hitung tingkat kemenangan dari hasil tercatat saja.
- Statistik periode mengikuti kalender lokal. Tren maksimal delapan laga terbaru. Abaikan HR kosong. Rekor, kalender dan capaian dihitung dari data akun aktif. Preferensi tema per perangkat dan favorit per akun disimpan melalui provider.
- Heatmap menggunakan TrackCache dan proyeksi venue. Pilihan semua, babak satu atau dua mengikuti SplitConfig. Distribusi waktu mengecualikan jeda dan titik di luar lapangan, membalik arah pada babak dua. Cache atau venue tidak valid menampilkan opsi pemulihan. Replay memiliki status diam, berjalan, jeda dan selesai.
- Impor memakai tahap sumber, metadata, babak dan pratinjau. Pertahankan input ketika kembali. Cegah simpan ganda. Jika gagal, tawarkan coba lagi.
- Ekspor PNG memakai ukuran Story atau Feed dan pilihan Signature, Night, foto atau transparan. Gunakan pratinjau sesuai hasil ekspor. Pembatalan pemilih media mempertahankan pilihan. Penolakan akses diberi pesan dan akses pengaturan. Berbagi hanya melalui tindakan eksplisit pengguna. Tidak ada izin sensitif baru.
