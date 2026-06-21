CREATE TABLE public.detail_keranjang (
  id            UUID           PRIMARY KEY DEFAULT gen_random_uuid(),
  keranjang_id  UUID           NOT NULL REFERENCES public.keranjang(id) ON DELETE CASCADE,
  produk_id     UUID           NOT NULL REFERENCES public.produk(id) ON DELETE CASCADE,
  jumlah        INTEGER        NOT NULL DEFAULT 1 CHECK (jumlah > 0),
  harga_satuan  DECIMAL(15,2)  NOT NULL,    -- snapshot harga saat ditambah
  catatan       TEXT,
  created_at    TIMESTAMPTZ    DEFAULT now(),
  UNIQUE(keranjang_id, produk_id)
);