CREATE TABLE public.wishlist (
  id          UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID         NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  produk_id   UUID         NOT NULL REFERENCES public.produk(id) ON DELETE CASCADE,
  created_at  TIMESTAMPTZ  DEFAULT now(),
  UNIQUE(user_id, produk_id)           -- satu produk hanya sekali per user
);