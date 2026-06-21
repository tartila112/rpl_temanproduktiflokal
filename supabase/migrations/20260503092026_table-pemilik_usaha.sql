CREATE TABLE public.pemilik_usaha (
  id                UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id           UUID         NOT NULL UNIQUE REFERENCES public.users(id) ON DELETE CASCADE,
  nama_usaha        TEXT         NOT NULL,
  nomor_ktp         TEXT         NOT NULL,
  ktp_foto_url      TEXT,
  jenis_kerajinan   TEXT,
  alamat_usaha      TEXT,
  kecamatan         TEXT,
  kabupaten         TEXT         DEFAULT 'Wajo',
  provinsi          TEXT         DEFAULT 'Sulawesi Selatan',
  latitude          FLOAT,       -- geotagging
  longitude         FLOAT,
  nomor_rekening    TEXT,
  nama_bank         TEXT,
  paypal_email      TEXT,
  status_verivikasi TEXT         NOT NULL DEFAULT 'menunggu'
                    CHECK (status_verivikasi IN ('menunggu', 'terverifikasi', 'ditolak')),
  export_ready      BOOLEAN      DEFAULT false,
  rating_toko       FLOAT        DEFAULT 0,
  total_ulasan      INTEGER      DEFAULT 0,
  created_at        TIMESTAMPTZ  DEFAULT now()
);