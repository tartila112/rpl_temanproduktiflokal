-- ============================================================
-- Tambah policy DELETE pada tabel public.users agar role
-- pemerintah/kurator bisa menghapus akun pengguna secara permanen.
-- ============================================================

DROP POLICY IF EXISTS "users_delete_gov" ON public.users;

CREATE POLICY "users_delete_gov"
ON public.users FOR DELETE
USING (public.is_pemerintah());
