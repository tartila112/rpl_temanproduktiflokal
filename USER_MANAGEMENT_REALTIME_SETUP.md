# Dashboard Pemerintah - User Management Real-Time Sync

## 📋 Ringkasan Perubahan

Dashboard pemerintah untuk manajemen user telah diperbaharui untuk sinkronisasi **real-time dengan database**. Setiap perubahan data user di database akan langsung terlihat di dashboard tanpa perlu refresh.

---

## ✅ Fitur yang Diimplementasikan

### 1. **Tab Interaktif untuk Setiap Role**
- ✅ **Pengrajin** - Tab untuk melihat semua user dengan role pengrajin
- ✅ **Pembeli** - Tab untuk melihat semua user dengan role pembeli  
- ✅ **Tim Kurator** - Tab untuk melihat semua user dengan role kurator
- ✅ **Admin Pemda** - Tab untuk melihat semua user dengan role admin

**Fitur:**
- Klik tab untuk beralih antar role
- Live counter menampilkan jumlah user per role langsung dari database
- Data real-time update saat ada perubahan di database

### 2. **Filter dan Search**
- 🔍 **Search** - Cari user berdasarkan nama atau email
- 📊 **Status Filter** - Filter berdasarkan:
  - Semua Status (menampilkan semua)
  - Aktif (is_active = true)
  - Nonaktif (is_active = false)
- 🌍 **Kecamatan Filter** - Filter berdasarkan distrik (ready untuk implementasi)
- 🔄 **Reset Filter** - Tombol untuk menghapus semua filter

### 3. **Tabel User dengan Data Real-Time**

Kolom yang ditampilkan:
| Kolom | Deskripsi |
|-------|-----------|
| Nama | Nama user dengan avatar inisial |
| Email | Email user |
| Kecamatan | Distrik/kecamatan |
| Status | Aktif/Nonaktif (badge dengan warna) |
| Terdaftar | Tanggal registrasi (format: DD/MM/YYYY) |
| Aksi | Detail, Edit, Suspend/Aktifkan |

### 4. **Real-Time Streaming**
- ✅ Stream dari Supabase untuk setiap role
- ✅ Automatic update saat ada perubahan di tabel `users`
- ✅ Error handling dan fallback jika koneksi gagal
- ✅ Efficient filtering by role

---

## 🔧 Implementasi Teknis

### File yang Diubah:

#### 1. `lib/features/pemerintah/services/government_service.dart`

**Method Baru:**
```dart
// Fetch users berdasarkan role
Future<List<Map<String, dynamic>>> getPenggunaByRole(
  String role, 
  {int limit = 50}
)

// Get count active/inactive per role
Future<Map<String, int>> getCountUsersByRoleAndStatus(String role)

// Stream real-time users by role
Stream<List<Map<String, dynamic>>> streamPenggunaByRole(
  String role, 
  {int limit = 50}
)
```

**Fitur:**
- Query mencakup: id, nama, email, kecamatan, role, is_active, created_at
- Sorted by created_at descending (user terbaru di atas)
- Real-time stream dengan error handling

#### 2. `lib/features/pemerintah/pages/user_management_page.dart`

**State Management:**
- `_selectedRole` - Role yang sedang dipilih
- `_selectedStatus` - Filter status (null/active/inactive)
- `_searchController` - Controller untuk search

**UI Components:**
- Interactive tabs dengan live counters
- Status filter dropdown
- Search textfield
- Reset filter button
- Data table dengan 6 kolom

**Real-Time Integration:**
```dart
StreamBuilder<List<Map<String, dynamic>>>(
  stream: _service.streamPenggunaByRole(_selectedRole),
  builder: (context, snapshot) {
    // Real-time data display
  }
)
```

---

## 🚀 Cara Kerja Real-Time

1. **User buka halaman Manajemen User**
   - Page subscribe ke stream untuk role default (pengrajin)
   - Live counter ditampilkan dari hasil count

2. **User klik tab role lain**
   - Stream diubah ke role yang dipilih
   - Tabel auto-refresh menampilkan user dari role baru
   - Live counter update

3. **Ada perubahan di database** (user baru, status berubah, etc)
   - Stream mendeteksi perubahan dari Supabase
   - Tabel auto-refresh tanpa perlu manual refresh
   - Counter auto-update

4. **User apply filter/search**
   - Filter dilakukan client-side dari data stream
   - Hasil instant tanpa query ulang ke database

---

## 🧪 Testing Real-Time Sync

### Test 1: Switch Tab Role
1. Buka Dashboard Pemerintah → Manajemen User
2. Lihat tab "Pengrajin (X)"
3. **Klik tab "Pembeli"** → Tabel harus berubah menampilkan user pembeli
4. **Klik tab "Admin Pemda"** → Tabel harus berubah menampilkan user admin
5. ✅ Pastikan counter berubah sesuai role

### Test 2: Real-Time Update
1. Buka Manajemen User di 2 browser/device berbeda
2. **Di database**: Update satu user (ubah is_active atau add user baru)
3. **Di browser 1**: Tabel harus auto-refresh menampilkan perubahan
4. **Di browser 2**: Tabel juga harus auto-refresh
5. ✅ Keduanya menampilkan data konsisten

### Test 3: Filter & Search
1. Tik tab "Pengrajin"
2. **Search** "nama pengguna" → hasil filter instant
3. **Status Filter** → Pilih "Aktif" → tampilkan hanya user aktif
4. **Status Filter** → Pilih "Nonaktif" → tampilkan hanya user nonaktif
5. **Reset Filter** → Kembali tampilkan semua
6. ✅ Filter bekerja sesuai harapan

### Test 4: Status Display
1. Lihat kolom "Status"
2. User aktif = badge "Aktif" (warna hijau/ungu)
3. User nonaktif = badge "Nonaktif" (warna abu-abu)
4. ✅ Status tampil dengan benar

---

## 📊 Database Schema (Required Columns)

Tabel `users` harus memiliki kolom:
```sql
- id (uuid/primary key)
- nama (string)
- email (string) 
- kecamatan (string)
- role (string: 'pengrajin'|'pembeli'|'kurator'|'admin')
- is_active (boolean, default: true)
- created_at (timestamp)
```

---

## 🔄 Future Improvements

1. **Pagination** - Implement pagination untuk user list besar
2. **District Filter** - Lengkapi implementasi filter kecamatan
3. **Action Buttons** - Implement Detail, Edit, Suspend functionality
4. **Bulk Actions** - Checkbox untuk multi-select dan bulk actions
5. **Export** - Export user list ke CSV/Excel
6. **User Profile Modal** - Modal untuk detail user
7. **Activity Log** - Catat setiap aksi admin (edit, suspend, activate)

---

## ⚠️ Troubleshooting

### Tabel tidak update ketika ada perubahan
- ✅ Periksa Supabase Real-time subscription aktif
- ✅ Pastikan permissions database memungkinkan real-time
- ✅ Check browser console untuk error message

### Counter tidak sesuai dengan tabel
- ✅ Mungkin ada delay streaming
- ✅ Coba klik tab lain kemudian balik
- ✅ Refresh halaman jika masih tidak sesuai

### Search/Filter tidak bekerja
- ✅ Pastikan teks search valid
- ✅ Check bahwa data sudah loaded (ada status loading)
- ✅ Gunakan Reset Filter untuk clear

### Error: "Error: ..." di tabel
- ✅ Lihat console untuk detail error
- ✅ Periksa koneksi internet
- ✅ Pastikan Supabase credentials valid

---

## 📝 Catatan Implementor

- Streaming menggunakan Supabase RealtimeClient
- Data difilter client-side untuk performa lebih baik
- Error handling sudah included untuk robustness
- Layout responsive dan sesuai design system yang ada

**Status:** ✅ Ready to Deploy
