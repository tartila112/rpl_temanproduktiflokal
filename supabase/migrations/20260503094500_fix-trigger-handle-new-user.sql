-- Fix handle_new_user trigger with correct JSONB extraction syntax
-- The original migration had invalid >>> operator

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
DROP FUNCTION IF EXISTS public.handle_new_user();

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

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE PROCEDURE public.handle_new_user();

ALTER FUNCTION public.handle_new_user() SET search_path = public;