-- ═══════════════════════════════════════════════════════════════
-- FIX: Pastikan storage bucket dibuat di Supabase
--
-- Jalankan SQL ini di Supabase Studio → SQL Editor jika muncul
-- error "Bucket not found" saat upload foto produk atau avatar.
--
-- SQL ini idempotent: aman dijalankan berkali-kali.
-- ═══════════════════════════════════════════════════════════════

-- ── 1. Bucket produk-foto (gambar produk, publik) ────────────
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'produk-foto',
  'produk-foto',
  true,
  5242880,  -- 5 MB per file
  ARRAY['image/jpeg', 'image/jpg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO UPDATE SET
  public             = true,
  file_size_limit    = 5242880,
  allowed_mime_types = ARRAY['image/jpeg', 'image/jpg', 'image/png', 'image/webp'];

-- ── 2. Bucket avatars (foto profil, publik) ──────────────────
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'avatars',
  'avatars',
  true,
  2097152,  -- 2 MB per file
  ARRAY['image/jpeg', 'image/jpg', 'image/png', 'image/webp']
)
ON CONFLICT (id) DO UPDATE SET
  public             = true,
  file_size_limit    = 2097152,
  allowed_mime_types = ARRAY['image/jpeg', 'image/jpg', 'image/png', 'image/webp'];

-- ── 3. Policies produk-foto ──────────────────────────────────
DROP POLICY IF EXISTS "Sellers can upload product images"  ON storage.objects;
DROP POLICY IF EXISTS "Public can view product images"     ON storage.objects;
DROP POLICY IF EXISTS "Sellers can update product images"  ON storage.objects;
DROP POLICY IF EXISTS "Sellers can delete product images"  ON storage.objects;

-- Upload: pengrajin login ke folder UID miliknya
CREATE POLICY "Sellers can upload product images"
  ON storage.objects FOR INSERT
  WITH CHECK (
    bucket_id = 'produk-foto'
    AND auth.role() = 'authenticated'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

-- Lihat: siapapun (marketplace publik)
CREATE POLICY "Public can view product images"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'produk-foto');

-- Update: hanya pemilik folder
CREATE POLICY "Sellers can update product images"
  ON storage.objects FOR UPDATE
  USING (
    bucket_id = 'produk-foto'
    AND auth.role() = 'authenticated'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

-- Hapus: hanya pemilik folder
CREATE POLICY "Sellers can delete product images"
  ON storage.objects FOR DELETE
  USING (
    bucket_id = 'produk-foto'
    AND auth.role() = 'authenticated'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

-- ── 4. Policies avatars ──────────────────────────────────────
DROP POLICY IF EXISTS "Public can view avatars"           ON storage.objects;
DROP POLICY IF EXISTS "Users can upload their own avatar" ON storage.objects;
DROP POLICY IF EXISTS "Users can update their own avatar" ON storage.objects;
DROP POLICY IF EXISTS "Users can delete their own avatar" ON storage.objects;

-- Lihat: siapapun
CREATE POLICY "Public can view avatars"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'avatars');

-- Upload: pengguna login ke folder UID miliknya
CREATE POLICY "Users can upload their own avatar"
  ON storage.objects FOR INSERT
  WITH CHECK (
    bucket_id = 'avatars'
    AND auth.role() = 'authenticated'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

-- Update: hanya pemilik folder
CREATE POLICY "Users can update their own avatar"
  ON storage.objects FOR UPDATE
  USING (
    bucket_id = 'avatars'
    AND auth.role() = 'authenticated'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

-- Hapus: hanya pemilik folder
CREATE POLICY "Users can delete their own avatar"
  ON storage.objects FOR DELETE
  USING (
    bucket_id = 'avatars'
    AND auth.role() = 'authenticated'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );
