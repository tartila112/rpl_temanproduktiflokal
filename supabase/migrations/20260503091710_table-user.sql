CREATE TABLE public.users (
  id          UUID         PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  nama        TEXT         NOT NULL,
  email       TEXT         NOT NULL UNIQUE,
  no_telepon  TEXT,
  role        TEXT         NOT NULL DEFAULT 'pembeli'
              CHECK (role IN ('pembeli', 'pengrajin', 'pemerintah', 'kurator')),
  foto_url    TEXT,
  fcm_token   TEXT,                -- untuk push notification
  bahasa      TEXT         DEFAULT 'id',
  mata_uang   TEXT         DEFAULT 'IDR',
  aktif       BOOLEAN      DEFAULT true,
  created_at  TIMESTAMPTZ  DEFAULT now(),
  updated_at  TIMESTAMPTZ  DEFAULT now()
);

-- Auto-create user record saat register
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
DECLARE
  v_nama TEXT;
  v_role TEXT;
  v_phone TEXT;
BEGIN
  v_nama := COALESCE(NEW.raw_user_meta_data->>'nama', NEW.email);
  v_role := COALESCE(NEW.raw_user_meta_data->>'role', 'pembeli');
  v_phone := NULLIF(TRIM(COALESCE(NEW.raw_user_meta_data->>'no_telepon', '')), '');
  
  INSERT INTO public.users (id, nama, email, role, no_telepon)
  VALUES (NEW.id, v_nama, NEW.email, v_role, v_phone);
  RETURN NEW;
EXCEPTION WHEN OTHERS THEN
  RAISE LOG 'handle_new_user error: %', SQLERRM;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();
