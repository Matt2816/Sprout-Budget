import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/auth/auth_controller.dart';
import '../../core/auth/auth_repository.dart';
import '../../core/theme/sprout_colors.dart';
import '../../core/theme/sprout_fonts.dart';
import '../../shared/widgets/sprout_button.dart';
import '../../shared/widgets/sprout_form_field.dart';
import '../../shared/widgets/sprout_toast.dart';

/// Enter a reset token (self-host dev) and set a new password.
class PasswordResetScreen extends StatefulWidget {
  const PasswordResetScreen({super.key, this.selfHost = false});

  final bool selfHost;

  @override
  State<PasswordResetScreen> createState() => _PasswordResetScreenState();
}

class _PasswordResetScreenState extends State<PasswordResetScreen> {
  final _tokenController = TextEditingController();
  final _passwordController = TextEditingController();
  final _authRepository = AuthRepository();

  var _busy = false;

  @override
  void dispose() {
    _tokenController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy) return;
    final token = _tokenController.text.trim();
    final password = _passwordController.text;
    final minLength = AuthController.instance.authConfig?.minPasswordLength ?? 10;
    if (token.isEmpty || password.length < minLength) return;

    setState(() => _busy = true);
    try {
      await _authRepository.resetPassword(token: token, password: password);
      if (!mounted) return;
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Password updated',
          subtitle: 'Sign in with your new password.',
          kind: SproutToastKind.info,
        ),
      );
      context.go(widget.selfHost ? '/auth/self-host' : '/auth/cloud?mode=signin');
    } on AuthException catch (error) {
      if (!mounted) return;
      showSproutToast(
        context,
        SproutToastData(
          title: 'Could not reset password',
          subtitle: error.message,
          kind: SproutToastKind.error,
        ),
      );
    } catch (_) {
      if (!mounted) return;
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Could not reset password',
          subtitle: 'Check the token and try again.',
          kind: SproutToastKind.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sproutColors;
    final minLength = AuthController.instance.authConfig?.minPasswordLength ?? 10;

    return Scaffold(
      backgroundColor: colors.paper,
      appBar: AppBar(
        backgroundColor: colors.paper,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_rounded, color: colors.ink),
          onPressed: () => context.pop(),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            Text(
              'Reset password',
              style: SproutFonts.display(
                fontSize: 26,
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              widget.selfHost
                  ? 'Paste the one-time token from your server logs, then choose a new password.'
                  : 'Enter the reset token from your email and choose a new password.',
              style: SproutFonts.body(
                fontSize: 13,
                color: colors.inkSoft,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            SproutFormField(
              label: 'Reset token',
              child: SproutTextInput(
                controller: _tokenController,
                hintText: 'Paste token',
                textInputAction: TextInputAction.next,
              ),
            ),
            SproutFormField(
              label: 'New password',
              hint: 'At least $minLength characters',
              child: SproutTextInput(
                controller: _passwordController,
                hintText: '••••••••',
                obscureText: true,
                autocorrect: false,
                enableSuggestions: false,
                textInputAction: TextInputAction.done,
                onFieldSubmitted: (_) {
                  if (!_busy) _submit();
                },
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                SproutButton(
                  label: _busy ? 'Saving…' : 'Update password',
                  variant: SproutButtonVariant.primary,
                  onPressed: _busy ? null : _submit,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showForgotPasswordDialog(
  BuildContext context, {
  required String initialEmail,
  bool selfHost = false,
}) async {
  final emailController = TextEditingController(text: initialEmail);
  final authRepository = AuthRepository();
  var busy = false;

  await showDialog<void>(
    context: context,
    builder: (dialogContext) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Forgot password?'),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  selfHost
                      ? 'Sprout will issue a one-time reset token. On self-hosted servers, check the API logs for the token, then use “Enter reset token”.'
                      : 'We will send reset instructions if this email is registered.',
                  style: const TextStyle(fontSize: 13, height: 1.4),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(
                onPressed: busy ? null : () => Navigator.of(dialogContext).pop(),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: busy
                    ? null
                    : () async {
                        setDialogState(() => busy = true);
                        try {
                          final message = await authRepository.requestPasswordReset(
                            emailController.text,
                          );
                          if (!dialogContext.mounted) return;
                          Navigator.of(dialogContext).pop();
                          showSproutToast(
                            context,
                            SproutToastData(
                              title: 'Request sent',
                              subtitle: message,
                              kind: SproutToastKind.info,
                            ),
                          );
                        } on AuthException catch (error) {
                          if (!dialogContext.mounted) return;
                          showSproutToast(
                            context,
                            SproutToastData(
                              title: 'Could not send request',
                              subtitle: error.message,
                              kind: SproutToastKind.error,
                            ),
                          );
                        } catch (_) {
                          if (!dialogContext.mounted) return;
                          showSproutToast(
                            context,
                            const SproutToastData(
                              title: 'Could not send request',
                              kind: SproutToastKind.error,
                            ),
                          );
                        } finally {
                          if (dialogContext.mounted) {
                            setDialogState(() => busy = false);
                          }
                        }
                      },
                child: Text(busy ? 'Sending…' : 'Send'),
              ),
            ],
          );
        },
      );
    },
  );

  emailController.dispose();
}
