import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_spacing.dart';
import '../../theme/app_tokens.dart';
import '../../utils/validators.dart';
import '../../widgets/app_text_field.dart';
import '../../widgets/brand_mark.dart';
import '../../widgets/primary_button.dart';

/// Asks for an email and sends a Firebase password-reset link.
class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _emailController = TextEditingController();

  // Flips the page to the success view once the request is accepted.
  bool _sent = false;
  String _sentEmail = '';

  @override
  void initState() {
    super.initState();
    // Drop any error left behind by another screen once this page is visible.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      context.read<AuthProvider>().clearError();
    });
  }

  @override
  void dispose() {
    // Controllers hold resources, so always free them with the widget.
    _emailController.dispose();
    super.dispose();
  }

  /// Validates the email, then asks AuthProvider to send the reset link.
  Future<void> _submit() async {
    FocusScope.of(context).unfocus(); // Hide the keyboard first.

    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }

    final AuthProvider authProvider = context.read<AuthProvider>();
    final String email = _emailController.text.trim();
    final bool ok = await authProvider.sendPasswordReset(email);

    if (!mounted) {
      return;
    }
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            authProvider.errorMessage ??
                'Something went wrong. Please try again.',
          ),
        ),
      );
      return;
    }

    setState(() {
      _sentEmail = email;
      _sent = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isLoading = context.watch<AuthProvider>().isLoading;
    final AppTokens tokens = context.tokens;

    return Scaffold(
      backgroundColor: tokens.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            Insets.screenH,
            Gap.x24,
            Insets.screenH,
            Gap.x32,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Align(
                alignment: Alignment.centerLeft,
                child: Wordmark(size: 26),
              ),
              const SizedBox(height: Gap.x32),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                child: _sent
                    ? _buildSuccess(context)
                    : _buildForm(context, isLoading),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// The email form, shown until the reset request is accepted.
  Widget _buildForm(BuildContext context, bool isLoading) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Reset password.', style: textTheme.headlineMedium),
          const SizedBox(height: Gap.x8),
          Text(
            "Enter your email and we'll send you a link to reset your password.",
            style: textTheme.bodyLarge?.copyWith(color: tokens.inkMuted),
          ),
          const SizedBox(height: Gap.x32),
          AppTextField(
            controller: _emailController,
            label: 'Email',
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            validator: Validators.email,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: Gap.x24),
          PrimaryButton(
            label: 'Send reset link',
            isLoading: isLoading,
            onPressed: _submit,
          ),
        ],
      ),
    );
  }

  /// Confirmation view. It never says whether the email exists:
  /// that way nobody can use this screen to discover registered accounts.
  Widget _buildSuccess(BuildContext context) {
    final AppTokens tokens = context.tokens;
    final TextTheme textTheme = Theme.of(context).textTheme;

    return Column(
      key: const ValueKey<String>('reset-sent'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Icon(
            Icons.mark_email_read_outlined,
            size: 32,
            color: tokens.primary,
          ),
        ),
        const SizedBox(height: Gap.x16),
        Text('Check your inbox.', style: textTheme.headlineMedium),
        const SizedBox(height: Gap.x8),
        Text(
          'If an account exists for $_sentEmail, a reset link is on its way. '
          'Check your spam folder too.',
          style: textTheme.bodyLarge?.copyWith(color: tokens.inkMuted),
        ),
        const SizedBox(height: Gap.x32),
        PrimaryButton(
          label: 'Back to login',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
