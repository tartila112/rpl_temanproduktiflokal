CREATE TABLE public.pengiriman (
  id            UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
  pesanan_id    UUID         NOT NULL UNIQUE REFERENCES public.pesanan(id),
  ekspedisi     TEXT         NOT NULL,
  nomor_resi    TEXT,
  status_kirim  TEXT         DEFAULT 'menunggu'
                CHECK (status_kirim IN ('menunggu', 'dikemas', 'dikirim', 'tiba', 'selesai')),
  estimasi_tiba DATE,
  dikirim_at    TIMESTAMPTZ,
  tiba_at       TIMESTAMPTZ,
  created_at    TIMESTAMPTZ  DEFAULT now()
);