-- Fix: detail_keranjang has RLS enabled but no policy — blocks all cart operations.
-- Run in Supabase Studio → SQL Editor

DROP POLICY IF EXISTS "detail_keranjang_all" ON public.detail_keranjang;
CREATE POLICY "detail_keranjang_all"
ON public.detail_keranjang FOR ALL
USING (
  auth.uid() = (SELECT user_id FROM public.keranjang WHERE id = keranjang_id)
)
WITH CHECK (
  auth.uid() = (SELECT user_id FROM public.keranjang WHERE id = keranjang_id)
);

-- Also grant missing table-level permissions (if using service-level access)
GRANT ALL ON public.detail_keranjang TO authenticated;
