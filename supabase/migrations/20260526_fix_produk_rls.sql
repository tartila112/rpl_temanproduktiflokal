-- ============================================================
-- Perbaikan RLS tabel produk:
--   1. Tambah policy DELETE yang hilang
--   2. Pastikan seller bisa SELECT produknya sendiri (semua status)
-- ============================================================

-- 1. DELETE: hanya pemilik yang bisa hapus produknya sendiri
DROP POLICY IF EXISTS "produk_delete" ON public.produk;
CREATE POLICY "produk_delete"
ON public.produk FOR DELETE
USING (
  auth.uid() = (
    SELECT user_id FROM public.pemilik_usaha WHERE id = pemilik_id
  )
);

-- 2. Pastikan SELECT policy sudah benar (idempotent)
DROP POLICY IF EXISTS "produk_select" ON public.produk;
CREATE POLICY "produk_select"
ON public.produk FOR SELECT
USING (
  status = 'aktif'
  OR auth.uid() = (
    SELECT user_id FROM public.pemilik_usaha WHERE id = pemilik_id
  )
  OR public.is_pemerintah()
);
