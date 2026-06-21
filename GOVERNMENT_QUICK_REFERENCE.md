# 🚀 Quick Start Guide — Dashboard Pemerintah

## File Structure
```
pemerintah/
├── government_main_screen.dart          # Entry point - Main layout
├── pages/
│   ├── dashboard_page.dart              # Dashboard utama
│   ├── geotagging_page.dart             # Peta
│   ├── verification_page.dart           # Verifikasi pengrajin
│   ├── export_ready_page.dart           # Produk export ready
│   ├── tax_report_page.dart             # Laporan pajak
│   ├── user_management_page.dart        # User management
│   └── profile_page.dart                # Edit profil
├── widgets/
│   └── government_widgets.dart          # Reusable components
├── models/
│   └── government_models.dart           # Data models
└── services/
    └── government_service.dart          # Database queries
```

## Key Components

### Main Screen
```dart
GovernmentMainScreen
├── GovernmentSidebar (left navigation)
└── Column
    ├── GovernmentTopbar (header)
    └── Expanded (current page)
```

### Reusable Widgets
- `GovernmentSidebar` - Left navigation with 7 menu items
- `GovernmentTopbar` - Top header bar with title & profile
- `StatisticCard` - Statistic display card
- `StatusBadge` - Status badge (Aktif, Pending, etc)
- `ChartBar` - Bar chart visualization
- `SkeletonLoader` - Loading skeleton

## Colors Used
```dart
AppColors.purple          #534AB7  // Primary
AppColors.purpleLight     #EEEDFE  // Background
AppColors.purpleDark      #3C3489  // Dark text
AppColors.green           #1D9E75  // Success/Aktif
AppColors.amber           #BA7517  // Warning/Pending
AppColors.red             #A32D2D  // Error/Ditolak
AppColors.blue            #185FA5  // Info/Verified
```

## Database Queries

### Dashboard Statistics
```dart
GovernmentService().getStatistikEkonomi()
// Returns: {
//   'total_umkm': int,
//   'total_penjualan': double,
//   'produk_export_ready': int,
//   'workforce': int
// }
```

### Data Per Kecamatan
```dart
GovernmentService().getDataPerKecamatan()
// Returns: List<Map> dengan:
// kecamatan, umkm_count, craftsmen_count,
// transaction_total, export_ready_count, workforce, status
```

## Routing
```dart
// In main.dart routes:
AppRoutes.govDash: (_) => const GovernmentMainScreen(),

// Navigate:
Navigator.pushNamed(context, AppRoutes.govDash);
```

## Menu Items (Sidebar)
1. 📊 Dashboard
2. 🗺️ Geotagging / Peta
3. ✓ Verifikasi Pengrajin
4. 📦 Export Ready
5. 📄 Laporan Pajak
6. 👥 Manajemen User
7. 👤 Edit Profil

## Status Badge Colors
| Status | Color | Hex |
|--------|-------|-----|
| Aktif / Baik | Green | #1D9E75 |
| Pending / Berkembang | Amber | #BA7517 |
| Nonaktif / Ditolak | Red | #A32D2D |
| Terverifikasi | Blue | #185FA5 |

## Page Overview

### Dashboard Page
- 4 Statistic Cards
- 2 Chart Bars (UMKM Growth, Monthly Transactions)
- Data Table (Per Kecamatan)
- Loading Skeleton
- Export PDF button

### Geotagging Page
- Map placeholder (Google Maps ready)
- Filter section
- Detail section
- Legend

### Verification Page
- Tab navigation
- Verification cards
- Approve/Reject buttons
- Checklist
- Notes field

### Export Ready Page
- 4 Statistic cards
- Criteria info box
- Product list
- Status badges
- Action buttons

### Tax Report Page
- 4 Statistic cards
- Tax table (6 columns)
- Export PDF/Excel
- Year filter
- Info box

### User Management Page
- Tab navigation
- Search & filters
- User table (7 columns)
- Status badges
- Action buttons (Detail, Edit, Suspend)

### Profile Page
- Avatar with edit
- Form fields (Nama, Jabatan, etc)
- Area & Access info
- Security buttons
- Activity log
- Save button

## Error Handling
All service methods include try-catch:
```dart
try {
  // Query database
  return data;
} catch (e) {
  return []; // or default value
}
```

## Loading States
Using FutureBuilder + SkeletonLoader:
```dart
FutureBuilder<T>(
  future: _future,
  builder: (context, snapshot) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return _buildSkeleton(); // Shimmer
    }
    if (snapshot.hasError) {
      return _buildError();
    }
    return _buildContent(snapshot.data);
  },
)
```

## Customization Tips

### Change Primary Color
Edit `app_theme.dart`:
```dart
static const purple = Color(0xFF534AB7);
static const purpleLight = Color(0xFFEEEDFE);
```

### Add New Menu Item
In `government_main_screen.dart`:
```dart
final List<({String label, IconData icon})> _pages = [
  // ... existing items
  (label: 'New Item', icon: Icons.new_icon),
];

late final List<Widget> _pagesList = [
  // ... existing pages
  const NewPage(),
];
```

### Change Sidebar Width
In `government_widgets.dart` GovernmentSidebar:
```dart
width: 220,  // Change this value
```

## Performance Notes
- Sidebar is persistent (doesn't rebuild on page change)
- Pages are loaded on-demand (lazy loading)
- FutureBuilder prevents unnecessary rebuilds
- Images use Image.asset for local assets
- Icons from Flutter's IconData

## Testing Checklist
- [ ] Sidebar menu clicks work
- [ ] Page navigation smooth
- [ ] Data loads without errors
- [ ] Loading skeleton shows correctly
- [ ] Error handling works
- [ ] Buttons are clickable
- [ ] Responsive layout works
- [ ] Tables display correctly
- [ ] Charts render properly
- [ ] Export buttons functional

## Common Issues & Solutions

**Q: Data doesn't load**
A: Check Supabase connection & table names in government_service.dart

**Q: Layout looks broken**
A: Ensure all widgets use Expanded/Flexible properly

**Q: Colors look different**
A: Verify AppColors are applied correctly

**Q: Import errors**
A: Check all imports use correct paths (features/pemerintah/...)

## Next Steps
1. ✅ Complete implementation done
2. 📱 Test on different screen sizes
3. 🔗 Integrate real Google Maps API
4. 📊 Connect to real database queries
5. 🚀 Deploy to production

---

**Status: READY FOR TESTING** ✅
