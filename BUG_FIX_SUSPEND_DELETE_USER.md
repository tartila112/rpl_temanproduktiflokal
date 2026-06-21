# 🐛 Bug Fix: Suspend/Delete User Error

## ❌ Masalah yang Terjadi

Saat mencoba suspend atau delete user, error muncul:

```
PATCH https://...../rest/v1/users?id=eq.xxxxx 400 (Bad Request)

PostgrestException: Could not find the 'is_active' column of 'users' in the schema cache
Code: PGRST204
```

## 🔍 Root Cause

Kolom di tabel `users` database adalah `aktif` (BOOLEAN), bukan `is_active`.

**Schema asli di database:**
```sql
CREATE TABLE public.users (
  id          UUID         PRIMARY KEY,
  nama        TEXT         NOT NULL,
  email       TEXT         NOT NULL UNIQUE,
  no_telepon  TEXT,
  role        TEXT         NOT NULL DEFAULT 'pembeli',
  foto_url    TEXT,
  fcm_token   TEXT,
  bahasa      TEXT         DEFAULT 'id',
  mata_uang   TEXT         DEFAULT 'IDR',
  aktif       BOOLEAN      DEFAULT true,    ← Ini kolom yang sebenarnya!
  created_at  TIMESTAMPTZ  DEFAULT now(),
  updated_at  TIMESTAMPTZ  DEFAULT now()
);
```

**Kode sebelumnya menggunakan:**
```dart
'is_active': isActive  ← WRONG! Kolom tidak ada
```

## ✅ Solusi yang Diimplementasikan

### 1. **Update government_service.dart**
- Method `updateUserStatus()` → ganti `is_active` ke `aktif`
- Method `getCountUsersByRoleAndStatus()` → ganti `.eq('is_active', ...)` ke `.eq('aktif', ...)`

### 2. **Update user_management_page.dart**
- `_buildUserRow()` → ganti `user['is_active']` ke `user['aktif']`
- User detail dialog → ganti reference ke `aktif`
- Status filter logic → ganti reference ke `aktif`

### 3. **Perubahan File:**

**lib/features/pemerintah/services/government_service.dart:**
```dart
// SEBELUM:
.update({
  'is_active': isActive,  ❌
  'updated_at': DateTime.now().toIso8601String(),
})

// SESUDAH:
.update({
  'aktif': isActive,      ✅
  'updated_at': DateTime.now().toIso8601String(),
})
```

**lib/features/pemerintah/pages/user_management_page.dart:**
```dart
// SEBELUM:
final isActive = user['is_active'] ?? true;           ❌
(u['is_active'] ?? true) == isActive                  ❌
.eq('is_active', true)                                ❌

// SESUDAH:
final isActive = user['aktif'] ?? true;               ✅
(u['aktif'] ?? true) == isActive                      ✅
.eq('aktif', true)                                    ✅
```

## 🧪 Testing

Setelah fix, coba langkah berikut:

1. **Suspend User:**
   - Buka Manajemen User
   - Klik tombol "Suspend" pada user
   - Konfirmasi dialog
   - ✅ User harus ter-suspend tanpa error

2. **Aktifkan User:**
   - Tombol "Aktifkan" harus muncul
   - Klik dan konfirmasi
   - ✅ User harus ter-activate kembali

3. **Delete User:**
   - Klik tombol "Hapus"
   - Ketik nama user
   - Konfirmasi dengan "Hapus Permanen"
   - ✅ User harus ter-delete tanpa error

## 📝 Catatan Tambahan

### Migration File yang Belum Dijalankan
File `supabase/migration_address_columns.sql` mencoba menambah kolom `is_active`:

```sql
IF NOT EXISTS (SELECT 1 FROM information_schema.columns 
               WHERE table_name = 'users' AND column_name = 'is_active') THEN
  ALTER TABLE users ADD COLUMN is_active BOOLEAN DEFAULT true;
END IF;
```

**Status:** Migration ini belum dijalankan atau tidak diperlukan karena sudah ada kolom `aktif`.

### Opsi di Masa Depan
Jika ingin standardisasi nama kolom ke `is_active`:
1. Run migration untuk tambah kolom `is_active`
2. Copy data: `UPDATE users SET is_active = aktif`
3. Update semua reference di code ke `is_active`
4. Drop kolom `aktif` (opsional, tapi bisa bikin confusion)

Untuk saat ini, gunakan kolom `aktif` yang sudah ada di database.

## 🚀 Status

✅ **FIXED** - Suspend dan Delete user sekarang berfungsi normal

---

**Fixed:** May 18, 2026
**Files Changed:** 
- lib/features/pemerintah/services/government_service.dart
- lib/features/pemerintah/pages/user_management_page.dart
