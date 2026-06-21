CREATE TABLE public.produk (
  id              UUID           PRIMARY KEY DEFAULT gen_random_uuid(),
  pemilik_id      UUID           NOT NULL REFERENCES public.pemilik_usaha(id),
  nama_produk     TEXT           NOT NULL,
  deskripsi       TEXT,
  kategori        TEXT,
  harga           DECIMAL(15,2)  NOT NULL CHECK (harga > 0),
  harga_b2b       DECIMAL(15,2),              -- harga grosir B2B
  stok            INTEGER        NOT NULL DEFAULT 0 CHECK (stok >= 0),
  berat_gram      INTEGER,                    -- untuk kalkulasi ongkir
  bahan_baku      TEXT,                       -- traceability
  asal_bahan      TEXT,                       -- misal: Danau Tempe, Wajo
  proses_buat     TEXT,                       -- cara pembuatan
  foto_urls       TEXT[]         DEFAULT ARRAY[]::TEXT[],
  status          TEXT           NOT NULL DEFAULT 'draft'
                  CHECK (status IN ('draft', 'menunggu', 'aktif', 'ditolak')),
  gov_verified    BOOLEAN        DEFAULT false,
  export_ready    BOOLEAN        DEFAULT false,
  terjual_count   INTEGER        DEFAULT 0,
  rating_avg      FLOAT          DEFAULT 0,
  jumlah_ulasan   INTEGER        DEFAULT 0,
  latitude        FLOAT,
  longitude       FLOAT,
  created_at      TIMESTAMPTZ    DEFAULT now(),
  updated_at      TIMESTAMPTZ    DEFAULT now()
);

-- Index untuk pencarian cepat
CREATE INDEX idx_produk_pemilik   ON public.produk(pemilik_id);
CREATE INDEX idx_produk_status    ON public.produk(status);
CREATE INDEX idx_produk_kategori  ON public.produk(kategori);
CREATE INDEX idx_produk_search    ON public.produk USING gin(
  to_tsvector('indonesian', nama_produk || ' ' || COALESCE(deskripsi, ''))
);