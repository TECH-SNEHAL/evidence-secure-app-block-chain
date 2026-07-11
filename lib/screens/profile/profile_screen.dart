import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../core/utils/utils.dart';
import '../auth/login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final user = context.watch<AuthProvider>().user;

    if (user == null) return const SizedBox.shrink();

    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ── Avatar Card ──────────────────────────────────────────────────
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 48,
                  backgroundColor: cs.primary.withOpacity(0.12),
                  child: Text(
                    user.name.isNotEmpty
                        ? user.name[0].toUpperCase()
                        : '?',
                    style: TextStyle(
                      fontSize: 36,
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(user.name,
                    style: theme.textTheme.headlineMedium),
                const SizedBox(height: 4),
                _RoleBadge(role: user.role),
              ],
            ),
          ),
          const SizedBox(height: 32),

          // ── Info Card ─────────────────────────────────────────────────────
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _ProfileRow(
                    icon: Icons.email_outlined,
                    label: 'Email',
                    value: user.email,
                  ),
                  const Divider(height: 20),
                  _ProfileRow(
                    icon: Icons.location_city_outlined,
                    label: 'Station',
                    value: user.station.isEmpty
                        ? 'Not set'
                        : user.station,
                  ),
                  const Divider(height: 20),
                  _ProfileRow(
                    icon: Icons.badge_outlined,
                    label: 'Badge ID',
                    value:
                        user.badgeId.isEmpty ? 'Not set' : user.badgeId,
                  ),
                  const Divider(height: 20),
                  _ProfileRow(
                    icon: Icons.account_balance_wallet_outlined,
                    label: 'Wallet',
                    value: user.walletAddress.isEmpty
                        ? 'Not linked'
                        : _truncateAddress(user.walletAddress),
                  ),
                  const Divider(height: 20),
                  _ProfileRow(
                    icon: Icons.security_outlined,
                    label: 'Role',
                    value: RoleHelper.displayRole(user.role),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ── Permissions Card ──────────────────────────────────────────────
          Card(
            margin: EdgeInsets.zero,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Permissions',
                      style: theme.textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 12),
                  _PermRow(
                    label: 'Upload Evidence',
                    granted: user.canUpload,
                  ),
                  _PermRow(
                    label: 'View Evidence',
                    granted: true,
                  ),
                  _PermRow(
                    label: 'Verify Evidence',
                    granted: true,
                  ),
                  _PermRow(
                    label: 'Manage Cases',
                    granted: user.isAdmin,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),

          // ── Logout ────────────────────────────────────────────────────────
          OutlinedButton.icon(
            onPressed: () => _confirmLogout(context),
            icon: const Icon(Icons.logout, color: Colors.red),
            label: const Text('Sign Out',
                style: TextStyle(color: Colors.red)),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: Colors.red),
              padding: const EdgeInsets.symmetric(vertical: 14),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  String _truncateAddress(String addr) {
    if (addr.length <= 12) return addr;
    return '${addr.substring(0, 6)}...${addr.substring(addr.length - 4)}';
  }

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Sign Out'),
        content:
            const Text('Are you sure you want to sign out?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              await context.read<AuthProvider>().signOut();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }
}

// ─── Sub-widgets ──────────────────────────────────────────────────────────────

class _RoleBadge extends StatelessWidget {
  final String role;
  const _RoleBadge({required this.role});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final Color color;
    final IconData icon;

    switch (role) {
      case 'police':
        color = cs.primary;
        icon = Icons.local_police_outlined;
        break;
      case 'court':
        color = Colors.purple;
        icon = Icons.gavel_outlined;
        break;
      case 'admin':
        color = Colors.orange;
        icon = Icons.admin_panel_settings_outlined;
        break;
      default:
        color = Colors.grey;
        icon = Icons.person_outline;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(
            RoleHelper.displayRole(role),
            style: TextStyle(
                color: color,
                fontWeight: FontWeight.w600,
                fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _ProfileRow(
      {required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, size: 20, color: Colors.grey[500]),
        const SizedBox(width: 12),
        SizedBox(
          width: 70,
          child: Text(label,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: Colors.grey[500])),
        ),
        Expanded(
          child: Text(value,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(fontWeight: FontWeight.w500)),
        ),
      ],
    );
  }
}

class _PermRow extends StatelessWidget {
  final String label;
  final bool granted;
  const _PermRow({required this.label, required this.granted});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(
            granted ? Icons.check_circle_outline : Icons.block_outlined,
            size: 16,
            color: granted ? Colors.green : Colors.grey[400],
          ),
          const SizedBox(width: 10),
          Text(label,
              style: TextStyle(
                  color: granted ? null : Colors.grey[400],
                  fontSize: 14)),
        ],
      ),
    );
  }
}