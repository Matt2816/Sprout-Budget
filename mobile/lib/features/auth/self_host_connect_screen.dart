import 'package:flutter/foundation.dart' show kIsWeb;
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

/// Self-host onboarding — server URL, transport safety, register/login.
class SelfHostConnectScreen extends StatefulWidget {
  const SelfHostConnectScreen({super.key});

  @override
  State<SelfHostConnectScreen> createState() => _SelfHostConnectScreenState();
}

class _SelfHostConnectScreenState extends State<SelfHostConnectScreen> {
  final _urlController = TextEditingController(
    text: kIsWeb ? 'http://localhost:8080' : 'https://sprout.home',
  );
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _setupTokenController = TextEditingController();

  var _step = _SelfHostStep.url;
  var _busy = false;
  var _cleartextAcknowledged = false;
  var _showSelfHostInfo = false;
  var _usesCleartextHttp = false;

  @override
  void dispose() {
    _urlController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _setupTokenController.dispose();
    super.dispose();
  }

  bool get _canProceedFromTransportStep =>
      !_usesCleartextHttp || _cleartextAcknowledged;

  Future<void> _testConnection() async {
    if (_busy) return;
    setState(() => _busy = true);

    final ok = await AuthController.instance
        .testSelfHostConnection(_urlController.text);

    if (!mounted) return;

    final serverUrl = AuthController.instance.serverUrl ?? _urlController.text;
    final uri = Uri.tryParse(
      serverUrl.startsWith('http') ? serverUrl : 'https://$serverUrl',
    );
    final isHttp = uri?.scheme == 'http';

    setState(() {
      _busy = false;
      if (ok) {
        _usesCleartextHttp = isHttp;
        _cleartextAcknowledged = false;
        _step = isHttp ? _SelfHostStep.transport : _SelfHostStep.auth;
      }
    });

    if (!ok) {
      showSproutToast(
        context,
        const SproutToastData(
          title: 'Connection failed',
          subtitle: 'Enter a valid server URL and try again.',
          kind: SproutToastKind.error,
        ),
      );
    }
  }

  Future<void> _signIn() async {
    if (_busy) return;
    if (_step == _SelfHostStep.transport && !_canProceedFromTransportStep) {
      return;
    }
    setState(() => _busy = true);

    final ok = await AuthController.instance.authenticateSelfHost(
      email: _emailController.text,
      password: _passwordController.text,
      setupToken: _setupTokenController.text.trim().isEmpty
          ? null
          : _setupTokenController.text.trim(),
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
        title: 'Could not sign in',
        subtitle: 'Check your email and password.',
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
          onPressed: () {
            if (_step == _SelfHostStep.url) {
              context.canPop() ? context.pop() : context.go('/welcome');
            } else if (_step == _SelfHostStep.transport) {
              setState(() => _step = _SelfHostStep.url);
            } else {
              setState(() {
                _step = _usesCleartextHttp
                    ? _SelfHostStep.transport
                    : _SelfHostStep.url;
              });
            }
          },
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          children: [
            const Center(child: SproutWordmark(compact: true, showTagline: false)),
            const SizedBox(height: 24),
            Text(
              switch (_step) {
                _SelfHostStep.url => 'Connect your server',
                _SelfHostStep.transport => 'Unencrypted connection',
                _SelfHostStep.auth => 'Sign in to your server',
              },
              style: SproutFonts.display(
                fontSize: 26,
                fontWeight: FontWeight.w600,
                color: colors.ink,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              switch (_step) {
                _SelfHostStep.url =>
                  'Point Sprout at your self-hosted instance — NAS, VM, or Docker Compose.',
                _SelfHostStep.transport =>
                  'This server uses HTTP without TLS. Credentials and data travel in cleartext on your network.',
                _SelfHostStep.auth =>
                  'Create an account on first launch, or sign in if you already registered on this server.',
              },
              style: SproutFonts.body(
                fontSize: 13,
                color: colors.inkSoft,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20),
            const ModeBanner(
              title: 'Self-hosted',
              subtitle: 'your PostgreSQL, your rules.',
              selfHost: true,
            ),
            switch (_step) {
              _SelfHostStep.url => _buildUrlStep(colors),
              _SelfHostStep.transport => _buildTransportStep(colors),
              _SelfHostStep.auth => _buildAuthStep(colors),
            },
          ],
        ),
      ),
    );
  }

  Widget _buildUrlStep(SproutColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SproutFormField(
          label: 'Server URL',
          hint: 'Use https:// in production — http:// only for local dev',
          child: SproutTextInput(
            controller: _urlController,
            hintText: 'https://sprout.home',
            keyboardType: TextInputType.url,
          ),
        ),
        Row(
          children: [
            SproutButton(
              label: _busy ? 'Testing…' : 'Test connection',
              variant: SproutButtonVariant.primary,
              onPressed: _busy ? null : _testConnection,
            ),
          ],
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onTap: () => setState(() => _showSelfHostInfo = !_showSelfHostInfo),
          child: Text(
            'What is self-hosting?',
            style: SproutFonts.body(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: colors.navy,
            ),
          ),
        ),
        if (_showSelfHostInfo) ...[
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: colors.hair),
            ),
            child: Text(
              'Self-hosting means Sprout runs on hardware you control. '
              'Your transactions stay in your PostgreSQL database. '
              'Optional Relay adds push notifications and remote access.',
              style: SproutFonts.body(
                fontSize: 12,
                color: colors.inkSoft,
                height: 1.45,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTransportStep(SproutColors colors) {
    final serverUrl = AuthController.instance.serverUrl ?? _urlController.text;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: colors.expenseTint,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: colors.expense.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.warning_amber_rounded, size: 18, color: colors.expense),
                  const SizedBox(width: 8),
                  Text(
                    'Not using HTTPS',
                    style: SproutFonts.body(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: colors.expense,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                serverUrl,
                style: SproutFonts.mono(
                  fontSize: 11,
                  color: colors.ink,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Prefer HTTPS with a trusted certificate on your server. '
                'Only continue with HTTP on a trusted local network.',
                style: SproutFonts.body(
                  fontSize: 12,
                  color: colors.inkSoft,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SettingsRow(
          icon: Icons.lock_open_rounded,
          iconBackground: colors.expenseTint,
          iconForeground: colors.expense,
          label: 'I understand — use cleartext for local dev',
          trailing: Switch.adaptive(
            value: _cleartextAcknowledged,
            activeTrackColor: colors.navy.withValues(alpha: 0.45),
            activeThumbColor: colors.navy,
            onChanged: (value) => setState(() => _cleartextAcknowledged = value),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            SproutButton(
              label: 'Continue',
              variant: SproutButtonVariant.primary,
              onPressed: _canProceedFromTransportStep
                  ? () => setState(() => _step = _SelfHostStep.auth)
                  : null,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildAuthStep(SproutColors colors) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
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
              if (AuthController.instance.authConfig?.setupRequired == true)
                SproutFormField(
                  label: 'Setup token',
                  hint: 'From server logs on first boot',
                  child: SproutTextInput(
                    controller: _setupTokenController,
                    hintText: 'Paste setup token',
                    textInputAction: TextInputAction.next,
                  ),
                ),
              SproutFormField(
                label: 'Password',
                child: SproutTextInput(
                  controller: _passwordController,
                  hintText: '••••••••',
                  obscureText: true,
                  autocorrect: false,
                  enableSuggestions: false,
                  autofillHints: const [AutofillHints.password],
                  textInputAction: TextInputAction.done,
                  onFieldSubmitted: (_) {
                    if (!_busy) _signIn();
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
              label: _busy ? 'Signing in…' : 'Sign in',
              variant: SproutButtonVariant.primary,
              onPressed: _busy ? null : _signIn,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Center(
          child: GestureDetector(
            onTap: _busy
                ? null
                : () => showForgotPasswordDialog(
                      context,
                      initialEmail: _emailController.text,
                      selfHost: true,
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
        Center(
          child: GestureDetector(
            onTap: () => context.push('/auth/reset-password?selfHost=1'),
            child: Text(
              'Enter reset token',
              style: SproutFonts.body(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: colors.slate,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

enum _SelfHostStep { url, transport, auth }
