import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/settings_group.dart';
import '../../shared/widgets/sprout_button.dart';
import '../../shared/widgets/sprout_form_field.dart';
import '../../shared/widgets/sprout_toast.dart';
import '../../shared/widgets/sprout_wordmark.dart';
import 'password_reset_screen.dart';

/// Cloud signup / sign-in — DESIGN.md §10 screen 1a + auth.
class CloudAuthScreen extends StatefulWidget {
  const CloudAuthScreen({super.key, this.signIn = false});

  final bool signIn;

  @override
  State<CloudAuthScreen> createState() => _CloudAuthScreenState();
}

class _CloudAuthScreenState extends State<CloudAuthScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _nameController = TextEditingController();

  var _isSignIn = false;
  var _busy = false;

  @override
  void initState() {
    super.initState();
    _isSignIn = widget.signIn;
    AuthController.instance.prepareForCloudAuth();
    AuthController.instance.loadAuthConfig();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    setState(() => _busy = true);

    final auth = AuthController.instance;
    final ok = _isSignIn
        ? await auth.signInCloud(
            email: _emailController.text,
            password: _passwordController.text,
          )
        : await auth.signUpCloud(
            email: _emailController.text,
            password: _passwordController.text,
            displayName: _nameController.text,
          );

    if (!mounted) return;
    setState(() => _busy = false);

    if (ok) {
      TextInput.finishAutofillContext(shouldSave: true);
      context.go('/');
      return;
    }

    TextInput.finishAutofillContext(shouldSave: false);

    showSproutToast(
      context,
      const SproutToastData(
        title: 'Could not continue',
        subtitle: 'Check your email and password (8+ characters to sign up).',
        kind: SproutToastKind.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: colors.ink),
          onPressed: () => context.canPop() ? context.pop() : context.go('/welcome'),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            const Center(child: SproutWordmark(compact: true, showTagline: false)),
            const SizedBox(height: 24),
            Text(
              _isSignIn ? 'Sign in' : 'Create your account',
              style: SproutFonts.display(
                fontSize: 26,
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Your budget runs on Sprout Cloud — same app, no server setup.',
              style: SproutFonts.body(
                fontSize: 13,
                color: colors.inkSoft,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            const ModeBanner(
              title: 'Sprout Cloud',
              subtitle: 'managed hosting, always-on connectivity.',
            ),
            AutofillGroup(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!_isSignIn)
                    SproutFormField(
                      label: 'Name',
                      child: SproutTextInput(
                        controller: _nameController,
                        hintText: 'Alex Chen',
                        keyboardType: TextInputType.name,
                        autofillHints: const [AutofillHints.name],
                        textInputAction: TextInputAction.next,
                      ),
                    ),
                  SproutFormField(
                    label: 'Email',
                    child: SproutTextInput(
                      controller: _emailController,
                      hintText: 'you@example.com',
                      keyboardType: TextInputType.emailAddress,
                      autofillHints: const [AutofillHints.email],
                      textInputAction: TextInputAction.next,
                    ),
                  ),
                  SproutFormField(
                    label: 'Password',
                    hint: _isSignIn
                        ? null
                        : 'At least ${AuthController.instance.authConfig?.minPasswordLength ?? 10} characters',
                    child: SproutTextInput(
                      controller: _passwordController,
                      hintText: '••••••••',
                      obscureText: true,
                      autocorrect: false,
                      enableSuggestions: false,
                      autofillHints: [
                        _isSignIn
                            ? AutofillHints.password
                            : AutofillHints.newPassword,
                      ],
                      textInputAction: TextInputAction.done,
                      onFieldSubmitted: (_) {
                        if (!_busy) _submit();
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                SproutButton(
                  label: _busy
                      ? 'Please wait…'
                      : (_isSignIn ? 'Sign in' : 'Create account'),
                  variant: SproutButtonVariant.primary,
                  onPressed: _busy ? null : _submit,
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (_isSignIn) ...[
              Center(
                child: GestureDetector(
                  onTap: _busy
                      ? null
                      : () => showForgotPasswordDialog(
                            context,
                            initialEmail: _emailController.text,
                          ),
                  child: Text(
                    'Forgot password?',
                    style: SproutFonts.body(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: colors.navy,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            Center(
              child: GestureDetector(
                onTap: () => setState(() => _isSignIn = !_isSignIn),
                child: Text.rich(
                  TextSpan(
                    style: SproutFonts.body(
                      fontSize: 13,
                      color: colors.inkSoft,
                    ),
                    children: [
                      TextSpan(
                        text: _isSignIn
                            ? 'New to Sprout? '
                            : 'Already have an account? ',
                      ),
                      TextSpan(
                        text: _isSignIn ? 'Create account' : 'Sign in',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: colors.navy,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: GestureDetector(
                onTap: () => context.push('/auth/self-host'),
                child: Text(
                  'Using your own server instead?',
                  style: SproutFonts.body(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: colors.slate,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
