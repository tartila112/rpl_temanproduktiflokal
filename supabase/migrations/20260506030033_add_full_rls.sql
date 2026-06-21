-- =========================================
-- ENABLE RLS
-- =========================================
ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pemilik_usaha ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pemerintah ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.e_learning ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.verifikasi ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.produk ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.wishlist ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.keranjang ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.detail_keranjang ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pesanan ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pembayaran ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.pengiriman ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ulasan ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.laporan_pajak ENABLE ROW LEVEL SECURITY;

-- =========================================
-- HELPER FUNCTIONS
-- =========================================
CREATE OR REPLACE FUNCTION public.get_user_role()
RETURNS TEXT AS $$
  SELECT role FROM public.users WHERE id = auth.uid()
$$ LANGUAGE SQL SECURITY DEFINER STABLE;

CREATE OR REPLACE FUNCTION public.is_pengrajin()
RETURNS BOOLEAN AS $$
  SELECT EXISTS(
    SELECT 1 FROM public.users 
    WHERE id = auth.uid() AND role = 'pengrajin'
  )
$$ LANGUAGE SQL SECURITY DEFINER STABLE;

CREATE OR REPLACE FUNCTION public.is_pemerintah()
RETURNS BOOLEAN AS $$
  SELECT EXISTS(
    SELECT 1 FROM public.users 
    WHERE id = auth.uid() AND role IN ('pemerintah', 'kurator')
  )
$$ LANGUAGE SQL SECURITY DEFINER STABLE;

-- =========================================
-- USERS
-- =========================================
CREATE POLICY "users_select"
ON public.users FOR SELECT
USING (true);

CREATE POLICY "users_update_own"
ON public.users FOR UPDATE
USING (auth.uid() = id);

CREATE POLICY "users_insert_own"
ON public.users FOR INSERT
WITH CHECK (auth.uid() = id);

-- =========================================
-- PEMILIK USAHA
-- =========================================
CREATE POLICY "pemilik_select"
ON public.pemilik_usaha FOR SELECT
USING (true);

CREATE POLICY "pemilik_insert"
ON public.pemilik_usaha FOR INSERT
WITH CHECK (auth.uid() = user_id);

CREATE POLICY "pemilik_update"
ON public.pemilik_usaha FOR UPDATE
USING (auth.uid() = user_id);

-- =========================================
-- PRODUK
-- =========================================
CREATE POLICY "produk_select"
ON public.produk FOR SELECT
USING (
  status = 'aktif'
  OR auth.uid() = (
    SELECT user_id FROM public.pemilik_usaha WHERE id = pemilik_id
  )
  OR public.is_pemerintah()
);

CREATE POLICY "produk_insert"
ON public.produk FOR INSERT
WITH CHECK (
  auth.uid() = (
    SELECT user_id FROM public.pemilik_usaha WHERE id = pemilik_id
  )
  AND public.is_pengrajin()
);

CREATE POLICY "produk_update"
ON public.produk FOR UPDATE
USING (
  auth.uid() = (
    SELECT user_id FROM public.pemilik_usaha WHERE id = pemilik_id
  )
  OR public.is_pemerintah()
);

-- =========================================
-- PESANAN
-- =========================================
CREATE POLICY "pesanan_select"
ON public.pesanan FOR SELECT
USING (
  auth.uid() = buyer_id
  OR auth.uid() = (
    SELECT user_id FROM public.pemilik_usaha WHERE id = pemilik_id
  )
  OR public.is_pemerintah()
);

CREATE POLICY "pesanan_insert"
ON public.pesanan FOR INSERT
WITH CHECK (auth.uid() = buyer_id);

CREATE POLICY "pesanan_update"
ON public.pesanan FOR UPDATE
USING (
  auth.uid() = buyer_id
  OR auth.uid() = (
    SELECT user_id FROM public.pemilik_usaha WHERE id = pemilik_id
  )
);

-- =========================================
-- PEMBAYARAN (INI PENTING BANGET)
-- =========================================
CREATE POLICY "pembayaran_select"
ON public.pembayaran FOR SELECT
USING (
  auth.uid() = (
    SELECT buyer_id FROM public.pesanan WHERE id = pesanan_id
  )
);

CREATE POLICY "pembayaran_insert"
ON public.pembayaran FOR INSERT
WITH CHECK (
  auth.uid() = (
    SELECT buyer_id FROM public.pesanan WHERE id = pesanan_id
  )
);

-- =========================================
-- WISHLIST
-- =========================================
CREATE POLICY "wishlist_all"
ON public.wishlist FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- =========================================
-- KERANJANG
-- =========================================
CREATE POLICY "keranjang_all"
ON public.keranjang FOR ALL
USING (auth.uid() = user_id)
WITH CHECK (auth.uid() = user_id);

-- =========================================
-- LAPORAN PAJAK
-- =========================================
CREATE POLICY "laporan_pajak_select"
ON public.laporan_pajak FOR SELECT
USING (public.is_pemerintah());