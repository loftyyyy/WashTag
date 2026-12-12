import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../core/services/auth_provider.dart';
import '../../core/widgets/app_logo.dart';
import '../../core/widgets/app_widgets.dart';

class StaffLoginScreen extends StatefulWidget {
  const StaffLoginScreen({super.key});

  @override
  State<StaffLoginScreen> createState() => _StaffLoginScreenState();
}

class _StaffLoginScreenState extends State<StaffLoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _obscure = true;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    await auth.signInWithEmail(_email.text.trim(), _password.text);
    if (!mounted || !auth.isSignedIn) return;
    context.go(auth.isAdmin ? '/admin' : '/staff/orders');
  }

  Future<void> _google() async {
    FocusScope.of(context).unfocus();
    final auth = context.read<AuthProvider>();
    await auth.signInWithGoogle();
    if (!mounted || !auth.isSignedIn) return;
    context.go(auth.isAdmin ? '/admin' : '/staff/orders');
  }

  Future<void> _forgotPassword() async {
    final email = _email.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Enter your email first.')));
      return;
    }
    try {
      await context.read<AuthProvider>().sendPasswordReset(email);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Password reset email sent.')),
      );
    } catch (_) {
      // The provider exposes the error above the form.
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final auth = context.watch<AuthProvider>();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 24),
                    const AppLogo(height: 34),
                    const SizedBox(height: 36),
                    Text('Staff login', style: theme.textTheme.headlineMedium),
                    const SizedBox(height: 6),
                    Text(
                      'For shop staff and admins only.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: AppColors.muted,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.accentSoft,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.lock_outline,
                            size: 20,
                            color: AppColors.accentText,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Staff portal. Admin and staff access only.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: AppColors.accentText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    if (auth.errorMessage != null) ...[
                      CalloutBox(
                        tone: AppPillTone.warning,
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(Icons.info_outline, size: 18),
                            const SizedBox(width: 8),
                            Expanded(child: Text(auth.errorMessage!)),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                    LabeledField(
                      label: 'Email',
                      child: TextFormField(
                        controller: _email,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        decoration: const InputDecoration(
                          hintText: 'you@example.com',
                        ),
                        validator: (value) => (value ?? '').trim().isEmpty
                            ? 'Enter your email.'
                            : null,
                      ),
                    ),
                    const SizedBox(height: 16),
                    LabeledField(
                      label: 'Password',
                      child: TextFormField(
                        controller: _password,
                        obscureText: _obscure,
                        autofillHints: const [AutofillHints.password],
                        decoration: InputDecoration(
                          hintText: 'Your password',
                          suffixIcon: IconButton(
                            tooltip: _obscure
                                ? 'Show password'
                                : 'Hide password',
                            onPressed: () =>
                                setState(() => _obscure = !_obscure),
                            icon: Icon(
                              _obscure
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              size: 20,
                            ),
                          ),
                        ),
                        validator: (value) => (value ?? '').isEmpty
                            ? 'Enter your password.'
                            : null,
                        onFieldSubmitted: (_) => _submit(),
                      ),
                    ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: auth.busy ? null : _forgotPassword,
                        child: const Text('Forgot password?'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    AppPrimaryButton(
                      'Log in',
                      busy: auth.busy,
                      onPressed: _submit,
                    ),
                    if (!kIsWeb) ...[
                      const SizedBox(height: 12),
                      AppOutlinedButton(
                        'Continue with Google',
                        onPressed: auth.busy ? null : _google,
                        icon: Icons.g_mobiledata,
                      ),
                    ] else ...[
                      const SizedBox(height: 12),
                      Text(
                        'Google sign-in is available in the mobile app. '
                        'Use email and password on web.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
