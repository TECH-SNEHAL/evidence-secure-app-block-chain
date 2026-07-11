class UserModel {
  final String id;
  final String email;
  final String name;
  final String role;
  final String station;
  final String badgeId;
  final String walletAddress;

  const UserModel({
    required this.id,
    required this.email,
    required this.name,
    required this.role,
    required this.station,
    required this.badgeId,
    required this.walletAddress,
  });

  factory UserModel.fromSupabaseMetadata(
      String id, String email, Map<String, dynamic>? meta) {
    final m = meta ?? {};
    return UserModel(
      id: id,
      email: email,
      name: m['name'] as String? ?? email.split('@').first,
      role: m['role'] as String? ?? 'court',
      station: m['station'] as String? ?? '',
      badgeId: m['badge_id'] as String? ?? '',
      walletAddress: m['wallet_address'] as String? ?? '',
    );
  }

  bool get isPolice => role == 'police';
  bool get isCourt => role == 'court';
  bool get isAdmin => role == 'admin';
  bool get canUpload => isPolice || isAdmin;

  UserModel copyWith({
    String? name,
    String? role,
    String? station,
    String? badgeId,
    String? walletAddress,
  }) {
    return UserModel(
      id: id,
      email: email,
      name: name ?? this.name,
      role: role ?? this.role,
      station: station ?? this.station,
      badgeId: badgeId ?? this.badgeId,
      walletAddress: walletAddress ?? this.walletAddress,
    );
  }
}