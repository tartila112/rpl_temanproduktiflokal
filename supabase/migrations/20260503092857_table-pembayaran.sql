CREATE TABLE public.pembayaran (
  id              UUID           PRIMARY KEY DEFAULT gen_random_uuid(),
  pesanan_id      UUID           NOT NULL UNIQUE REFERENCES public.pesanan(id),
  metode_bayar    TEXT           NOT NULL
                  CHECK (metode_bayar IN ('paypal', 'midtrans', 'transfer_bank', 'gopay', 'ovo', 'dana', 'cod')),
  jumlah          DECIMAL(15,2)  NOT NULL,
  mata_uang       TEXT           DEFAULT 'IDR',
  gateway_id      TEXT,          -- ID dari PayPal/Midtrans
  status          TEXT           DEFAULT 'menunggu'
                  CHECK (status IN ('menunggu', 'berhasil', 'gagal', 'refund')),
  bukti_url       TEXT,
  paid_at         TIMESTAMPTZ,
  created_at      TIMESTAMPTZ    DEFAULT now()
);