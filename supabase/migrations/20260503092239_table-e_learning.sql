CREATE TABLE IF NOT EXISTS public.e_learning (
  id           UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  judul        TEXT        NOT NULL,
  deskripsi    TEXT,
  tipe_konten  TEXT        NOT NULL
               CHECK (tipe_konten IN ('video_youtube','video_upload','artikel','pdf','gambar','video')),
  url_konten   TEXT,
  konten_teks  TEXT,
  durasi_menit INTEGER,
  kategori     TEXT,
  thumbnail_url TEXT,
  urutan       INTEGER     DEFAULT 0,
  arsip        BOOLEAN     DEFAULT false,
  aktif        BOOLEAN     DEFAULT true,
  created_by   UUID        REFERENCES public.users(id),
  created_at   TIMESTAMPTZ DEFAULT now(),
  updated_at   TIMESTAMPTZ DEFAULT now()
);
