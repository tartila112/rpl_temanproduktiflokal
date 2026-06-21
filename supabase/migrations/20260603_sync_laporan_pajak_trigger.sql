-- ═══════════════════════════════════════════════════════════════
-- AUTO-SYNC laporan_pajak DARI pesanan
-- Setiap pesanan yang berubah status → 'selesai' akan meng-upsert
-- row di laporan_pajak (aggregate global per periode YYYY-MM).
-- ═══════════════════════════════════════════════════════════════

-- 1. Kebijakan RLS tambahan agar pemerintah bisa INSERT/UPDATE
DROP POLICY IF EXISTS "laporan_pajak_insert" ON public.laporan_pajak;
CREATE POLICY "laporan_pajak_insert"
ON public.laporan_pajak FOR INSERT
TO authenticated
WITH CHECK (public.is_pemerintah());

DROP POLICY IF EXISTS "laporan_pajak_update" ON public.laporan_pajak;
CREATE POLICY "laporan_pajak_update"
ON public.laporan_pajak FOR UPDATE
TO authenticated
USING (public.is_pemerintah())
WITH CHECK (public.is_pemerintah());

-- Tambah hak UPDATE (INSERT sudah ada dari migration sebelumnya)
GRANT UPDATE ON public.laporan_pajak TO authenticated;

-- 2. Fungsi trigger: recalculate aggregate untuk periode yang berubah
--    SECURITY DEFINER → jalan sebagai owner (postgres), bypass RLS
CREATE OR REPLACE FUNCTION public.sync_laporan_pajak_on_selesai()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_periode TEXT;
BEGIN
  -- Hanya proses ketika status berubah menjadi 'selesai'
  IF (TG_OP = 'UPDATE' AND NEW.status = 'selesai' AND COALESCE(OLD.status, '') <> 'selesai')
     OR (TG_OP = 'INSERT' AND NEW.status = 'selesai')
  THEN
    v_periode := TO_CHAR(
      (NEW.created_at AT TIME ZONE 'Asia/Jakarta'),
      'YYYY-MM'
    );

    -- Hitung ulang aggregate global untuk periode ini
    INSERT INTO public.laporan_pajak (periode, total_pajak, total_transaksi, total_penjualan, status)
    SELECT
      v_periode,
      COALESCE(SUM(pajak_nominal), 0),
      COUNT(*),
      COALESCE(SUM(total_harga), 0),
      'proses'
    FROM public.pesanan
    WHERE status = 'selesai'
      AND TO_CHAR(created_at AT TIME ZONE 'Asia/Jakarta', 'YYYY-MM') = v_periode
    ON CONFLICT (periode) DO UPDATE
      SET total_pajak     = EXCLUDED.total_pajak,
          total_transaksi = EXCLUDED.total_transaksi,
          total_penjualan = EXCLUDED.total_penjualan,
          updated_at      = now();
    -- Kolom 'status' TIDAK disentuh — agar 'tersalur' tidak tertimpa
  END IF;

  RETURN NEW;
END;
$$;

-- 3. Pasang trigger pada tabel pesanan
DROP TRIGGER IF EXISTS trigger_sync_laporan_pajak ON public.pesanan;
CREATE TRIGGER trigger_sync_laporan_pajak
  AFTER INSERT OR UPDATE OF status ON public.pesanan
  FOR EACH ROW
  EXECUTE FUNCTION public.sync_laporan_pajak_on_selesai();

-- 4. Backfill: sync semua pesanan selesai yang ada saat ini
DO $$
DECLARE
  v_periode TEXT;
BEGIN
  FOR v_periode IN
    SELECT DISTINCT TO_CHAR(created_at AT TIME ZONE 'Asia/Jakarta', 'YYYY-MM')
    FROM public.pesanan
    WHERE status = 'selesai'
    ORDER BY 1
  LOOP
    INSERT INTO public.laporan_pajak (periode, total_pajak, total_transaksi, total_penjualan, status)
    SELECT
      v_periode,
      COALESCE(SUM(pajak_nominal), 0),
      COUNT(*),
      COALESCE(SUM(total_harga), 0),
      'proses'
    FROM public.pesanan
    WHERE status = 'selesai'
      AND TO_CHAR(created_at AT TIME ZONE 'Asia/Jakarta', 'YYYY-MM') = v_periode
    ON CONFLICT (periode) DO UPDATE
      SET total_pajak     = EXCLUDED.total_pajak,
          total_transaksi = EXCLUDED.total_transaksi,
          total_penjualan = EXCLUDED.total_penjualan,
          updated_at      = now();
  END LOOP;
END;
$$;
