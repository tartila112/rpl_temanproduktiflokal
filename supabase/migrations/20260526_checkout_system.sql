-- ═══════════════════════════════════════════════════════════════
-- CHECKOUT SYSTEM — Run in Supabase Studio → SQL Editor
-- ═══════════════════════════════════════════════════════════════

-- 1. Tabel alamat_pengiriman (address book per user)
CREATE TABLE IF NOT EXISTS public.alamat_pengiriman (
  id             UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id        UUID         NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  nama_penerima  TEXT         NOT NULL,
  no_hp          TEXT         NOT NULL,
  provinsi       TEXT         NOT NULL,
  kota           TEXT         NOT NULL,
  kecamatan      TEXT         NOT NULL,
  kode_pos       TEXT         NOT NULL,
  alamat_lengkap TEXT         NOT NULL,
  is_default     BOOLEAN      NOT NULL DEFAULT false,
  created_at     TIMESTAMPTZ  DEFAULT now(),
  updated_at     TIMESTAMPTZ  DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_alamat_user ON public.alamat_pengiriman(user_id);

-- RLS for alamat_pengiriman
ALTER TABLE public.alamat_pengiriman ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS "alamat_all"      ON public.alamat_pengiriman;
CREATE POLICY "alamat_all" ON public.alamat_pengiriman
  FOR ALL USING (auth.uid() = user_id) WITH CHECK (auth.uid() = user_id);

GRANT SELECT, INSERT, UPDATE, DELETE ON public.alamat_pengiriman TO authenticated;

-- 2. Tambah kolom ongkir & ekspedisi ke pesanan (idempotent)
ALTER TABLE public.pesanan ADD COLUMN IF NOT EXISTS ongkir      DECIMAL(15,2) NOT NULL DEFAULT 0;
ALTER TABLE public.pesanan ADD COLUMN IF NOT EXISTS ekspedisi   TEXT;

-- 3. Fungsi + Trigger: kurangi stok saat pesanan dibuat
CREATE OR REPLACE FUNCTION public.kurangi_stok_on_order()
RETURNS TRIGGER AS $$
DECLARE
  item_json  JSONB;
  pid        UUID;
  qty        INT;
  cur_stok   INT;
BEGIN
  FOR item_json IN SELECT * FROM jsonb_array_elements(NEW.items) LOOP
    pid := (item_json->>'produk_id')::UUID;
    qty := (item_json->>'jumlah')::INT;

    SELECT stok INTO cur_stok FROM public.produk WHERE id = pid FOR UPDATE;

    IF cur_stok IS NULL THEN
      RAISE EXCEPTION 'Produk % tidak ditemukan', pid;
    END IF;

    IF cur_stok < qty THEN
      RAISE EXCEPTION 'Stok produk % tidak mencukupi (ada: %, diminta: %)', pid, cur_stok, qty;
    END IF;

    UPDATE public.produk SET stok = stok - qty, updated_at = now() WHERE id = pid;
  END LOOP;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS trigger_kurangi_stok ON public.pesanan;
CREATE TRIGGER trigger_kurangi_stok
  AFTER INSERT ON public.pesanan
  FOR EACH ROW EXECUTE FUNCTION public.kurangi_stok_on_order();

-- 4. Pengiriman RLS (seller & buyer can select/insert)
DROP POLICY IF EXISTS "pengiriman_select" ON public.pengiriman;
CREATE POLICY "pengiriman_select" ON public.pengiriman
  FOR SELECT USING (
    auth.uid() = (SELECT buyer_id  FROM public.pesanan WHERE id = pesanan_id)
    OR auth.uid() = (SELECT pu.user_id FROM public.pesanan p JOIN public.pemilik_usaha pu ON pu.id = p.pemilik_id WHERE p.id = pesanan_id)
  );

DROP POLICY IF EXISTS "pengiriman_insert" ON public.pengiriman;
CREATE POLICY "pengiriman_insert" ON public.pengiriman
  FOR INSERT WITH CHECK (
    auth.uid() = (SELECT pu.user_id FROM public.pesanan p JOIN public.pemilik_usaha pu ON pu.id = p.pemilik_id WHERE p.id = pesanan_id)
  );

DROP POLICY IF EXISTS "pengiriman_update" ON public.pengiriman;
CREATE POLICY "pengiriman_update" ON public.pengiriman
  FOR UPDATE USING (
    auth.uid() = (SELECT pu.user_id FROM public.pesanan p JOIN public.pemilik_usaha pu ON pu.id = p.pemilik_id WHERE p.id = pesanan_id)
  );
