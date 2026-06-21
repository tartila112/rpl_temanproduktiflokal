-- ═══════════════════════════════════════════════════════
-- MIGRATION: Add structured address columns to pemilik_usaha
-- Run this in Supabase SQL Editor
-- ═══════════════════════════════════════════════════════

-- Add structured address columns (safe: IF NOT EXISTS)
DO $$
BEGIN
  -- Provinsi
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                 WHERE table_name = 'pemilik_usaha' AND column_name = 'provinsi') THEN
    ALTER TABLE pemilik_usaha ADD COLUMN provinsi TEXT;
  END IF;

  -- Kota/Kabupaten
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                 WHERE table_name = 'pemilik_usaha' AND column_name = 'kota_kabupaten') THEN
    ALTER TABLE pemilik_usaha ADD COLUMN kota_kabupaten TEXT;
  END IF;

  -- Kelurahan
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                 WHERE table_name = 'pemilik_usaha' AND column_name = 'kelurahan') THEN
    ALTER TABLE pemilik_usaha ADD COLUMN kelurahan TEXT;
  END IF;

  -- Kode Pos
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                 WHERE table_name = 'pemilik_usaha' AND column_name = 'kode_pos') THEN
    ALTER TABLE pemilik_usaha ADD COLUMN kode_pos TEXT;
  END IF;

  -- Latitude (if not exists)
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                 WHERE table_name = 'pemilik_usaha' AND column_name = 'latitude') THEN
    ALTER TABLE pemilik_usaha ADD COLUMN latitude DOUBLE PRECISION;
  END IF;

  -- Longitude (if not exists)
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                 WHERE table_name = 'pemilik_usaha' AND column_name = 'longitude') THEN
    ALTER TABLE pemilik_usaha ADD COLUMN longitude DOUBLE PRECISION;
  END IF;

  -- Alamat (full address, if not exists)
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                 WHERE table_name = 'pemilik_usaha' AND column_name = 'alamat') THEN
    ALTER TABLE pemilik_usaha ADD COLUMN alamat TEXT;
  END IF;

  -- is_active on users table (if not exists)
  IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
                 WHERE table_name = 'users' AND column_name = 'is_active') THEN
    ALTER TABLE users ADD COLUMN is_active BOOLEAN DEFAULT true;
  END IF;
END $$;

-- Enable Realtime for relevant tables
ALTER PUBLICATION supabase_realtime ADD TABLE users;
ALTER PUBLICATION supabase_realtime ADD TABLE pemilik_usaha;
