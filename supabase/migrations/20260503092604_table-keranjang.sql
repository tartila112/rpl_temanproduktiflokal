CREATE TABLE public.keranjang (
  id          UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID         NOT NULL UNIQUE REFERENCES public.users(id) ON DELETE CASCADE,
  updated_at  TIMESTAMPTZ  DEFAULT now(),
  status      TEXT         DEFAULT 'aktif'
);