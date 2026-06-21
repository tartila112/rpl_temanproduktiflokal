-- =========================================
-- GRANT TABLE PERMISSIONS
-- RLS policies sudah ada, tapi role authenticated & anon
-- perlu GRANT agar bisa mengakses tabel sama sekali.
-- =========================================

-- USERS: semua authenticated user bisa SELECT, INSERT sendiri, UPDATE sendiri
GRANT SELECT, INSERT, UPDATE ON public.users TO authenticated;
GRANT SELECT ON public.users TO anon;

-- PEMILIK USAHA: pengrajin bisa insert/update, semua bisa lihat
GRANT SELECT, INSERT, UPDATE ON public.users TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.pemilik_usaha TO authenticated;
GRANT SELECT ON public.pemilik_usaha TO anon;

-- PEMERINTAH
GRANT SELECT, INSERT, UPDATE ON public.pemerintah TO authenticated;

-- E-LEARNING
GRANT SELECT ON public.e_learning TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.e_learning TO authenticated;

-- VERIFIKASI
GRANT SELECT, INSERT, UPDATE ON public.verifikasi TO authenticated;

-- PRODUK
GRANT SELECT ON public.produk TO anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.produk TO authenticated;

-- WISHLIST
GRANT SELECT, INSERT, DELETE ON public.wishlist TO authenticated;

-- KERANJANG
GRANT ALL ON public.keranjang TO authenticated;

-- DETAIL KERANJANG
GRANT ALL ON public.detail_keranjang TO authenticated;

-- PESANAN
GRANT SELECT, INSERT, UPDATE ON public.pesanan TO authenticated;

-- PEMBAYARAN
GRANT SELECT, INSERT ON public.pembayaran TO authenticated;

-- PENGIRIMAN
GRANT SELECT, INSERT, UPDATE ON public.pengiriman TO authenticated;

-- ULASAN
GRANT SELECT ON public.ulasan TO anon;
GRANT SELECT, INSERT, UPDATE ON public.ulasan TO authenticated;

-- LAPORAN PAJAK
GRANT SELECT, INSERT ON public.laporan_pajak TO authenticated;

-- GOV ACTIVITY LOG (jika ada)
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'gov_activity_log' AND table_schema = 'public') THEN
    EXECUTE 'GRANT SELECT, INSERT ON public.gov_activity_log TO authenticated';
  END IF;
END $$;

-- GOV OTP (jika ada)
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'gov_otp' AND table_schema = 'public') THEN
    EXECUTE 'GRANT SELECT, UPDATE ON public.gov_otp TO authenticated';
  END IF;
END $$;
