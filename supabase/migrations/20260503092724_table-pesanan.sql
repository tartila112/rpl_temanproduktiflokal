CREATE TABLE public.pesanan (
  id              UUID           PRIMARY KEY DEFAULT gen_random_uuid(),
  buyer_id        UUID           NOT NULL REFERENCES public.users(id),
  pemilik_id      UUID           NOT NULL REFERENCES public.pemilik_usaha(id),
  total_harga     DECIMAL(15,2)  NOT NULL,
  pajak_otomatis  DECIMAL(15,2)  NOT NULL DEFAULT 0,  -- 3% otomatis
  grand_total     DECIMAL(15,2)  NOT NULL,
  mata_uang       TEXT           DEFAULT 'IDR',
  status          TEXT           NOT NULL DEFAULT 'menunggu'
                  CHECK (status IN ('menunggu', 'dibayar', 'diproses', 'dikirim', 'selesai', 'dibatalkan')),
  items           JSONB          NOT NULL DEFAULT '[]',  -- snapshot item pesanan
  alamat_kirim    JSONB          NOT NULL,
  catatan         TEXT,
  created_at      TIMESTAMPTZ    DEFAULT now(),
  updated_at      TIMESTAMPTZ    DEFAULT now()
);
CREATE INDEX idx_pesanan_buyer   ON public.pesanan(buyer_id);
CREATE INDEX idx_pesanan_seller  ON public.pesanan(pemilik_id);