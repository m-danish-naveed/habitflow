import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../theme/app_colors.dart';
import '../../utils/validators.dart';
import '../../widgets/app_text_field.dart';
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

    return Scaffold(
      // Transparent so it blends with the page, and no title.
      appBar: AppBar(backgroundColor: Colors.transparent),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _sent ? _buildSuccess(context) : _buildForm(context, isLoading),
          ),
        ),
      ),
    );
  }

  /// The email form, shown until the reset request is accepted.
  Widget _buildForm(BuildContext context, bool isLoading) {
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Reset password',
            style: textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            "Enter your email and we'll send you a link to reset your password",
            style: textTheme.bodyMedium?.copyWith(color: subtitleColor),
          ),
          const SizedBox(height: 32),
          AppTextField(
            controller: _emailController,
            label: 'Email',
            prefixIcon: Icons.email_outlined,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            validator: Validators.email,
            onFieldSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 24),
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
    final TextTheme textTheme = Theme.of(context).textTheme;
    final Color subtitleColor = Theme.of(context).colorScheme.onSurfaceVariant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: Container(
            width: 88,
            height: 88,
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(28),
            ),
            child: const Icon(
              Icons.mark_email_read_rounded,
              color: AppColors.primary,
              size: 44,
            ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          'Check your inbox',
          style: textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Text(
          'If an account exists for $_sentEmail, a reset link is on its way. '
          'Check your spam folder too.',
          style: textTheme.bodyMedium?.copyWith(color: subtitleColor),
        ),
        const SizedBox(height: 32),
        PrimaryButton(
          label: 'Back to login',
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
    );
  }
}
