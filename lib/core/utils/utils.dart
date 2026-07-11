import 'package:intl/intl.dart';
import '../constants/config.dart';

// ─── Date Formatting ─────────────────────────────────────────────────────────

class DateFormatter {
  DateFormatter._();

  static String format(DateTime dt) =>
      DateFormat('dd MMM yyyy, hh:mm a').format(dt.toLocal());

  static String formatShort(DateTime dt) =>
      DateFormat('dd MMM yyyy').format(dt.toLocal());

  static String formatRelative(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return formatShort(dt);
  }
}

// ─── Role Helper ─────────────────────────────────────────────────────────────

class RoleHelper {
  RoleHelper._();

  static bool isPolice(String? role) => role == AppConfig.rolePolice;
  static bool isCourt(String? role) => role == AppConfig.roleCourt;
  static bool isAdmin(String? role) => role == AppConfig.roleAdmin;

  static bool canUpload(String? role) =>
      role == AppConfig.rolePolice || role == AppConfig.roleAdmin;

  static bool canView(String? role) =>
      role == AppConfig.rolePolice ||
      role == AppConfig.roleCourt ||
      role == AppConfig.roleAdmin;

  static String displayRole(String? role) {
    switch (role) {
      case AppConfig.rolePolice:
        return 'Police Officer';
      case AppConfig.roleCourt:
        return 'Court Official';
      case AppConfig.roleAdmin:
        return 'Administrator';
      default:
        return 'Unknown';
    }
  }
}

// ─── Validators ──────────────────────────────────────────────────────────────

class Validators {
  Validators._();

  static String? email(String? v) {
    if (v == null || v.isEmpty) return 'Email is required';
    final re = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
    if (!re.hasMatch(v)) return 'Enter a valid email';
    return null;
  }

  static String? password(String? v) {
    if (v == null || v.isEmpty) return 'Password is required';
    if (v.length < 6) return 'Password must be at least 6 characters';
    return null;
  }

  static String? required(String? v, [String field = 'This field']) {
    if (v == null || v.trim().isEmpty) return '$field is required';
    return null;
  }
}

// ─── IPFS URL Helper ─────────────────────────────────────────────────────────

class IpfsHelper {
  IpfsHelper._();

  static String cidToUrl(String cid) =>
      '${AppConfig.ipfsGateway}/$cid';
}