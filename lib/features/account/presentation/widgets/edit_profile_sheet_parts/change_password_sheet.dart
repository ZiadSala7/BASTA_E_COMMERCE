part of '../edit_profile_sheet.dart';

/// Current + new + confirm password (APP-13), sent to
/// `POST /users/change-password` through [AuthCubit.changePassword].
class ChangePasswordSheet extends StatefulWidget {
  const ChangePasswordSheet({super.key});

  @override
  State<ChangePasswordSheet> createState() => _ChangePasswordSheetState();
}

class _ChangePasswordSheetState extends State<ChangePasswordSheet> {
  final _formKey = GlobalKey<FormState>();
  final _currentController = TextEditingController();
  final _newController = TextEditingController();
  final _confirmController = TextEditingController();

  /// The server's reason (wrong current password...), shown in the sheet:
  /// a snackbar would be hidden behind it.
  String? _error;

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  void _submit() {
    setState(() => _error = null);
    if (!_formKey.currentState!.validate()) return;
    context.read<AuthCubit>().changePassword(
      _currentController.text,
      _newController.text,
    );
  }

  String? _validateCurrent(String? value, AppLocalizations l10n) =>
      (value ?? '').isEmpty ? l10n.currentPasswordRequired : null;

  String? _validateNew(String? value, AppLocalizations l10n) {
    final password = value ?? '';
    if (password.isEmpty) return l10n.passwordRequired;
    if (password.length < 8) return l10n.passwordTooShort;
    if (password == _currentController.text) {
      return l10n.newPasswordSameAsCurrent;
    }
    return null;
  }

  String? _validateConfirm(String? value, AppLocalizations l10n) {
    final confirmation = value ?? '';
    if (confirmation.isEmpty) return l10n.confirmPasswordRequired;
    if (confirmation != _newController.text) return l10n.passwordsDoNotMatch;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colorScheme = Theme.of(context).colorScheme;
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom;

    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthPasswordChanged) {
          Navigator.of(context).maybePop();
        } else if (state is AuthError) {
          setState(() => _error = state.message);
        }
      },
      builder: (context, state) {
        final isLoading = state is AuthLoading;

        return AnimatedPadding(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: EdgeInsets.only(bottom: bottomInset),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 44,
                        height: 5,
                        decoration: BoxDecoration(
                          color: colorScheme.outlineVariant,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Text(
                      l10n.changePassword,
                      style: GoogleFonts.cairo(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      l10n.changePasswordSubtitle,
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _ProfileField(
                      controller: _currentController,
                      label: l10n.currentPassword,
                      icon: Icons.lock_outline,
                      obscureText: true,
                      validator: (value) => _validateCurrent(value, l10n),
                    ),
                    const SizedBox(height: 12),
                    _ProfileField(
                      controller: _newController,
                      label: l10n.newPassword,
                      icon: Icons.lock_reset_outlined,
                      obscureText: true,
                      validator: (value) => _validateNew(value, l10n),
                    ),
                    const SizedBox(height: 12),
                    _ProfileField(
                      controller: _confirmController,
                      label: l10n.confirmNewPassword,
                      icon: Icons.lock_reset_outlined,
                      obscureText: true,
                      textInputAction: TextInputAction.done,
                      validator: (value) => _validateConfirm(value, l10n),
                      onFieldSubmitted: (_) {
                        if (!isLoading) _submit();
                      },
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 12),
                      Text(
                        _error!,
                        style: GoogleFonts.cairo(
                          fontSize: 13,
                          color: colorScheme.error,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                    const SizedBox(height: 18),
                    FilledButton.icon(
                      onPressed: isLoading ? null : _submit,
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        minimumSize: const Size.fromHeight(52),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      icon: isLoading
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.check),
                      label: Text(
                        l10n.changePassword,
                        style: GoogleFonts.cairo(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
