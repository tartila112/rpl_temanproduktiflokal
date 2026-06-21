-- ═══════════════════════════════════════════════════════════
-- Storage bucket: produk-foto
-- Digunakan untuk menyimpan gambar produk yang diupload pengrajin
-- ═══════════════════════════════════════════════════════════

-- 1. Buat bucket (public agar gambar bisa dilihat pembeli tanpa auth)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'produk-foto',
  'produk-foto',
  true,
  5242880,                                    -- 5 MB per file
  ARRAY['image/jpeg', 'image/jpg', 'image/png']
)
ON CONFLICT (id) DO UPDATE SET
  public             = true,
  file_size_limit    = 5242880,
  allowed_mime_types = ARRAY['image/jpeg', 'image/jpg', 'image/png'];

-- 2. Hapus policy lama jika ada agar tidak duplikat
DROP POLICY IF EXISTS "Sellers can upload product images"  ON storage.objects;
DROP POLICY IF EXISTS "Public can view product images"     ON storage.objects;
DROP POLICY IF EXISTS "Sellers can update product images"  ON storage.objects;
DROP POLICY IF EXISTS "Sellers can delete product images"  ON storage.objects;

-- 3. Upload: hanya pengrajin yang login, ke folder miliknya (uid/...)
CREATE POLICY "Sellers can upload product images"
  ON storage.objects FOR INSERT
  WITH CHECK (
    bucket_id = 'produk-foto'
    AND auth.role() = 'authenticated'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

-- 4. Read: siapa saja bisa melihat gambar produk (public marketplace)
CREATE POLICY "Public can view product images"
  ON storage.objects FOR SELECT
  USING (bucket_id = 'produk-foto');

-- 5. Update: pengrajin hanya bisa update file di folder miliknya
CREATE POLICY "Sellers can update product images"
  ON storage.objects FOR UPDATE
  USING (
    bucket_id = 'produk-foto'
    AND auth.role() = 'authenticated'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );

-- 6. Delete: pengrajin hanya bisa hapus file di folder miliknya
CREATE POLICY "Sellers can delete product images"
  ON storage.objects FOR DELETE
  USING (
    bucket_id = 'produk-foto'
    AND auth.role() = 'authenticated'
    AND (storage.foldername(name))[1] = auth.uid()::text
  );
