-- Tambah kolom jumlah_karyawan ke pemilik_usaha
ALTER TABLE public.pemilik_usaha
  ADD COLUMN IF NOT EXISTS jumlah_karyawan INTEGER DEFAULT 0;
