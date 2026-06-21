CREATE TABLE public.pemerintah (
  id          UUID  PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     UUID  NOT NULL UNIQUE REFERENCES public.users(id) ON DELETE CASCADE,
  jabatan     TEXT,
  instansi    TEXT  NOT NULL,
  wilayah     TEXT  NOT NULL,
  level_akses TEXT  DEFAULT 'kabupaten'
              CHECK (level_akses IN ('kabupaten', 'provinsi', 'nasional')),
  created_at  TIMESTAMPTZ DEFAULT now()
);