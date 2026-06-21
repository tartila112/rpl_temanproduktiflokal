# 🐛 Bug Fix: Auth Identities provider_id NOT NULL Constraint

## ❌ Error yang Terjadi

Saat menjalankan migration di Supabase, muncul error:

```sql
ERROR: 23502: null value in column "provider_id" of relation "identities" 
violates not-null constraint
DETAIL: Failing row contains (null, d6be5e7e-399a-4f51-b841-5dfd3581c7e9, 
{"sub": "d6be5e7e-399a-4f51-b841-5dfd3581c7e9", "email": "admin.pemda@sipedan.go.id"}, 
email, 2026-05-18 09:09:35.343805+00, ...)
```

## 🔍 Root Cause

Di migration file `20260518_fix_pemerintah_rls.sql`, ada INSERT ke `auth.identities` yang **tidak menyertakan kolom `provider_id`**:

```sql
-- ❌ SEBELUM (SALAH):
INSERT INTO auth.identities (
  id,
  user_id,
  identity_data,
  provider,
  last_sign_in_at,
  created_at,
  updated_at
)
VALUES (...)
-- ⚠️  MISSING: provider_id column!
```

Tabel `auth.identities` di Supabase punya constraint:
```sql
provider_id NOT NULL
```

Jadi setiap row HARUS punya value untuk `provider_id`, tidak boleh NULL.

## ✅ Solusi

Tambahkan kolom `provider_id` ke INSERT statement:

```sql
-- ✅ SESUDAH (BENAR):
INSERT INTO auth.identities (
  id,
  user_id,
  identity_data,
  provider,
  provider_id,              ← TAMBAH INI!
  last_sign_in_at,
  created_at,
  updated_at
)
SELECT
  'd6be5e7e-399a-4f51-b841-5dfd3581c7e9',
  'd6be5e7e-399a-4f51-b841-5dfd3581c7e9',
  json_build_object('sub', 'd6be5e7e-399a-4f51-b841-5dfd3581c7e9', 
                    'email', 'admin.pemda@sipedan.go.id'),
  'email',
  'admin.pemda@sipedan.go.id',  ← SET NILAI INI (email user)
  now(),
  now(),
  now()
WHERE NOT EXISTS (
  SELECT 1 FROM auth.identities WHERE user_id = 'd6be5e7e-399a-4f51-b841-5dfd3581c7e9'
);
```

## 📋 Perubahan

**File yang diubah:**
- `supabase/migrations/20260518_fix_pemerintah_rls.sql` (line 216-236)

**Apa yang ditambah:**
- Kolom `provider_id` di INSERT statement
- Value: `'admin.pemda@sipedan.go.id'` (email user sebagai provider_id)

## 🧪 Langkah Selanjutnya

### Opsi 1: Jika Migration Belum Dijalankan
1. Tidak perlu apapun, migration sudah ter-fix
2. Cukup jalankan migration melalui Supabase dashboard
3. Done! ✅

### Opsi 2: Jika Migration Sudah Dijalankan (gagal)
1. **Manual cleanup** di Supabase SQL Editor:
   ```sql
   -- Hapus row identities yang gagal
   DELETE FROM auth.identities 
   WHERE user_id = 'd6be5e7e-399a-4f51-b841-5dfd3581c7e9';
   
   -- Hapus row auth.users
   DELETE FROM auth.users 
   WHERE email = 'admin.pemda@sipedan.go.id';
   
   -- Hapus row public.users
   DELETE FROM public.users 
   WHERE email = 'admin.pemda@sipedan.go.id';
   ```

2. **Jalankan migration ulang** (dengan fix yang sudah diterapkan)

3. **Verifikasi:**
   ```sql
   -- Cek auth.identities
   SELECT * FROM auth.identities 
   WHERE user_id = 'd6be5e7e-399a-4f51-b841-5dfd3581c7e9';
   
   -- Harus menampilkan row dengan provider_id = 'admin.pemda@sipedan.go.id'
   ```

## 📝 Catatan Teknis

### Provider ID di Supabase

Untuk setiap provider authentication, `provider_id` harus di-set dengan value yang unik untuk user itu dengan provider tersebut:

| Provider | provider_id Value |
|----------|------------------|
| email | Email address (contoh: `admin.pemda@sipedan.go.id`) |
| google | Google user ID (sub claim dari Google token) |
| github | GitHub username atau user ID |
| keycloak | Keycloak user ID |

Untuk **email provider**, gunakan email address sebagai `provider_id`.

### Schema auth.identities

```sql
CREATE TABLE auth.identities (
  id UUID PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  identity_data JSONB,
  provider TEXT NOT NULL,
  provider_id TEXT NOT NULL,  ← NOT NULL CONSTRAINT
  last_sign_in_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ,
  updated_at TIMESTAMPTZ,
  UNIQUE(provider, provider_id)
);
```

## 🚀 Status

✅ **FIXED** - Migration file sudah di-update dengan kolom `provider_id`

---

**Fixed:** May 18, 2026  
**File:** supabase/migrations/20260518_fix_pemerintah_rls.sql  
**Issue:** Missing provider_id column in INSERT to auth.identities
