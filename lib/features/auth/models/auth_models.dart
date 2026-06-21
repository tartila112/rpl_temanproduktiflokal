// lib/features/auth/models/auth_models.dart

enum AuthStatus { initial, loading, success, error }

enum UserRole {
  buyer('pembeli', 'Pembeli'),
  seller('pengrajin', 'Pengrajin'),
  government('pemerintah', 'Pemerintah');

  const UserRole(this.value, this.label);
  final String value;
  final String label;
}

// ── User Profile Model ─────────────────────────────────
class UserProfile {
  final String id;
  final String email;
  final String nama;
  final UserRole role;
  final String? fotoProfil;
  final String? noTelepon;
  final String? alamat;
  final String? negara;
  final bool aktif;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  UserProfile({
    required this.id,
    required this.email,
    required this.nama,
    required this.role,
    this.fotoProfil,
    this.noTelepon,
    this.alamat,
    this.negara,
    this.aktif = true,
    this.createdAt,
    this.updatedAt,
  });

  // ── Factory: dari JSON (Supabase) ──────────────────
  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] ?? '',
      email: json['email'] ?? '',
      nama: json['nama'] ?? '',
      role: _parseRole(json['role'] ?? 'pembeli'),
      fotoProfil: json['foto_profil'] ?? json['foto_url'],
      noTelepon: json['no_telepon'],
      alamat: json['alamat'],
      negara: json['negara'] ?? 'Indonesia',
      aktif: json['aktif'] ?? true,
      createdAt: json['created_at'] != null ? DateTime.parse(json['created_at']) : null,
      updatedAt: json['updated_at'] != null ? DateTime.parse(json['updated_at']) : null,
    );
  }

  // ── Helper: Parse role dari string ───────────────
  static UserRole _parseRole(String roleStr) {
    switch (roleStr.toLowerCase()) {
      case 'pengrajin':
        return UserRole.seller;
      case 'pemerintah':
        return UserRole.government;
      default:
        return UserRole.buyer;
    }
  }

  // ── toJson: untuk submit ke Supabase ─────────────
  Map<String, dynamic> toJson() => {
    'id': id,
    'email': email,
    'nama': nama,
    'role': role.value,
    'foto_profil': fotoProfil,
    'no_telepon': noTelepon,
    'alamat': alamat,
    'negara': negara,
    'aktif': aktif,
  };

  // ── copyWith: untuk update ─────────────────────────
  UserProfile copyWith({
    String? id,
    String? email,
    String? nama,
    UserRole? role,
    String? fotoProfil,
    String? noTelepon,
    String? alamat,
    String? negara,
    bool? aktif,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      email: email ?? this.email,
      nama: nama ?? this.nama,
      role: role ?? this.role,
      fotoProfil: fotoProfil ?? this.fotoProfil,
      noTelepon: noTelepon ?? this.noTelepon,
      alamat: alamat ?? this.alamat,
      negara: negara ?? this.negara,
      aktif: aktif ?? this.aktif,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}