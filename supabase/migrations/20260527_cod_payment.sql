-- ═══════════════════════════════════════════════════════════════
-- COD & PAYMENT METHOD SYSTEM
-- Run in Supabase Studio → SQL Editor
-- ═══════════════════════════════════════════════════════════════

-- 1. Tambah kolom support_cod ke pemilik_usaha
ALTER TABLE public.pemilik_usaha
  ADD COLUMN IF NOT EXISTS support_cod BOOLEAN NOT NULL DEFAULT false;

-- 2. Tambah kolom metode_pembayaran ke pesanan
ALTER TABLE public.pesanan
  ADD COLUMN IF NOT EXISTS metode_pembayaran TEXT NOT NULL DEFAULT 'transfer_bank'
  CHECK (metode_pembayaran IN ('cod', 'transfer_bank', 'e_wallet'));

-- 3. RLS policy update pemilik_usaha (seller can update own record)
DROP POLICY IF EXISTS "pemilik_update_own" ON public.pemilik_usaha;
CREATE POLICY "pemilik_update_own" ON public.pemilik_usaha
  FOR UPDATE USING (auth.uid() = user_id)
  WITH CHECK  (auth.uid() = user_id);

GRANT UPDATE (support_cod) ON public.pemilik_usaha TO authenticated;
