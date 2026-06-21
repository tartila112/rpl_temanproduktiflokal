-- ═══════════════════════════════════════════════════════════════
-- FIX HAPUS USER PERMANEN OLEH PEMERINTAH
-- Jalankan SELURUH isi file ini di Supabase SQL Editor
-- ═══════════════════════════════════════════════════════════════

-- ─────────────────────────────────────────────────────────────
-- BAGIAN 1: Fix FK cascade — deteksi nama constraint secara dinamis
-- (aman untuk constraint dengan nama apapun)
-- ─────────────────────────────────────────────────────────────

-- Fungsi helper lokal untuk drop + add FK
CREATE OR REPLACE FUNCTION public._fix_fk(
  p_table TEXT, p_col TEXT,
  p_ref_table TEXT, p_ref_col TEXT,
  p_on_delete TEXT,
  p_new_name TEXT
) RETURNS void LANGUAGE plpgsql AS $$
DECLARE r RECORD;
BEGIN
  -- Drop semua FK existing pada kolom ini
  FOR r IN
    SELECT c.conname
    FROM pg_constraint c
    JOIN pg_attribute a ON a.attnum = ANY(c.conkey) AND a.attrelid = c.conrelid
    WHERE c.conrelid = p_table::regclass AND c.contype = 'f' AND a.attname = p_col
  LOOP
    EXECUTE format('ALTER TABLE %s DROP CONSTRAINT %I', p_table, r.conname);
  END LOOP;
  -- Tambah FK baru dengan CASCADE/SET NULL
  EXECUTE format(
    'ALTER TABLE %s ADD CONSTRAINT %I FOREIGN KEY (%s) REFERENCES %s(%s) ON DELETE %s',
    p_table, p_new_name, p_col, p_ref_table, p_ref_col, p_on_delete
  );
EXCEPTION WHEN OTHERS THEN
  RAISE NOTICE 'Skipping % . % : %', p_table, p_col, SQLERRM;
END $$;

-- Jalankan semua fix FK
SELECT public._fix_fk('public.pesanan',    'buyer_id',   'public.users',         'id', 'CASCADE',  'pesanan_buyer_id_fkey');
SELECT public._fix_fk('public.pesanan',    'pemilik_id', 'public.pemilik_usaha', 'id', 'CASCADE',  'pesanan_pemilik_id_fkey');
SELECT public._fix_fk('public.ulasan',     'user_id',    'public.users',         'id', 'CASCADE',  'ulasan_user_id_fkey');
SELECT public._fix_fk('public.ulasan',     'pesanan_id', 'public.pesanan',       'id', 'CASCADE',  'ulasan_pesanan_id_fkey');
SELECT public._fix_fk('public.ulasan',     'produk_id',  'public.produk',        'id', 'CASCADE',  'ulasan_produk_id_fkey');
SELECT public._fix_fk('public.verifikasi', 'pemilik_id', 'public.pemilik_usaha', 'id', 'CASCADE',  'verifikasi_pemilik_id_fkey');
SELECT public._fix_fk('public.verifikasi', 'kurator_id', 'public.users',         'id', 'SET NULL', 'verifikasi_kurator_id_fkey');
SELECT public._fix_fk('public.produk',     'pemilik_id', 'public.pemilik_usaha', 'id', 'CASCADE',  'produk_pemilik_id_fkey');
SELECT public._fix_fk('public.pembayaran', 'pesanan_id', 'public.pesanan',       'id', 'CASCADE',  'pembayaran_pesanan_id_fkey');
SELECT public._fix_fk('public.pengiriman', 'pesanan_id', 'public.pesanan',       'id', 'CASCADE',  'pengiriman_pesanan_id_fkey');
SELECT public._fix_fk('public.e_learning', 'created_by', 'public.users',         'id', 'SET NULL', 'e_learning_created_by_fkey');

-- Hapus fungsi helper (tidak diperlukan lagi)
DROP FUNCTION IF EXISTS public._fix_fk(TEXT,TEXT,TEXT,TEXT,TEXT,TEXT);

-- ─────────────────────────────────────────────────────────────
-- BAGIAN 2: Pastikan RLS DELETE policy ada di public.users
-- ─────────────────────────────────────────────────────────────
DROP POLICY IF EXISTS "users_delete_pemerintah" ON public.users;
DROP POLICY IF EXISTS "users_delete_gov"         ON public.users;
CREATE POLICY "users_delete_pemerintah"
ON public.users FOR DELETE
USING (public.is_pemerintah());

-- ─────────────────────────────────────────────────────────────
-- BAGIAN 3: Fungsi SECURITY DEFINER (bypass RLS sepenuhnya)
-- Ini solusi paling andal — tidak bergantung pada RLS policy.
-- Runs as postgres → bisa delete dari public.users langsung.
-- ─────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION public.admin_delete_user(target_user_id UUID)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER   -- runs as postgres, bypass RLS
SET search_path = public
AS $$
BEGIN
  -- Verifikasi pemanggil adalah pemerintah/kurator
  IF NOT EXISTS (
    SELECT 1 FROM public.users
    WHERE id = auth.uid() AND role IN ('pemerintah', 'kurator')
  ) THEN
    RAISE EXCEPTION 'Access denied: hanya pemerintah yang dapat menghapus user';
  END IF;

  -- Hapus dari public.users
  -- FK CASCADE akan otomatis hapus: pemilik_usaha → produk → pesanan → dll
  DELETE FROM public.users WHERE id = target_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'User dengan id % tidak ditemukan', target_user_id;
  END IF;
END;
$$;

-- Izinkan authenticated users memanggil fungsi ini
-- (fungsi sendiri yang cek apakah caller adalah pemerintah)
REVOKE ALL ON FUNCTION public.admin_delete_user(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.admin_delete_user(UUID) TO authenticated;

-- ─────────────────────────────────────────────────────────────
-- VERIFIKASI (opsional — jalankan terpisah untuk cek hasil)
-- ─────────────────────────────────────────────────────────────
-- SELECT routine_name FROM information_schema.routines
-- WHERE routine_schema = 'public' AND routine_name = 'admin_delete_user';
--
-- SELECT tc.table_name, kcu.column_name, rc.delete_rule
-- FROM information_schema.table_constraints tc
-- JOIN information_schema.key_column_usage kcu
--   ON tc.constraint_name = kcu.constraint_name AND tc.table_schema = kcu.table_schema
-- JOIN information_schema.referential_constraints rc
--   ON tc.constraint_name = rc.constraint_name
-- WHERE tc.constraint_type = 'FOREIGN KEY' AND tc.table_schema = 'public'
--   AND tc.table_name IN ('pesanan','ulasan','verifikasi','produk','pembayaran','pengiriman')
-- ORDER BY tc.table_name, kcu.column_name;
