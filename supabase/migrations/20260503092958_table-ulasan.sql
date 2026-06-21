CREATE TABLE public.ulasan (
  id          UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
  pesanan_id  UUID         NOT NULL REFERENCES public.pesanan(id),
  produk_id   UUID         NOT NULL REFERENCES public.produk(id),
  user_id     UUID         NOT NULL REFERENCES public.users(id),
  rating      INTEGER      NOT NULL CHECK (rating BETWEEN 1 AND 5),
  komentar    TEXT,
  foto_urls   TEXT[]       DEFAULT ARRAY[]::TEXT[],
  tgl_ulasan  TIMESTAMPTZ  DEFAULT now(),
  UNIQUE(pesanan_id, produk_id, user_id)
);