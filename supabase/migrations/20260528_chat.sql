-- ═══════════════════════════════════════════════════════════════
-- CHAT SYSTEM — Run in Supabase Studio → SQL Editor
-- ═══════════════════════════════════════════════════════════════

-- 1. Tabel chat_rooms (satu room per buyer-seller pair)
CREATE TABLE IF NOT EXISTS public.chat_rooms (
  id          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  buyer_id    UUID        NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  seller_id   UUID        NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  produk_id   UUID        REFERENCES public.produk(id) ON DELETE SET NULL,
  last_msg    TEXT,
  last_msg_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT uq_chat_room UNIQUE (buyer_id, seller_id)
);

CREATE INDEX IF NOT EXISTS idx_chat_rooms_buyer  ON public.chat_rooms(buyer_id);
CREATE INDEX IF NOT EXISTS idx_chat_rooms_seller ON public.chat_rooms(seller_id);
CREATE INDEX IF NOT EXISTS idx_chat_rooms_time   ON public.chat_rooms(last_msg_at DESC);

-- 2. Tabel chat_messages
CREATE TABLE IF NOT EXISTS public.chat_messages (
  id          UUID        PRIMARY KEY DEFAULT gen_random_uuid(),
  room_id     UUID        NOT NULL REFERENCES public.chat_rooms(id) ON DELETE CASCADE,
  sender_id   UUID        NOT NULL REFERENCES public.users(id) ON DELETE CASCADE,
  content     TEXT,
  foto_url    TEXT,
  is_read     BOOLEAN     NOT NULL DEFAULT false,
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT chk_msg_not_empty CHECK (content IS NOT NULL OR foto_url IS NOT NULL)
);

CREATE INDEX IF NOT EXISTS idx_chat_msgs_room ON public.chat_messages(room_id, created_at ASC);
CREATE INDEX IF NOT EXISTS idx_chat_msgs_unread ON public.chat_messages(room_id, sender_id, is_read);

-- 3. RLS — chat_rooms
ALTER TABLE public.chat_rooms ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "chat_room_select" ON public.chat_rooms;
CREATE POLICY "chat_room_select" ON public.chat_rooms
  FOR SELECT USING (auth.uid() = buyer_id OR auth.uid() = seller_id);

DROP POLICY IF EXISTS "chat_room_insert" ON public.chat_rooms;
CREATE POLICY "chat_room_insert" ON public.chat_rooms
  FOR INSERT WITH CHECK (auth.uid() = buyer_id);

DROP POLICY IF EXISTS "chat_room_update" ON public.chat_rooms;
CREATE POLICY "chat_room_update" ON public.chat_rooms
  FOR UPDATE USING (auth.uid() = buyer_id OR auth.uid() = seller_id);

-- 4. RLS — chat_messages
ALTER TABLE public.chat_messages ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "chat_msg_select" ON public.chat_messages;
CREATE POLICY "chat_msg_select" ON public.chat_messages
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.chat_rooms r WHERE r.id = room_id
      AND (r.buyer_id = auth.uid() OR r.seller_id = auth.uid())
    )
  );

DROP POLICY IF EXISTS "chat_msg_insert" ON public.chat_messages;
CREATE POLICY "chat_msg_insert" ON public.chat_messages
  FOR INSERT WITH CHECK (
    auth.uid() = sender_id AND
    EXISTS (
      SELECT 1 FROM public.chat_rooms r WHERE r.id = room_id
      AND (r.buyer_id = auth.uid() OR r.seller_id = auth.uid())
    )
  );

DROP POLICY IF EXISTS "chat_msg_update" ON public.chat_messages;
CREATE POLICY "chat_msg_update" ON public.chat_messages
  FOR UPDATE USING (
    auth.uid() != sender_id AND
    EXISTS (
      SELECT 1 FROM public.chat_rooms r WHERE r.id = room_id
      AND (r.buyer_id = auth.uid() OR r.seller_id = auth.uid())
    )
  );

-- 5. GRANT permissions
GRANT SELECT, INSERT, UPDATE ON public.chat_rooms    TO authenticated;
GRANT SELECT, INSERT, UPDATE ON public.chat_messages TO authenticated;

-- 6. Storage bucket for chat photos
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
  VALUES ('chat-foto', 'chat-foto', true, 5242880, ARRAY['image/jpeg','image/png','image/webp'])
  ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "chat_foto_select" ON storage.objects;
CREATE POLICY "chat_foto_select" ON storage.objects
  FOR SELECT USING (bucket_id = 'chat-foto');

DROP POLICY IF EXISTS "chat_foto_insert" ON storage.objects;
CREATE POLICY "chat_foto_insert" ON storage.objects
  FOR INSERT WITH CHECK (bucket_id = 'chat-foto' AND auth.role() = 'authenticated');

-- 7. Enable Realtime for chat_messages (allows StreamBuilder to work)
ALTER PUBLICATION supabase_realtime ADD TABLE public.chat_messages;
ALTER PUBLICATION supabase_realtime ADD TABLE public.chat_rooms;
