-- ═══════════════════════════════════════════════════════════════
-- REVIEWS SYSTEM — Augmentasi tabel yang sudah ada
-- Run in Supabase Studio → SQL Editor
-- ═══════════════════════════════════════════════════════════════
-- NOTE: tabel ulasan sudah ada (20260503092958_table-ulasan.sql)
--       kolom rating_avg, jumlah_ulasan, terjual_count sudah ada
--       di tabel produk (20260503092351_table-produk.sql)
--       Migration ini hanya menambahkan RLS + trigger + storage bucket.

-- 1. RLS for ulasan
ALTER TABLE public.ulasan ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "ulasan_select" ON public.ulasan;
CREATE POLICY "ulasan_select" ON public.ulasan
  FOR SELECT USING (true);

DROP POLICY IF EXISTS "ulasan_insert" ON public.ulasan;
CREATE POLICY "ulasan_insert" ON public.ulasan
  FOR INSERT WITH CHECK (
    auth.uid() = user_id
    AND EXISTS (
      SELECT 1 FROM public.pesanan
      WHERE id = pesanan_id
        AND buyer_id = auth.uid()
        AND status = 'selesai'
    )
  );

DROP POLICY IF EXISTS "ulasan_update" ON public.ulasan;
CREATE POLICY "ulasan_update" ON public.ulasan
  FOR UPDATE USING (auth.uid() = user_id)
  WITH CHECK (auth.uid() = user_id);

GRANT SELECT              ON public.ulasan TO anon;
GRANT SELECT, INSERT, UPDATE ON public.ulasan TO authenticated;

-- 2. Storage bucket untuk foto ulasan
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('ulasan-foto', 'ulasan-foto', true, 5242880, ARRAY['image/jpeg','image/png','image/webp'])
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "ulasan_foto_read"   ON storage.objects;
DROP POLICY IF EXISTS "ulasan_foto_upload" ON storage.objects;
CREATE POLICY "ulasan_foto_read" ON storage.objects
  FOR SELECT USING (bucket_id = 'ulasan-foto');
CREATE POLICY "ulasan_foto_upload" ON storage.objects
  FOR INSERT WITH CHECK (bucket_id = 'ulasan-foto' AND auth.uid() IS NOT NULL);

-- 3. Trigger: auto-update rating_avg & jumlah_ulasan setelah INSERT/UPDATE/DELETE ulasan
CREATE OR REPLACE FUNCTION public.sync_produk_rating()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
DECLARE v_pid UUID;
BEGIN
  v_pid := COALESCE(NEW.produk_id, OLD.produk_id);
  UPDATE public.produk
  SET
    rating_avg    = COALESCE((SELECT ROUND(AVG(rating::DECIMAL), 2) FROM public.ulasan WHERE produk_id = v_pid), 0),
    jumlah_ulasan = (SELECT COUNT(*) FROM public.ulasan WHERE produk_id = v_pid),
    updated_at    = now()
  WHERE id = v_pid;
  RETURN COALESCE(NEW, OLD);
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_produk_rating ON public.ulasan;
CREATE TRIGGER trg_sync_produk_rating
  AFTER INSERT OR UPDATE OR DELETE ON public.ulasan
  FOR EACH ROW EXECUTE FUNCTION public.sync_produk_rating();

-- 4. Trigger: auto-update terjual_count ketika status pesanan → 'selesai'
CREATE OR REPLACE FUNCTION public.sync_terjual_count()
RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $$
DECLARE item JSONB; pid UUID; qty INT;
BEGIN
  IF NEW.status = 'selesai' AND (OLD.status IS DISTINCT FROM 'selesai') THEN
    FOR item IN SELECT * FROM jsonb_array_elements(NEW.items) LOOP
      pid := (item->>'produk_id')::UUID;
      qty := COALESCE((item->>'jumlah')::INT, 1);
      UPDATE public.produk SET terjual_count = COALESCE(terjual_count, 0) + qty WHERE id = pid;
    END LOOP;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_sync_terjual_count ON public.pesanan;
CREATE TRIGGER trg_sync_terjual_count
  AFTER UPDATE ON public.pesanan
  FOR EACH ROW EXECUTE FUNCTION public.sync_terjual_count();
