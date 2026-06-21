# 📱 Aplikasi Pembeli - Dokumentasi Lengkap

## 🎯 Gambaran Umum

Aplikasi Flutter khusus untuk role **Pembeli (Buyer)** dalam platform Teman Produktif Lokal. Aplikasi ini menyediakan fitur lengkap untuk menjelajahi, membeli, dan mengelola pesanan produk lokal.

---

## 🏗️ Arsitektur Aplikasi

Aplikasi dibangun menggunakan **Clean Architecture** dengan pemisahan yang jelas antara layer:

```
lib/
├── core/
│   ├── constants/          # Konstanta aplikasi & routes
│   ├── theme/              # Styling & warna (Hijau untuk Pembeli)
│   ├── services/           # Service layer (Supabase, dll)
│   ├── utils/              # Utility functions
│   └── widgets/            # Shared widgets (WireframeLayout, dll)
│
├── features/
│   ├── auth/               # Autentikasi
│   │   ├── controllers/    # AuthController
│   │   ├── models/         # UserProfile, AuthStatus
│   │   └── screens/        # Login, Register
│   │
│   ├── produk/             # Manajemen Produk
│   │   ├── controllers/    # CartController, WishlistController
│   │   ├── services/       # CartService, WishlistService, ProductService
│   │   └── screens/        # HomeScreen, CartScreen, WishlistScreen
│   │
│   ├── pesanan/            # Manajemen Pesanan & Pembayaran
│   │   ├── controllers/    # OrderController, PaymentController
│   │   ├── models/         # Order, Payment, OrderStatus, PaymentMethod
│   │   ├── services/       # OrderService, PaymentService
│   │   └── screens/        # OrderHistoryScreen, CheckoutScreen
│   │
│   ├── pembeli/            # Fitur Spesifik Pembeli
│   │   ├── controllers/    # BuyerProfileController
│   │   ├── screens/        # BuyerProfileEditScreen, PaymentMethodScreen
│   │   └── widgets/        # ProductCard, OrderCard, PaymentMethodCard, dll
│   │
│   └── [features lainnya]  # Seller, Government, Home, dll
│
└── main.dart               # Entry point aplikasi
```

---

## 🎨 Desain & Styling

### Warna Utama Pembeli (Hijau)
- **Primary**: `#1D9E75` (Hijau Tua)
- **Light**: `#E1F5EE` (Hijau Muda untuk background)
- **Dark**: `#085041` (Hijau Gelap untuk aksen)

### Komponen UI
- **Card Rounded**: `BorderRadius.circular(12)`
- **Spacing**: Konsisten menggunakan SizedBox & padding
- **Font**: Google Fonts - Plus Jakarta Sans
- **Icons**: Iconsax

---

## 📦 Models & Data Structures

### Order Model
```dart
Order {
  id: String,
  userId: String,
  kodeOrder: String,
  totalHarga: double,
  diskon: double?,
  biayaAntarOngkir: double?,
  status: OrderStatus,  // pending, confirmed, processing, shipped, delivered, cancelled
  items: List<OrderItem>,
  payment: Payment?,
  alamatPengiriman: String?,
  catatan: String?,
  createdAt: DateTime,
  updatedAt: DateTime?
}
```

### Payment Model
```dart
Payment {
  id: String,
  pesananId: String,
  method: PaymentMethod,  // bank_transfer, e_wallet, card, cod
  amount: double,
  status: String,  // pending, completed, failed, cancelled
  referensiTransaksi: String?,
  buktiPembayaran: String?,
  dibayarPada: DateTime?,
  createdAt: DateTime,
  updatedAt: DateTime?
}
```

---

## 🎮 Controllers (State Management)

### 1. CartController
Mengelola operasi keranjang belanja.

**Methods:**
- `fetchCartItems()` - Ambil item keranjang
- `addToCart(produkId, jumlah)` - Tambah ke keranjang
- `updateQuantity(detailId, newJumlah)` - Update jumlah
- `removeFromCart(detailId)` - Hapus dari keranjang
- `clearCart()` - Kosongkan keranjang
- `getCartCount()` - Jumlah item di keranjang

**Properties:**
- `cartItems: List<Map>` - Daftar item keranjang
- `totalPrice: double` - Total harga
- `isLoading: bool` - Status loading

---

### 2. WishlistController
Mengelola wishlist/favorit pembeli.

**Methods:**
- `fetchWishlistItems()` - Ambil wishlist
- `addToWishlist(produkId)` - Tambah ke wishlist
- `removeFromWishlist(produkId)` - Hapus dari wishlist
- `toggleWishlist(produkId)` - Toggle wishlist
- `isInWishlist(produkId): bool` - Cek apakah di wishlist

---

### 3. OrderController
Mengelola pesanan pembeli.

**Methods:**
- `fetchUserOrders({status, limit, offset})` - Ambil daftar pesanan
- `getOrderById(orderId)` - Ambil detail pesanan
- `createOrderFromCart({totalHarga, alamat, ...})` - Buat pesanan dari keranjang
- `updateOrderStatus(orderId, newStatus)` - Update status pesanan
- `cancelOrder(orderId, alasan)` - Batalkan pesanan

---

### 4. PaymentController
Mengelola metode pembayaran dan transaksi.

**Methods:**
- `initialize()` - Inisialisasi metode pembayaran tersedia
- `getPaymentByOrderId(orderId)` - Ambil data pembayaran
- `createPayment({orderId, method, amount, ...})` - Buat record pembayaran
- `setPaymentMethod(method)` - Pilih metode pembayaran
- `updatePaymentStatus(paymentId, status)` - Update status pembayaran
- `uploadPaymentProof(paymentId, filePath)` - Upload bukti transfer

---

### 5. BuyerProfileController
Mengelola profil pembeli.

**Methods:**
- `loadProfile(userProfile)` - Muat profil pembeli
- `updateProfile({nama, noTelepon, alamat, negara})` - Update profil
- `updateProfilePicture(imageUrl)` - Update foto profil
- `changePassword({oldPassword, newPassword})` - Ubah password

---

## 🎛️ Services (Business Logic)

### OrderService
Menangani operasi database terkait pesanan.

```dart
// Fetch pesanan user
Future<List<Order>> getUserOrders({limit, offset, status})

// Ambil pesanan single
Future<Order?> getOrderById(orderId)

// Buat pesanan dari keranjang
Future<Order> createOrderFromCart({
  totalHarga,
  diskon,
  biayaAntarOngkir,
  alamatPengiriman,
  catatan
})

// Update status pesanan
Future<void> updateOrderStatus(orderId, newStatus)

// Batalkan pesanan
Future<void> cancelOrder(orderId, alasan)
```

---

### PaymentService
Menangani operasi pembayaran dan upload bukti.

```dart
// Ambil pembayaran berdasarkan order ID
Future<Payment?> getPaymentByOrderId(orderId)

// Buat record pembayaran
Future<Payment> createPayment({
  orderId,
  method,
  amount,
  keterangan
})

// Update status pembayaran
Future<void> updatePaymentStatus(paymentId, status, referensi)

// Upload bukti pembayaran
Future<String> uploadPaymentProof(paymentId, filePath)

// Ambil metode pembayaran tersedia
List<PaymentMethod> getAvailablePaymentMethods()
```

---

### CartService
Menangani operasi keranjang belanja.

```dart
// Ambil item keranjang
Future<List<Map>> getCartItems()

// Tambah ke keranjang
Future<void> addToCart(produkId, jumlah, catatan)

// Update jumlah
Future<void> updateQuantity(detailId, jumlah)

// Hapus dari keranjang
Future<void> removeFromCart(detailId)

// Kosongkan keranjang
Future<void> clearCart()

// Hitung jumlah item
Future<int> getCartCount()
```

---

### WishlistService
Menangani operasi wishlist.

```dart
// Ambil wishlist
Future<List<Map>> getWishlistItems()

// Tambah ke wishlist
Future<void> addToWishlist(produkId)

// Hapus dari wishlist
Future<void> removeFromWishlist(produkId)

// Kosongkan wishlist
Future<void> clearWishlist()
```

---

## 🖥️ Screens (UI Layer)

### 1. **Beranda (Home Screen)**
- Browse produk dengan kategori
- Search produk
- Filter by kategori & currency
- Quick add to cart

### 2. **Detail Produk**
- Foto produk carousel
- Rating & review
- Deskripsi lengkap
- Add to cart + wishlist
- Pilih jumlah & catatan khusus

### 3. **Keranjang (Cart)**
- List item keranjang
- Edit jumlah per item
- Hapus item
- Lihat total harga
- Proceed to checkout

### 4. **Checkout**
- Review pesanan
- Input alamat pengiriman
- Input catatan
- Calculate total (termasuk diskon & ongkir)
- Proceed to payment

### 5. **Pilih Metode Pembayaran**
- 4 metode: Bank Transfer, E-Wallet, Card, COD
- Info detail per metode
- Confirmation screen

### 6. **Riwayat Pesanan**
- List semua pesanan dengan status
- Filter by status (pending, shipped, delivered, dll)
- Lihat detail pesanan (items, alamat, total)
- Cancel pesanan (jika status pending)

### 7. **Wishlist**
- List produk favorit
- Hapus dari wishlist
- Quick add to cart

### 8. **Edit Profil**
- Update nama, no telepon, alamat
- Upload foto profil
- Ubah password
- Tampil email (read-only)

---

## 📊 Database Schema

### Tabel Utama

#### `users`
```sql
id (PK)
email
nama
role (enum: pembeli, pengrajin, pemerintah)
foto_profil
no_telepon
alamat
negara
created_at
updated_at
```

#### `keranjang`
```sql
id (PK)
user_id (FK)
created_at
updated_at
```

#### `detail_keranjang`
```sql
id (PK)
keranjang_id (FK)
produk_id (FK)
jumlah
harga_satuan
catatan
created_at
```

#### `pesanan`
```sql
id (PK)
user_id (FK)
kode_order (unique)
total_harga
diskon
biaya_antar_ongkir
status (enum: pending, confirmed, processing, shipped, delivered, cancelled)
alamat_pengiriman
catatan
created_at
updated_at
```

#### `detail_pesanan`
```sql
id (PK)
pesanan_id (FK)
produk_id (FK)
jumlah
harga_satuan
catatan
created_at
```

#### `pembayaran`
```sql
id (PK)
pesanan_id (FK)
metode_pembayaran (enum: bank_transfer, e_wallet, card, cod)
jumlah
status (enum: pending, completed, failed, cancelled)
referensi_transaksi
bukti_pembayaran
dibayar_pada
keterangan
created_at
updated_at
```

#### `wishlist`
```sql
id (PK)
user_id (FK)
produk_id (FK)
created_at
```

---

## 🎯 Fitur Utama Pembeli

### ✅ Autentikasi
- [x] Login dengan email & password
- [x] Register akun pembeli
- [x] Session management via Supabase Auth
- [x] Auto-login via token

### ✅ Browse & Cari Produk
- [x] List produk dengan pagination
- [x] Search by nama produk
- [x] Filter by kategori
- [x] Filter by harga range
- [x] Sort by rating, terbaru, harga

### ✅ Detail Produk
- [x] Foto produk (carousel/gallery)
- [x] Rating & jumlah review
- [x] Deskripsi lengkap
- [x] Harga & stok
- [x] Add to cart
- [x] Add to wishlist

### ✅ Manajemen Keranjang
- [x] Tambah item ke keranjang
- [x] Update jumlah item
- [x] Hapus item
- [x] Lihat total harga
- [x] Catatan khusus per item
- [x] Clear cart

### ✅ Wishlist
- [x] Add/remove dari wishlist
- [x] View wishlist
- [x] Toggle favorit
- [x] Quick add to cart dari wishlist

### ✅ Checkout
- [x] Review pesanan
- [x] Input alamat pengiriman
- [x] Input catatan pesanan
- [x] Calculate total dengan pajak
- [x] Apply diskon (jika ada)
- [x] Estimate ongkir

### ✅ Pembayaran
- [x] Pilih metode pembayaran (4 jenis)
- [x] Konfirmasi pembayaran
- [x] Upload bukti transfer (bank transfer)
- [x] Payment status tracking

### ✅ Riwayat Pesanan
- [x] List semua pesanan
- [x] Filter by status
- [x] Lihat detail pesanan
- [x] Track order status
- [x] Cancel pesanan (pending)
- [x] Re-order dari pesanan sebelumnya

### ✅ Profil Pembeli
- [x] View profil
- [x] Edit nama, telepon, alamat
- [x] Update foto profil
- [x] Ubah password
- [x] View order history dari profil

### ✅ UX/UX Improvements
- [x] Loading states
- [x] Error handling + snackbar
- [x] Empty states
- [x] Refresh mechanisms
- [x] Responsive design
- [x] Consistent styling (hijau)

---

## 🚀 Cara Menggunakan

### 1. Setup Awal
```bash
# Clone atau masuk ke folder project
cd rpl_temanproduktiflokal

# Install dependencies
flutter pub get

# Run aplikasi
flutter run
```

### 2. Provider Setup
Aplikasi menggunakan Provider untuk state management. Semua controller sudah di-initialize di `main.dart`:

```dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => AuthController()),
    ChangeNotifierProvider(create: (_) => CartController()),
    ChangeNotifierProvider(create: (_) => WishlistController()),
    ChangeNotifierProvider(create: (_) => OrderController()),
    ChangeNotifierProvider(create: (_) => PaymentController()),
    ChangeNotifierProvider(create: (_) => BuyerProfileController()),
  ],
  child: MaterialApp(...)
)
```

### 3. Navigasi
Routes didefinisikan di `AppRoutes`:
- `/login` - Login Pembeli
- `/register` - Register Pembeli
- `/home` - Beranda
- `/cart` - Keranjang
- `/checkout` - Checkout
- `/orders` - Riwayat Pesanan
- `/wishlist` - Wishlist
- `/profile` - Profil
- `/buyer-profile-edit` - Edit Profil
- `/product-detail` - Detail Produk (dinamis)

### 4. Menggunakan Controllers

#### Menambah ke Keranjang
```dart
final cartController = context.read<CartController>();
await cartController.addToCart(productId, quantity);
```

#### Fetch Pesanan
```dart
final orderController = context.read<OrderController>();
await orderController.fetchUserOrders();
```

#### Update Profil
```dart
final profileController = context.read<BuyerProfileController>();
await profileController.updateProfile(
  nama: 'Nama Baru',
  noTelepon: '081234567890',
  alamat: 'Alamat Baru',
  negara: 'Indonesia'
);
```

---

## 🔐 Keamanan

- ✅ Supabase Auth untuk autentikasi
- ✅ Row Level Security (RLS) di database
- ✅ Password hashing (Supabase)
- ✅ Secure storage untuk token
- ✅ Encrypted connection (HTTPS)
- ✅ Validation di client & server

---

## 📱 Responsiveness

Aplikasi responsive untuk:
- ✅ Mobile (Portrait & Landscape)
- ✅ Tablet
- ✅ Web (via WireframeLayout untuk preview)

---

## 🐛 Error Handling

Setiap controller memiliki error handling:

```dart
if (controller.state == OrderControllerState.error) {
  // Tampilkan error message
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(controller.error))
  );
}
```

---

## 📈 Scalability

Struktur ini mudah di-scale dengan:
- Tambah fitur baru tanpa mengubah existing
- Reusable widgets & components
- Service layer terpisah dari UI
- Provider untuk dependency injection

---

## 🎓 Best Practices Implemented

✅ Clean Architecture
✅ Separation of Concerns
✅ DRY (Don't Repeat Yourself)
✅ SOLID Principles
✅ Proper Error Handling
✅ Loading States
✅ Responsive Design
✅ Consistent Styling
✅ Reusable Components
✅ Environment Variables

---

## 📞 Support & Troubleshooting

### Issue: Koneksi Supabase Gagal
- Periksa URL & anonKey di `main.dart`
- Pastikan internet connection aktif

### Issue: Cart Kosong Setelah Refresh
- Ini normal - cart ada di database Supabase
- Gunakan `fetchCartItems()` untuk refresh

### Issue: UI Tidak Muncul
- Periksa WireframeLayout widget
- Ensure Navigator properly configured

---

## 📦 Dependencies Utama

- `flutter` - Framework
- `supabase_flutter` - Backend & Auth
- `provider` - State Management
- `go_router` - Navigation
- `google_fonts` - Typography
- `flutter_svg` - SVG Support
- `image_picker` - Upload Foto
- `shared_preferences` - Local Storage
- `flutter_secure_storage` - Secure Storage
- `fluttertoast` - Toast Notifications

---

## 🎉 Kesimpulan

Aplikasi pembeli ini sudah lengkap dengan semua fitur utama yang dibutuhkan untuk e-commerce lokal. Clean architecture memastikan maintainability jangka panjang, dan user experience yang smooth untuk pembeli lokal maupun internasional.

**Happy Shopping! 🛍️**
