-- ═══════════════════════════════════════════════════════════════
-- DEMO ACCOUNTS UNTUK PRESENTASI
-- Berisi akun Pemerintah per wilayah + data pengrajin contoh
-- Semua password: password123
-- ═══════════════════════════════════════════════════════════════

-- ─────────────────────────────────────────────────────────────
-- BAGIAN 1: AKUN PEMERINTAH PER KABUPATEN & PROVINSI
-- Gunakan IF NOT EXISTS agar tidak error saat dijalankan ulang
-- ─────────────────────────────────────────────────────────────

DO $$
DECLARE
  uid_wajo    uuid := 'd6be5e7e-399a-4f51-b841-5dfd3581c7e9';
  uid_bone    uuid;
  uid_gowa    uuid;
  uid_soppeng uuid;
  uid_sulsel  uuid;
BEGIN

  -- ── 0. Pastikan wilayah Wajo (akun lama) terisi ─────────────
  UPDATE public.users
  SET provinsi = 'Sulawesi Selatan', kabupaten = 'Wajo'
  WHERE id = uid_wajo AND role = 'pemerintah';

  -- ── 1. Bone ──────────────────────────────────────────────────
  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE email = 'admin.bone@sipedan.go.id') THEN
    uid_bone := gen_random_uuid();
    INSERT INTO auth.users (
      id, email, encrypted_password, email_confirmed_at,
      raw_user_meta_data, role, aud, created_at, updated_at
    ) VALUES (
      uid_bone,
      'admin.bone@sipedan.go.id',
      crypt('password123', gen_salt('bf')),
      now(),
      '{"nama": "Admin Pemerintah Bone", "role": "pemerintah"}'::jsonb,
      'authenticated', 'authenticated', now(), now()
    );
  END IF;
  UPDATE public.users
  SET provinsi = 'Sulawesi Selatan', kabupaten = 'Bone'
  WHERE email = 'admin.bone@sipedan.go.id';

  -- ── 2. Gowa ──────────────────────────────────────────────────
  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE email = 'admin.gowa@sipedan.go.id') THEN
    uid_gowa := gen_random_uuid();
    INSERT INTO auth.users (
      id, email, encrypted_password, email_confirmed_at,
      raw_user_meta_data, role, aud, created_at, updated_at
    ) VALUES (
      uid_gowa,
      'admin.gowa@sipedan.go.id',
      crypt('password123', gen_salt('bf')),
      now(),
      '{"nama": "Admin Pemerintah Gowa", "role": "pemerintah"}'::jsonb,
      'authenticated', 'authenticated', now(), now()
    );
  END IF;
  UPDATE public.users
  SET provinsi = 'Sulawesi Selatan', kabupaten = 'Gowa'
  WHERE email = 'admin.gowa@sipedan.go.id';

  -- ── 3. Soppeng ───────────────────────────────────────────────
  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE email = 'admin.soppeng@sipedan.go.id') THEN
    uid_soppeng := gen_random_uuid();
    INSERT INTO auth.users (
      id, email, encrypted_password, email_confirmed_at,
      raw_user_meta_data, role, aud, created_at, updated_at
    ) VALUES (
      uid_soppeng,
      'admin.soppeng@sipedan.go.id',
      crypt('password123', gen_salt('bf')),
      now(),
      '{"nama": "Admin Pemerintah Soppeng", "role": "pemerintah"}'::jsonb,
      'authenticated', 'authenticated', now(), now()
    );
  END IF;
  UPDATE public.users
  SET provinsi = 'Sulawesi Selatan', kabupaten = 'Soppeng'
  WHERE email = 'admin.soppeng@sipedan.go.id';

  -- ── 4. Sulawesi Selatan (Admin Provinsi, kabupaten NULL) ─────
  -- kabupaten NULL = super admin provinsi, lihat semua kabupaten
  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE email = 'admin.sulsel@sipedan.go.id') THEN
    uid_sulsel := gen_random_uuid();
    INSERT INTO auth.users (
      id, email, encrypted_password, email_confirmed_at,
      raw_user_meta_data, role, aud, created_at, updated_at
    ) VALUES (
      uid_sulsel,
      'admin.sulsel@sipedan.go.id',
      crypt('password123', gen_salt('bf')),
      now(),
      '{"nama": "Admin Provinsi Sulawesi Selatan", "role": "pemerintah"}'::jsonb,
      'authenticated', 'authenticated', now(), now()
    );
  END IF;
  UPDATE public.users
  SET provinsi = 'Sulawesi Selatan', kabupaten = NULL
  WHERE email = 'admin.sulsel@sipedan.go.id';

END $$;


-- ─────────────────────────────────────────────────────────────
-- BAGIAN 2: PENGRAJIN CONTOH PER WILAYAH
-- ─────────────────────────────────────────────────────────────

DO $$
DECLARE
  uid_p1 uuid; uid_p2 uuid; uid_p3 uuid; uid_p4 uuid;
  pem_bone1 uuid; pem_bone2 uuid; pem_gowa1 uuid; pem_soppeng1 uuid;
BEGIN

  -- ── Pengrajin 1 Bone: Tenun Sutera ──────────────────────────
  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE email = 'pengrajin.bone1@demo.id') THEN
    uid_p1 := gen_random_uuid();
    INSERT INTO auth.users (
      id, email, encrypted_password, email_confirmed_at,
      raw_user_meta_data, role, aud, created_at, updated_at
    ) VALUES (
      uid_p1, 'pengrajin.bone1@demo.id',
      crypt('password123', gen_salt('bf')), now(),
      '{"nama": "Hj. Rahmawati", "role": "pengrajin"}'::jsonb,
      'authenticated', 'authenticated', now(), now()
    );
  END IF;

  pem_bone1 := gen_random_uuid();
  INSERT INTO public.pemilik_usaha (
    id, user_id, nama_usaha, nomor_ktp, jenis_kerajinan,
    alamat_usaha, kecamatan, kabupaten, provinsi,
    status_verivikasi, export_ready, latitude, longitude
  )
  SELECT pem_bone1, id, 'Tenun Sutera Bone Asri', '7302010101800001',
    'Tenun Sutera', 'Jl. Poros Bone Km 3, Watampone',
    'Tanete Riattang', 'Bone', 'Sulawesi Selatan',
    'terverifikasi', true, -4.5394, 120.3293
  FROM public.users WHERE email = 'pengrajin.bone1@demo.id'
  ON CONFLICT (user_id) DO NOTHING;

  -- ── Pengrajin 2 Bone: Kerajinan Perak ──────────────────────
  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE email = 'pengrajin.bone2@demo.id') THEN
    uid_p2 := gen_random_uuid();
    INSERT INTO auth.users (
      id, email, encrypted_password, email_confirmed_at,
      raw_user_meta_data, role, aud, created_at, updated_at
    ) VALUES (
      uid_p2, 'pengrajin.bone2@demo.id',
      crypt('password123', gen_salt('bf')), now(),
      '{"nama": "Bapak Sudirman", "role": "pengrajin"}'::jsonb,
      'authenticated', 'authenticated', now(), now()
    );
  END IF;

  pem_bone2 := gen_random_uuid();
  INSERT INTO public.pemilik_usaha (
    id, user_id, nama_usaha, nomor_ktp, jenis_kerajinan,
    alamat_usaha, kecamatan, kabupaten, provinsi,
    status_verivikasi, export_ready, latitude, longitude
  )
  SELECT pem_bone2, id, 'Kerajinan Perak Celebes', '7302010201800002',
    'Kerajinan Perak', 'Jl. Sungai Cenrana No. 12, Watampone',
    'Tanete Riattang Barat', 'Bone', 'Sulawesi Selatan',
    'terverifikasi', false, -4.5519, 120.3287
  FROM public.users WHERE email = 'pengrajin.bone2@demo.id'
  ON CONFLICT (user_id) DO NOTHING;

  -- ── Pengrajin Gowa: Baju Adat Bodo ─────────────────────────
  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE email = 'pengrajin.gowa1@demo.id') THEN
    uid_p3 := gen_random_uuid();
    INSERT INTO auth.users (
      id, email, encrypted_password, email_confirmed_at,
      raw_user_meta_data, role, aud, created_at, updated_at
    ) VALUES (
      uid_p3, 'pengrajin.gowa1@demo.id',
      crypt('password123', gen_salt('bf')), now(),
      '{"nama": "Andi Nurhayati", "role": "pengrajin"}'::jsonb,
      'authenticated', 'authenticated', now(), now()
    );
  END IF;

  pem_gowa1 := gen_random_uuid();
  INSERT INTO public.pemilik_usaha (
    id, user_id, nama_usaha, nomor_ktp, jenis_kerajinan,
    alamat_usaha, kecamatan, kabupaten, provinsi,
    status_verivikasi, export_ready, latitude, longitude
  )
  SELECT pem_gowa1, id, 'Baju Bodo Gowa Heritage', '7306010101850001',
    'Pakaian Adat', 'Jl. Syekh Yusuf No. 5, Sungguminasa',
    'Somba Opu', 'Gowa', 'Sulawesi Selatan',
    'terverifikasi', true, -5.1882, 119.4549
  FROM public.users WHERE email = 'pengrajin.gowa1@demo.id'
  ON CONFLICT (user_id) DO NOTHING;

  -- ── Pengrajin Soppeng: Kerajinan Bambu ─────────────────────
  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE email = 'pengrajin.soppeng1@demo.id') THEN
    uid_p4 := gen_random_uuid();
    INSERT INTO auth.users (
      id, email, encrypted_password, email_confirmed_at,
      raw_user_meta_data, role, aud, created_at, updated_at
    ) VALUES (
      uid_p4, 'pengrajin.soppeng1@demo.id',
      crypt('password123', gen_salt('bf')), now(),
      '{"nama": "Ibu Hasnawati", "role": "pengrajin"}'::jsonb,
      'authenticated', 'authenticated', now(), now()
    );
  END IF;

  pem_soppeng1 := gen_random_uuid();
  INSERT INTO public.pemilik_usaha (
    id, user_id, nama_usaha, nomor_ktp, jenis_kerajinan,
    alamat_usaha, kecamatan, kabupaten, provinsi,
    status_verivikasi, export_ready, latitude, longitude
  )
  SELECT pem_soppeng1, id, 'Kerajinan Bambu Soppeng', '7308010101900001',
    'Kerajinan Bambu', 'Jl. Kemakmuran Raya No. 3, Watansoppeng',
    'Lalabata', 'Soppeng', 'Sulawesi Selatan',
    'terverifikasi', false, -4.3481, 119.8887
  FROM public.users WHERE email = 'pengrajin.soppeng1@demo.id'
  ON CONFLICT (user_id) DO NOTHING;

END $$;


-- ─────────────────────────────────────────────────────────────
-- BAGIAN 3: PRODUK CONTOH PER PENGRAJIN
-- ─────────────────────────────────────────────────────────────

INSERT INTO public.produk (
  id, pemilik_id, nama_produk, deskripsi, harga, stok,
  kategori, status, export_ready
)
SELECT
  gen_random_uuid(),
  pu.id,
  src.nama,
  src.deskripsi,
  src.harga::numeric,
  src.stok::integer,
  src.kategori,
  'aktif',
  src.export_ready::boolean
FROM (VALUES
  ('pengrajin.bone1@demo.id',  'Kain Sutera Bone Premium',   'Kain sutera murni hasil tenunan tangan pengrajin Bone, motif khas Bugis.',    '450000','20','Tekstil & Kain',  'true'),
  ('pengrajin.bone1@demo.id',  'Selendang Sutera Bordir',    'Selendang sutera dengan bordir motif bunga khas Sulawesi Selatan.',           '225000','15','Tekstil & Kain',  'false'),
  ('pengrajin.bone2@demo.id',  'Cincin Perak Ukir Bugis',    'Cincin perak 925 dengan ukiran motif sureq Bugis, handmade.',                '185000','30','Perhiasan',        'true'),
  ('pengrajin.bone2@demo.id',  'Gelang Perak Khas Bone',     'Gelang perak dengan motif Lontaraq tradisional, tahan lama.',                 '95000', '25','Perhiasan',        'false'),
  ('pengrajin.gowa1@demo.id',  'Baju Bodo Sutera Asli',      'Baju Bodo tradisional berbahan sutera, tersedia berbagai warna adat.',       '380000','10','Pakaian Adat',     'true'),
  ('pengrajin.gowa1@demo.id',  'Baju Bodo Anak Motif Khas',  'Baju Bodo anak-anak motif tradisional Gowa, cocok untuk upacara adat.',      '145000','18','Pakaian Adat',     'false'),
  ('pengrajin.soppeng1@demo.id','Keranjang Bambu Premium',   'Keranjang anyaman bambu khas Soppeng, kuat dan ramah lingkungan.',            '65000', '40','Kerajinan Bambu',  'false'),
  ('pengrajin.soppeng1@demo.id','Tikar Bambu Motif Etnik',   'Tikar bambu anyaman tangan dengan motif etnik Bugis, cocok untuk dekorasi.', '125000','22','Kerajinan Bambu',  'false')
) AS src(email, nama, deskripsi, harga, stok, kategori, export_ready)
JOIN public.users         u  ON u.email    = src.email
JOIN public.pemilik_usaha pu ON pu.user_id = u.id
WHERE NOT EXISTS (
  SELECT 1 FROM public.produk p
  WHERE p.pemilik_id = pu.id AND p.nama_produk = src.nama
);


-- ─────────────────────────────────────────────────────────────
-- VERIFIKASI HASIL — jalankan setelah semua selesai
-- ─────────────────────────────────────────────────────────────

SELECT
  u.email,
  u.nama,
  u.role,
  COALESCE(u.provinsi, '-') AS provinsi,
  COALESCE(u.kabupaten, '(semua kabupaten)') AS kabupaten,
  CASE
    WHEN u.role = 'pemerintah' AND u.kabupaten IS NULL THEN 'Admin Provinsi - lihat semua'
    WHEN u.role = 'pemerintah'                         THEN 'Admin Kabupaten'
    WHEN u.role = 'pengrajin'                          THEN 'Pengrajin'
    ELSE u.role
  END AS keterangan
FROM public.users u
WHERE u.email LIKE '%@sipedan.go.id'
   OR u.email LIKE '%@demo.id'
ORDER BY u.role DESC, u.kabupaten NULLS LAST, u.email;
