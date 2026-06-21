-- ═══════════════════════════════════════════════════════════════
-- Regional scoping untuk akun Pemerintah
-- Setiap akun Pemerintah hanya dapat mengakses data wilayahnya.
-- ═══════════════════════════════════════════════════════════════

-- 1. Tambah kolom wilayah ke tabel users (untuk akun Pemerintah)
ALTER TABLE public.users
  ADD COLUMN IF NOT EXISTS provinsi  TEXT,
  ADD COLUMN IF NOT EXISTS kabupaten TEXT;

-- 2. Isi wilayah untuk akun pemerintah yang sudah ada (default Wajo, Sul-Sel)
UPDATE public.users
SET provinsi = 'Sulawesi Selatan', kabupaten = 'Wajo'
WHERE role = 'pemerintah'
  AND provinsi IS NULL;

-- 3. Helper function: ambil provinsi akun pemerintah yang sedang login
CREATE OR REPLACE FUNCTION public.get_pemerintah_provinsi()
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
AS $$
  SELECT provinsi
  FROM public.users
  WHERE id = auth.uid() AND role = 'pemerintah'
  LIMIT 1;
$$;

-- 4. Helper function: ambil kabupaten akun pemerintah yang sedang login
CREATE OR REPLACE FUNCTION public.get_pemerintah_kabupaten()
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
AS $$
  SELECT kabupaten
  FROM public.users
  WHERE id = auth.uid() AND role = 'pemerintah'
  LIMIT 1;
$$;

-- ═══════════════════════════════════════════════════════════════
-- 5. RLS: pemilik_usaha — Pemerintah hanya bisa akses wilayahnya
-- ═══════════════════════════════════════════════════════════════

-- Hapus policy lama pemerintah (jika ada) dan buat ulang yang regional
DROP POLICY IF EXISTS "pemerintah_read_pemilik_regional" ON public.pemilik_usaha;
CREATE POLICY "pemerintah_read_pemilik_regional" ON public.pemilik_usaha
  FOR SELECT TO authenticated
  USING (
    -- Pengrajin (pemilik) selalu bisa lihat data sendiri
    user_id = auth.uid()
    OR
    -- Pembeli bisa lihat semua (untuk browse produk/toko)
    EXISTS (
      SELECT 1 FROM public.users u
      WHERE u.id = auth.uid() AND u.role = 'pembeli'
    )
    OR
    -- Kurator bisa lihat semua
    EXISTS (
      SELECT 1 FROM public.users u
      WHERE u.id = auth.uid() AND u.role = 'kurator'
    )
    OR
    -- Pemerintah: hanya wilayahnya (jika provinsi NULL = super admin, lihat semua)
    EXISTS (
      SELECT 1 FROM public.users u
      WHERE u.id = auth.uid()
        AND u.role = 'pemerintah'
        AND (
          u.provinsi IS NULL
          OR (
            u.provinsi = pemilik_usaha.provinsi
            AND (u.kabupaten IS NULL OR u.kabupaten = pemilik_usaha.kabupaten)
          )
        )
    )
  );

-- Policy UPDATE pemerintah (hanya wilayahnya)
DROP POLICY IF EXISTS "pemerintah_update_pemilik_regional" ON public.pemilik_usaha;
CREATE POLICY "pemerintah_update_pemilik_regional" ON public.pemilik_usaha
  FOR UPDATE TO authenticated
  USING (
    user_id = auth.uid()
    OR
    EXISTS (
      SELECT 1 FROM public.users u
      WHERE u.id = auth.uid()
        AND u.role = 'pemerintah'
        AND (
          u.provinsi IS NULL
          OR (
            u.provinsi = pemilik_usaha.provinsi
            AND (u.kabupaten IS NULL OR u.kabupaten = pemilik_usaha.kabupaten)
          )
        )
    )
  );

-- ═══════════════════════════════════════════════════════════════
-- 6. RLS: produk — Pemerintah hanya lihat produk dari wilayahnya
-- ═══════════════════════════════════════════════════════════════
DROP POLICY IF EXISTS "pemerintah_read_produk_regional" ON public.produk;
CREATE POLICY "pemerintah_read_produk_regional" ON public.produk
  FOR SELECT TO authenticated
  USING (
    -- Produk aktif: semua bisa lihat
    status = 'aktif'
    OR
    -- Pemilik sendiri
    EXISTS (
      SELECT 1 FROM public.pemilik_usaha pu
      WHERE pu.id = produk.pemilik_id AND pu.user_id = auth.uid()
    )
    OR
    -- Pemerintah: hanya produk dari wilayahnya
    EXISTS (
      SELECT 1 FROM public.users u
      JOIN public.pemilik_usaha pu ON pu.id = produk.pemilik_id
      WHERE u.id = auth.uid()
        AND u.role = 'pemerintah'
        AND (
          u.provinsi IS NULL
          OR (
            u.provinsi = pu.provinsi
            AND (u.kabupaten IS NULL OR u.kabupaten = pu.kabupaten)
          )
        )
    )
  );

-- ═══════════════════════════════════════════════════════════════
-- 7. RLS: pesanan — Pemerintah hanya lihat pesanan dari wilayahnya
-- ═══════════════════════════════════════════════════════════════
DROP POLICY IF EXISTS "pemerintah_read_pesanan_regional" ON public.pesanan;
CREATE POLICY "pemerintah_read_pesanan_regional" ON public.pesanan
  FOR SELECT TO authenticated
  USING (
    -- Pembeli sendiri
    buyer_id = auth.uid()
    OR
    -- Seller (pemilik pesanan)
    EXISTS (
      SELECT 1 FROM public.pemilik_usaha pu
      WHERE pu.id = pesanan.pemilik_id AND pu.user_id = auth.uid()
    )
    OR
    -- Pemerintah: hanya dari wilayahnya
    EXISTS (
      SELECT 1 FROM public.users u
      JOIN public.pemilik_usaha pu ON pu.id = pesanan.pemilik_id
      WHERE u.id = auth.uid()
        AND u.role = 'pemerintah'
        AND (
          u.provinsi IS NULL
          OR (
            u.provinsi = pu.provinsi
            AND (u.kabupaten IS NULL OR u.kabupaten = pu.kabupaten)
          )
        )
    )
  );

-- ═══════════════════════════════════════════════════════════════
-- 8. Grant akses fungsi helper ke authenticated role
-- ═══════════════════════════════════════════════════════════════
GRANT EXECUTE ON FUNCTION public.get_pemerintah_provinsi() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_pemerintah_kabupaten() TO authenticated;
