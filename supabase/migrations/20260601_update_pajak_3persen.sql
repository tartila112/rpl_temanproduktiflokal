-- Pajak 3% dengan threshold minimum Rp 100.000
-- grand_total sekarang include ongkir
-- pajak_otomatis di-sync dari pajak_nominal (dipakai government dashboard)

ALTER TABLE public.pesanan
  ALTER COLUMN pajak_persen SET DEFAULT 3;

CREATE OR REPLACE FUNCTION public.hitung_pajak_pesanan()
RETURNS TRIGGER AS $$
BEGIN
  -- Pastikan pajak_persen terisi 3 jika kosong/0
  IF NEW.pajak_persen IS NULL OR NEW.pajak_persen = 0 THEN
    NEW.pajak_persen := 3;
  END IF;

  -- Pajak hanya berlaku jika subtotal >= Rp 100.000
  IF NEW.total_harga >= 100000 THEN
    NEW.pajak_nominal := ROUND(NEW.total_harga * (NEW.pajak_persen / 100.0), 2);
  ELSE
    NEW.pajak_nominal := 0;
  END IF;

  -- Sync pajak_otomatis (digunakan dashboard pemerintah)
  NEW.pajak_otomatis := NEW.pajak_nominal;

  -- Grand total = subtotal produk + pajak + ongkir
  NEW.grand_total := NEW.total_harga
                   + NEW.pajak_nominal
                   + COALESCE(NEW.ongkir, 0);

  RETURN NEW;
END;
$$ LANGUAGE plpgsql;
