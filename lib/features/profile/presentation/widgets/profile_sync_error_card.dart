import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';

class ProfileSyncErrorCard extends StatelessWidget {
  const ProfileSyncErrorCard({required this.onRetry, super.key});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const Icon(Icons.cloud_off_rounded, color: AppColors.error),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'No se pudo sincronizar tu perfil. Comprueba la conexión e inténtalo de nuevo.',
              ),
            ),
            TextButton(onPressed: onRetry, child: const Text('Reintentar')),
          ],
        ),
      ),
    );
  }
}
