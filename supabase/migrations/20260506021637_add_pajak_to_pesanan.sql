ALTER TABLE public.pesanan
ADD COLUMN IF NOT EXISTS pajak_persen DECIMAL(5,2) DEFAULT 2.5,
ADD COLUMN IF NOT EXISTS pajak_nominal DECIMAL(15,2) DEFAULT 0;

CREATE OR REPLACE FUNCTION public.hitung_pajak_pesanan()
RETURNS TRIGGER AS $$
BEGIN
  NEW.pajak_nominal := NEW.total_harga * (NEW.pajak_persen / 100);
  NEW.grand_total := NEW.total_harga + NEW.pajak_nominal;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trigger_hitung_pajak
BEFORE INSERT OR UPDATE ON public.pesanan
FOR EACH ROW
EXECUTE FUNCTION public.hitung_pajak_pesanan();