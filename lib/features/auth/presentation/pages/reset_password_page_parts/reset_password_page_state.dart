part of '../reset_password_page.dart';

class _ResetPasswordPageState extends State<ResetPasswordPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _tokenController;
  late final TextEditingController _emailController;

  /// The email comes from the forgot-password screen; ask for it only when
  /// the page was opened without one (the server needs it with the code).
  late final bool _askForEmail;
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tokenController = TextEditingController(
      text: widget.arguments?.token ?? '',
    );
    final email = widget.arguments?.email.trim() ?? '';
    _emailController = TextEditingController(text: email);
    _askForEmail = email.isEmpty;
  }

  @override
  void dispose() {
    _tokenController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  /// Asks the server for a new code (APP-25). The previous code stops
  /// working, so the field is cleared.
  void _resendCode() {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _formKey.currentState?.validate();
      return;
    }
    _tokenController.clear();
    context.read<AuthCubit>().forgotPassword(email);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    context.read<AuthCubit>().resetPassword(
      email: _emailController.text.trim(),
      token: _tokenController.text.trim(),
      newPassword: _passwordController.text,
    );
  }

  @override
  Widget build(BuildContext context) {
    final localizations = AppLocalizations.of(context)!;

    return BlocConsumer<AuthCubit, AuthState>(
      listener: (context, state) {
        if (state is AuthPasswordResetEmailSent) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.message)));
        }

        if (state is AuthPasswordReset) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.message)));
          context.go(AppRoutes.login);
        }

        if (state is AuthError) {
          ScaffoldMessenger.of(
            context,
          ).showSnackBar(SnackBar(content: Text(state.message)));
        }
      },
      builder: (context, state) {
        return AuthPageScaffold(
          showBackButton: true,
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 24),
                AuthPageHeading(
                  title: localizations.resetPasswordTitle,
                  subtitle: localizations.resetPasswordSubtitle,
                ),
                if (!_askForEmail) ...[
                  const SizedBox(height: 10),
                  Text(
                    localizations.resetCodeSentTo(_emailController.text),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
                const SizedBox(height: 26),
                if (_askForEmail) ...[
                  AuthTextField(
                    controller: _emailController,
                    hintText: localizations.emailHint,
                    keyboardType: TextInputType.emailAddress,
                    validator: (value) =>
                        AuthValidators.email(value, localizations),
                    prefixIcon: const Icon(
                      Icons.email_outlined,
                      color: Color(0xFF9CA0B6),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                AuthTextField(
                  controller: _tokenController,
                  hintText: localizations.resetTokenHint,
                  keyboardType: TextInputType.number,
                  inputFormatters: [
                    FilteringTextInputFormatter.digitsOnly,
                    LengthLimitingTextInputFormatter(6),
                  ],
                  validator: (value) {
                    if ((value ?? '').trim().length != 6) {
                      return localizations.resetTokenRequired;
                    }
                    return null;
                  },
                  prefixIcon: const Icon(
                    Icons.key_outlined,
                    color: Color(0xFF9CA0B6),
                  ),
                ),
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: TextButton(
                    onPressed: state is AuthLoading ? null : _resendCode,
                    child: Text(localizations.resendCodeAction),
                  ),
                ),
                const SizedBox(height: 14),
                AuthTextField(
                  controller: _passwordController,
                  hintText: localizations.passwordHint,
                  obscureText: true,
                  validator: (value) =>
                      AuthValidators.password(value, localizations),
                  prefixIcon: const Icon(
                    Icons.lock_outline,
                    color: Color(0xFF9CA0B6),
                  ),
                ),
                const SizedBox(height: 14),
                AuthTextField(
                  controller: _confirmPasswordController,
                  hintText: localizations.confirmPasswordHint,
                  obscureText: true,
                  textInputAction: TextInputAction.done,
                  validator: (value) => AuthValidators.confirmPassword(
                    value,
                    _passwordController.text,
                    localizations,
                  ),
                  prefixIcon: const Icon(
                    Icons.lock_outline,
                    color: Color(0xFF9CA0B6),
                  ),
                ),
                const SizedBox(height: 30),
                AuthPrimaryButton(
                  label: localizations.resetPasswordButton,
                  isLoading: state is AuthLoading,
                  onPressed: _submit,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
