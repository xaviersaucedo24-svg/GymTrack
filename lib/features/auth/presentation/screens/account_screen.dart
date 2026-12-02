import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../../core/validation/gym_track_data_limits.dart';
import '../../domain/auth_gateway.dart';
import '../providers/auth_providers.dart';
import '../widgets/auth_page_frame.dart';
import '../../../profile/domain/user_profile.dart';
import '../../../profile/presentation/providers/user_profile_provider.dart';
import '../../../profile/domain/user_profile_repository.dart';
import '../../../profile/presentation/widgets/profile_sync_error_card.dart';

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({super.key});

  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  bool _isSigningOut = false;
  bool _isUpdatingProfile = false;
  bool _isSendingResetEmail = false;
  String? _errorMessage;

  Future<void> _signOut() async {
    setState(() {
      _isSigningOut = true;
      _errorMessage = null;
    });

    try {
      await ref.read(authGatewayProvider).signOut();
    } on AuthFailure catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSigningOut = false);
    }
  }

  Future<void> _editDisplayName(UserProfile profile) async {
    final name = await showDialog<String>(
      context: context,
      builder: (context) =>
          _EditDisplayNameDialog(initialName: profile.displayName ?? ''),
    );
    if (name == null || !mounted) return;

    final user = ref.read(authGatewayProvider).currentUser;
    if (user == null) {
      setState(
        () => _errorMessage = 'Tu sesión expiró. Inicia sesión de nuevo.',
      );
      return;
    }

    setState(() {
      _isUpdatingProfile = true;
      _errorMessage = null;
    });
    try {
      await ref.read(authGatewayProvider).updateDisplayName(name);
      await ref
          .read(userProfileRepositoryProvider)
          .updateDisplayName(user.id, name);
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text('Nombre actualizado.')));
      }
    } on AuthFailure catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } on ProfileFailure catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isUpdatingProfile = false);
    }
  }

  Future<void> _sendPasswordResetEmail() async {
    final email = ref.read(authGatewayProvider).currentUser?.email ?? '';
    if (email.isEmpty) {
      setState(
        () => _errorMessage =
            'No hay un correo asociado a esta cuenta. Vuelve a iniciar sesión.',
      );
      return;
    }

    setState(() {
      _isSendingResetEmail = true;
      _errorMessage = null;
    });
    try {
      await ref.read(authGatewayProvider).sendPasswordResetEmail(email);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Si la cuenta puede recibir restablecimientos, enviaremos un correo a $email.',
            ),
          ),
        );
      }
    } on AuthFailure catch (error) {
      if (mounted) setState(() => _errorMessage = error.message);
    } finally {
      if (mounted) setState(() => _isSendingResetEmail = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileState = ref.watch(userProfileProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Perfil')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          profileState.when(
            data: (profile) => profile == null
                ? const _ProfileLoadingCard()
                : _ProfileSummaryCard(
                    profile: profile,
                    isUpdating: _isUpdatingProfile,
                    onEdit: () => _editDisplayName(profile),
                  ),
            error: (error, stackTrace) => ProfileSyncErrorCard(
              onRetry: () => ref.invalidate(userProfileProvider),
            ),
            loading: () => const _ProfileLoadingCard(),
          ),
          const SizedBox(height: 16),
          Text(
            'Seguridad y ajustes',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const CircleAvatar(
                backgroundColor: AppColors.surface,
                child: Icon(Icons.lock_reset_rounded, color: AppColors.accent),
              ),
              title: const Text('Restablecer contraseña'),
              subtitle: const Text(
                'Envía un enlace de restablecimiento a tu correo.',
              ),
              trailing: _isSendingResetEmail
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.chevron_right_rounded),
              onTap: _isSendingResetEmail || _isUpdatingProfile
                  ? null
                  : _sendPasswordResetEmail,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'GymTrack mantiene el tema oscuro para una experiencia consistente.',
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.textSecondary),
          ),
          if (_errorMessage != null) ...[
            const SizedBox(height: 20),
            AuthErrorMessage(message: _errorMessage!),
          ],
          const SizedBox(height: 28),
          OutlinedButton.icon(
            onPressed:
                _isSigningOut || _isUpdatingProfile || _isSendingResetEmail
                ? null
                : _signOut,
            icon: _isSigningOut
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.logout_rounded),
            label: const Text('Cerrar sesión'),
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: AppColors.textPrimary,
              side: const BorderSide(color: AppColors.border),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ProfileSummaryCard extends StatelessWidget {
  const _ProfileSummaryCard({
    required this.profile,
    required this.isUpdating,
    required this.onEdit,
  });

  final UserProfile profile;
  final bool isUpdating;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final displayName = profile.displayName?.trim();
    final title = displayName == null || displayName.isEmpty
        ? 'Tu cuenta'
        : displayName;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: AppColors.accent.withValues(alpha: 0.14),
              child: const Icon(
                Icons.person_rounded,
                color: AppColors.accent,
                size: 30,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    profile.email,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: isUpdating ? null : onEdit,
              tooltip: 'Editar nombre',
              icon: isUpdating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.edit_outlined),
            ),
          ],
        ),
      ),
    );
  }
}

class _EditDisplayNameDialog extends StatefulWidget {
  const _EditDisplayNameDialog({required this.initialName});

  final String initialName;

  @override
  State<_EditDisplayNameDialog> createState() => _EditDisplayNameDialogState();
}

class _EditDisplayNameDialogState extends State<_EditDisplayNameDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Editar nombre'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          controller: _nameController,
          autofocus: true,
          maxLength: GymTrackDataLimits.maxDisplayNameLength,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          onFieldSubmitted: (_) => _submit(),
          decoration: const InputDecoration(labelText: 'Nombre'),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'El nombre no puede estar vacío.';
            }
            return null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancelar'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Guardar')),
      ],
    );
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, _nameController.text.trim());
  }
}

class _ProfileLoadingCard extends StatelessWidget {
  const _ProfileLoadingCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Row(
          children: [
            SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            SizedBox(width: 14),
            Text('Cargando tu perfil...'),
          ],
        ),
      ),
    );
  }
}
