-- ═══════════════════════════════════════════════════════════════
-- VERIFICATION KTP SYSTEM — Run in Supabase Studio → SQL Editor
-- Safe to run multiple times (fully idempotent)
-- ═══════════════════════════════════════════════════════════════

-- 1. Add catatan_penolakan column to pemilik_usaha (safe, idempotent)
ALTER TABLE public.pemilik_usaha
  ADD COLUMN IF NOT EXISTS catatan_penolakan TEXT;

-- 2. Storage bucket for KTP documents (private — pemerintah only can view)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
  VALUES (
    'ktp-foto',
    'ktp-foto',
    false,        -- PRIVATE: tidak bisa diakses publik
    10485760,     -- 10 MB maksimum
    ARRAY['image/jpeg', 'image/png', 'image/webp']
  )
  ON CONFLICT (id) DO NOTHING;

-- 3. RLS Policies for ktp-foto bucket

-- Pengrajin (owner) bisa upload KTP milik sendiri
DROP POLICY IF EXISTS "ktp_insert_owner" ON storage.objects;
CREATE POLICY "ktp_insert_owner" ON storage.objects
  FOR INSERT WITH CHECK (
    bucket_id = 'ktp-foto' AND
    (storage.foldername(name))[1] = auth.uid()::text
  );

-- Pemerintah/kurator bisa lihat semua KTP (untuk review verifikasi)
DROP POLICY IF EXISTS "ktp_select_pemerintah" ON storage.objects;
CREATE POLICY "ktp_select_pemerintah" ON storage.objects
  FOR SELECT USING (
    bucket_id = 'ktp-foto' AND public.is_pemerintah()
  );

-- Pengrajin hanya bisa lihat KTP milik sendiri
DROP POLICY IF EXISTS "ktp_select_owner" ON storage.objects;
CREATE POLICY "ktp_select_owner" ON storage.objects
  FOR SELECT USING (
    bucket_id = 'ktp-foto' AND
    (storage.foldername(name))[1] = auth.uid()::text
  );

-- Pengrajin bisa ganti KTP milik sendiri
DROP POLICY IF EXISTS "ktp_update_owner" ON storage.objects;
CREATE POLICY "ktp_update_owner" ON storage.objects
  FOR UPDATE USING (
    bucket_id = 'ktp-foto' AND
    (storage.foldername(name))[1] = auth.uid()::text
  );

-- 4. Grant storage permissions
GRANT SELECT, INSERT, UPDATE ON storage.objects TO authenticated;
