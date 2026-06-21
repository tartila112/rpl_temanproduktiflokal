CREATE TABLE public.laporan_pajak (
  id              UUID           PRIMARY KEY DEFAULT gen_random_uuid(),
  periode         TEXT           NOT NULL UNIQUE, -- format: '2024-06'
  total_pajak     DECIMAL(15,2)  NOT NULL DEFAULT 0,
  total_transaksi INTEGER        NOT NULL DEFAULT 0,
  total_penjualan DECIMAL(15,2)  NOT NULL DEFAULT 0,
  status          TEXT           DEFAULT 'proses'
                  CHECK (status IN ('proses', 'tersalur')),
  created_at      TIMESTAMPTZ    DEFAULT now(),
  updated_at      TIMESTAMPTZ    DEFAULT now()
);

CREATE OR REPLACE VIEW laporan_pajak_view AS
SELECT 
  TO_CHAR(created_at, 'YYYY-MM') AS periode,
  SUM(pajak_nominal) AS total_pajak,
  COUNT(*) AS total_transaksi,
  SUM(total_harga) AS total_penjualan
FROM public.pesanan
WHERE status = 'selesai'
GROUP BY periode;