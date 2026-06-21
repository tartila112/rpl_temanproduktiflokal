-- Expand e_learning table untuk mendukung lebih banyak tipe konten dan fitur
-- Hapus constraint lama, ganti dengan tipe yang lebih lengkap
ALTER TABLE public.e_learning
  DROP CONSTRAINT IF EXISTS e_learning_tipe_konten_check;

ALTER TABLE public.e_learning
  ADD CONSTRAINT e_learning_tipe_konten_check
  CHECK (tipe_konten IN ('video_youtube', 'video_upload', 'artikel', 'pdf', 'gambar', 'video'));

-- Kolom tambahan
ALTER TABLE public.e_learning
  ADD COLUMN IF NOT EXISTS thumbnail_url  TEXT,
  ADD COLUMN IF NOT EXISTS urutan         INTEGER      DEFAULT 0,
  ADD COLUMN IF NOT EXISTS arsip          BOOLEAN      DEFAULT false,
  ADD COLUMN IF NOT EXISTS konten_teks    TEXT,
  ADD COLUMN IF NOT EXISTS updated_at     TIMESTAMPTZ  DEFAULT now();

-- Update nilai lama 'artikel' → 'artikel' sudah valid, 'video' → 'video' juga valid
-- Tidak perlu migrasi data karena constraint baru masih include 'video' dan 'artikel'

-- Tabel tracking akses pengrajin ke materi e-learning
CREATE TABLE IF NOT EXISTS public.e_learning_progress (
  id            UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       UUID        NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  materi_id     UUID        NOT NULL REFERENCES public.e_learning(id) ON DELETE CASCADE,
  selesai       BOOLEAN     DEFAULT false,
  last_accessed TIMESTAMPTZ DEFAULT now(),
  UNIQUE(user_id, materi_id)
);

-- RLS e_learning: semua authenticated bisa baca yang aktif; pemerintah bisa kelola semua
ALTER TABLE public.e_learning ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "e_learning_read_active" ON public.e_learning;
CREATE POLICY "e_learning_read_active" ON public.e_learning
  FOR SELECT USING (aktif = true AND (arsip IS NULL OR arsip = false));

DROP POLICY IF EXISTS "e_learning_pemerintah_manage" ON public.e_learning;
CREATE POLICY "e_learning_pemerintah_manage" ON public.e_learning
  FOR ALL TO authenticated
  USING (
    EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.role = 'pemerintah')
  )
  WITH CHECK (
    EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.role = 'pemerintah')
  );

-- RLS e_learning_progress: user hanya bisa akses milik sendiri
ALTER TABLE public.e_learning_progress ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "progress_own_user" ON public.e_learning_progress;
CREATE POLICY "progress_own_user" ON public.e_learning_progress
  FOR ALL TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS "progress_pemerintah_read" ON public.e_learning_progress;
CREATE POLICY "progress_pemerintah_read" ON public.e_learning_progress
  FOR SELECT TO authenticated
  USING (
    EXISTS (SELECT 1 FROM public.users u WHERE u.id = auth.uid() AND u.role = 'pemerintah')
  );
