-- ═══════════════════════════════════════════════════════════════
-- SELF DELETE ACCOUNT — Allow users to delete their own account
-- Safe to run multiple times (fully idempotent)
-- ═══════════════════════════════════════════════════════════════

-- Allow any authenticated user to delete their own row from public.users
-- (CASCADE akan menghapus semua data relasi: pemilik_usaha, produk, pesanan, dll)
DROP POLICY IF EXISTS "users_delete_own" ON public.users;
CREATE POLICY "users_delete_own"
ON public.users FOR DELETE
USING (auth.uid() = id);

-- Note: Pemerintah already covered by existing "users_delete_pemerintah" policy
-- Note: auth.users entry remains orphaned after deletion — the app's init()
--       detects the missing public.users row and auto-logs-out on next login attempt
