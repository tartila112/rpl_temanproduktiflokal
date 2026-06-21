-- ═══════════════════════════════════════════════════════════
-- FIX: Allow pemerintah role to manage users (suspend/delete)
-- Run this in Supabase SQL Editor
-- This script is fully idempotent (safe to run multiple times)
-- ═══════════════════════════════════════════════════════════

-- ============================================================
-- 0. SCHEMA & STORAGE SETUP (ADD MISSING COLUMNS & BUCKET)
-- ============================================================
-- Add missing columns to public.users table if they don't exist
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS alamat TEXT;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS negara TEXT DEFAULT 'Indonesia';
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS foto_profil TEXT;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS jabatan TEXT;
ALTER TABLE public.users ADD COLUMN IF NOT EXISTS instansi TEXT;

-- Ensure avatars storage bucket exists and is public
INSERT INTO storage.buckets (id, name, public)
VALUES ('avatars', 'avatars', true)
ON CONFLICT (id) DO NOTHING;

-- Grant public read access to avatars bucket
DROP POLICY IF EXISTS "Public Read Access on avatars" ON storage.objects;
CREATE POLICY "Public Read Access on avatars"
ON storage.objects FOR SELECT
USING (bucket_id = 'avatars');

-- Grant authenticated upload access to avatars bucket
DROP POLICY IF EXISTS "Auth Upload Access on avatars" ON storage.objects;
CREATE POLICY "Auth Upload Access on avatars"
ON storage.objects FOR INSERT
TO authenticated
WITH CHECK (bucket_id = 'avatars');

-- Grant owner edit access on avatars bucket
DROP POLICY IF EXISTS "Owner Edit Access on avatars" ON storage.objects;
CREATE POLICY "Owner Edit Access on avatars"
ON storage.objects FOR ALL
TO authenticated
USING (bucket_id = 'avatars' AND auth.uid()::text = owner::text);



-- =========================================
-- CLEAN UP EXISTING POLICIES (IF ANY)
-- =========================================
DROP POLICY IF EXISTS "users_update_pemerintah" ON public.users;
DROP POLICY IF EXISTS "users_delete_pemerintah" ON public.users;

DROP POLICY IF EXISTS "pemilik_update_pemerintah" ON public.pemilik_usaha;
DROP POLICY IF EXISTS "pemilik_delete_pemerintah" ON public.pemilik_usaha;

DROP POLICY IF EXISTS "produk_delete_pemerintah" ON public.produk;

DROP POLICY IF EXISTS "pesanan_update_pemerintah" ON public.pesanan;
DROP POLICY IF EXISTS "pesanan_delete_pemerintah" ON public.pesanan;

DROP POLICY IF EXISTS "pembayaran_select_pemerintah" ON public.pembayaran;
DROP POLICY IF EXISTS "pembayaran_delete_pemerintah" ON public.pembayaran;

DROP POLICY IF EXISTS "keranjang_select_pemerintah" ON public.keranjang;
DROP POLICY IF EXISTS "keranjang_delete_pemerintah" ON public.keranjang;

DROP POLICY IF EXISTS "detail_keranjang_select_pemerintah" ON public.detail_keranjang;
DROP POLICY IF EXISTS "detail_keranjang_delete_pemerintah" ON public.detail_keranjang;

DROP POLICY IF EXISTS "pengiriman_select_pemerintah" ON public.pengiriman;
DROP POLICY IF EXISTS "pengiriman_delete_pemerintah" ON public.pengiriman;

DROP POLICY IF EXISTS "verifikasi_select_pemerintah" ON public.verifikasi;
DROP POLICY IF EXISTS "verifikasi_insert_pemerintah" ON public.verifikasi;
DROP POLICY IF EXISTS "verifikasi_update_pemerintah" ON public.verifikasi;
DROP POLICY IF EXISTS "verifikasi_delete_pemerintah" ON public.verifikasi;

DROP POLICY IF EXISTS "ulasan_select_pemerintah" ON public.ulasan;
DROP POLICY IF EXISTS "ulasan_delete_pemerintah" ON public.ulasan;


-- =========================================
-- 1. USERS - Allow pemerintah to UPDATE & DELETE
-- =========================================
CREATE POLICY "users_update_pemerintah"
ON public.users FOR UPDATE
USING (public.is_pemerintah());

CREATE POLICY "users_delete_pemerintah"
ON public.users FOR DELETE
USING (public.is_pemerintah());


-- =========================================
-- 2. PEMILIK_USAHA - Allow pemerintah to manage
-- =========================================
CREATE POLICY "pemilik_update_pemerintah"
ON public.pemilik_usaha FOR UPDATE
USING (public.is_pemerintah());

CREATE POLICY "pemilik_delete_pemerintah"
ON public.pemilik_usaha FOR DELETE
USING (public.is_pemerintah());


-- =========================================
-- 3. PRODUK - Allow pemerintah to DELETE
-- =========================================
CREATE POLICY "produk_delete_pemerintah"
ON public.produk FOR DELETE
USING (public.is_pemerintah());


-- =========================================
-- 4. PESANAN - Allow pemerintah to manage
-- =========================================
CREATE POLICY "pesanan_update_pemerintah"
ON public.pesanan FOR UPDATE
USING (public.is_pemerintah());

CREATE POLICY "pesanan_delete_pemerintah"
ON public.pesanan FOR DELETE
USING (public.is_pemerintah());


-- =========================================
-- 5. PEMBAYARAN - Allow pemerintah to SELECT and DELETE
-- =========================================
CREATE POLICY "pembayaran_select_pemerintah"
ON public.pembayaran FOR SELECT
USING (public.is_pemerintah());

CREATE POLICY "pembayaran_delete_pemerintah"
ON public.pembayaran FOR DELETE
USING (public.is_pemerintah());

-- =========================================
-- 6. KERANJANG - Allow pemerintah to manage
-- =========================================
CREATE POLICY "keranjang_select_pemerintah"
ON public.keranjang FOR SELECT
USING (public.is_pemerintah());

CREATE POLICY "keranjang_delete_pemerintah"
ON public.keranjang FOR DELETE
USING (public.is_pemerintah());


-- =========================================
-- 7. DETAIL_KERANJANG - Allow pemerintah to manage
-- =========================================
CREATE POLICY "detail_keranjang_select_pemerintah"
ON public.detail_keranjang FOR SELECT
USING (public.is_pemerintah());

CREATE POLICY "detail_keranjang_delete_pemerintah"
ON public.detail_keranjang FOR DELETE
USING (public.is_pemerintah());


-- =========================================
-- 8. PENGIRIMAN - Allow pemerintah to SELECT and DELETE
-- =========================================
CREATE POLICY "pengiriman_select_pemerintah"
ON public.pengiriman FOR SELECT
USING (public.is_pemerintah());

CREATE POLICY "pengiriman_delete_pemerintah"
ON public.pengiriman FOR DELETE
USING (public.is_pemerintah());


-- =========================================
-- 9. VERIFIKASI - Allow pemerintah to manage
-- =========================================
CREATE POLICY "verifikasi_select_pemerintah"
ON public.verifikasi FOR SELECT
USING (public.is_pemerintah());

CREATE POLICY "verifikasi_insert_pemerintah"
ON public.verifikasi FOR INSERT
WITH CHECK (public.is_pemerintah());

CREATE POLICY "verifikasi_update_pemerintah"
ON public.verifikasi FOR UPDATE
USING (public.is_pemerintah());

CREATE POLICY "verifikasi_delete_pemerintah"
ON public.verifikasi FOR DELETE
USING (public.is_pemerintah());


-- =========================================
-- 10. ULASAN - Allow pemerintah to SELECT and DELETE
-- =========================================
CREATE POLICY "ulasan_select_pemerintah"
ON public.ulasan FOR SELECT
USING (public.is_pemerintah());

CREATE POLICY "ulasan_delete_pemerintah"
ON public.ulasan FOR DELETE
USING (public.is_pemerintah());


-- ============================================================
-- 11. DEFAULT PEMERINTAH USER SEEDING (FOR TESTING)
-- Email: admin.pemda@sipedan.go.id
-- Password: password123
-- ============================================================

-- Enable pgcrypto if not enabled
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- Insert into auth.users if not exists
INSERT INTO auth.users (
  instance_id,
  id,
  aud,
  role,
  email,
  encrypted_password,
  email_confirmed_at,
  recovery_sent_at,
  last_sign_in_at,
  raw_app_meta_data,
  raw_user_meta_data,
  created_at,
  updated_at,
  confirmation_token,
  email_change,
  email_change_token_new,
  recovery_token
)
SELECT
  '00000000-0000-0000-0000-000000000000',
  'd6be5e7e-399a-4f51-b841-5dfd3581c7e9', -- Fixed UUID for consistency
  'authenticated',
  'authenticated',
  'admin.pemda@sipedan.go.id',
  crypt('password123', gen_salt('bf')),
  now(),
  now(),
  now(),
  '{"provider": "email", "providers": ["email"]}',
  '{"nama": "Admin Pemda", "role": "pemerintah"}',
  now(),
  now(),
  '',
  '',
  '',
  ''
WHERE NOT EXISTS (
  SELECT 1 FROM auth.users WHERE email = 'admin.pemda@sipedan.go.id'
);

-- Associate in auth.identities if not exists
INSERT INTO auth.identities (
  id,
  user_id,
  identity_data,
  provider,
  provider_id,
  last_sign_in_at,
  created_at,
  updated_at
)
SELECT
  'd6be5e7e-399a-4f51-b841-5dfd3581c7e9',
  'd6be5e7e-399a-4f51-b841-5dfd3581c7e9',
  json_build_object('sub', 'd6be5e7e-399a-4f51-b841-5dfd3581c7e9', 'email', 'admin.pemda@sipedan.go.id'),
  'email',
  'admin.pemda@sipedan.go.id',
  now(),
  now(),
  now()
WHERE NOT EXISTS (
  SELECT 1 FROM auth.identities WHERE user_id = 'd6be5e7e-399a-4f51-b841-5dfd3581c7e9'
);

-- Ensure public.users has the correct role and is active (in case it existed or trigger had issues)
INSERT INTO public.users (id, email, nama, role, aktif, created_at, updated_at)
VALUES (
  'd6be5e7e-399a-4f51-b841-5dfd3581c7e9',
  'admin.pemda@sipedan.go.id',
  'Admin Pemda',
  'pemerintah',
  true,
  now(),
  now()
)
ON CONFLICT (id) DO UPDATE 
SET role = 'pemerintah', aktif = true;

