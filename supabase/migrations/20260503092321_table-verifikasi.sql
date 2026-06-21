CREATE TABLE public.verifikasi (
  id              UUID         PRIMARY KEY DEFAULT gen_random_uuid(),
  pemilik_id      UUID         NOT NULL REFERENCES public.pemilik_usaha(id),
  kurator_id      UUID         REFERENCES public.users(id),
  tipe            TEXT         NOT NULL DEFAULT 'pengrajin'
                  CHECK (tipe IN ('pengrajin', 'produk')),
  status          TEXT         NOT NULL DEFAULT 'menunggu'
                  CHECK (status IN ('menunggu', 'disetujui', 'ditolak', 'revisi')),
  catatan         TEXT,
  checklist       JSONB        DEFAULT '{}',
  verified_at     TIMESTAMPTZ,
  created_at      TIMESTAMPTZ  DEFAULT now()
);