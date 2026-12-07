import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme.dart';
import '../providers/auth_provider.dart';

/// Halaman sementara untuk tab yang belum dibuat.
class PlaceholderTab extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool showLogout;

  const PlaceholderTab({
    super.key,
    required this.title,
    required this.icon,
    this.showLogout = false,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 56, color: AppColors.cyanDark),
            const SizedBox(height: 12),
            Text(title,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            const Text('Segera hadir',
                style: TextStyle(color: AppColors.muted)),
            if (showLogout) ...[
              const SizedBox(height: 24),
              OutlinedButton(
                onPressed: () => context.read<AuthProvider>().logout(),
                child: const Text('Keluar'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
