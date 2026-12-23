import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/providers.dart';
import '../../app/theme.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _loading = false;
  bool _obscurePassword = true;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    HapticFeedback.lightImpact();
    final t = ref.read(stringsProvider);
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    if (allowDemoLogin &&
        email == demoOwnerEmail &&
        password == demoOwnerPassword) {
      ref.read(demoModeProvider.notifier).enterDemo();
      return;
    }

    if (!ref.read(firebaseConfiguredProvider)) {
      setState(
        () => _error = allowDemoLogin
            ? t.demoCredentialsHint
            : t.firebaseNotConfiguredBody,
      );
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user == null) {
        throw Exception('Sign in returned no user.');
      }

      final tokenResult = await user.getIdTokenResult(true);
      if (tokenResult.claims?['owner'] != true) {
        await FirebaseAuth.instance.signOut();
        setState(() => _error = t.notOwnerError);
        return;
      }

      ref.invalidate(isOwnerClaimProvider);
    } on FirebaseAuthException catch (e) {
      setState(() => _error = e.message ?? e.code);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  void _signInDemo() {
    if (!allowDemoLogin) return;
    HapticFeedback.mediumImpact();
    _emailController.text = demoOwnerEmail;
    _passwordController.text = demoOwnerPassword;
    ref.read(demoModeProvider.notifier).enterDemo();
  }

  Future<void> _showForgotPasswordDialog() async {
    final t = ref.read(stringsProvider);
    final resetCtrl = TextEditingController(text: _emailController.text.trim());
    final confirmedEmail = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SalonColors.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: Text(t.resetPasswordTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              t.resetPasswordBody,
              style: const TextStyle(fontSize: 13, color: SalonColors.stone),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: resetCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: t.emailLabel),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(t.cancelButton),
          ),
          FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size(48, 44)),
            onPressed: () => Navigator.of(ctx).pop(resetCtrl.text.trim()),
            child: Text(t.sendResetLinkButton),
          ),
        ],
      ),
    );
    resetCtrl.dispose();

    if (confirmedEmail == null || !confirmedEmail.contains('@') || !mounted) {
      return;
    }

    if (!ref.read(firebaseConfiguredProvider)) {
      setState(() => _error = t.firebaseNotConfiguredBody);
      return;
    }

    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: confirmedEmail);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t.resetPasswordSent)),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (mounted) setState(() => _error = e.message ?? e.code);
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = ref.watch(localeProvider);
    final t = ref.watch(stringsProvider);
    final firebaseReady = ref.watch(firebaseConfiguredProvider);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: SalonColors.surfaceSubtle,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: const Text(
                            'BASEL · ST. JOHANN',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.4,
                              color: SalonColors.stone,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: const [
                          ButtonSegment(value: 'de', label: Text('DE')),
                          ButtonSegment(value: 'en', label: Text('EN')),
                        ],
                        selected: {locale},
                        onSelectionChanged: (set) {
                          HapticFeedback.selectionClick();
                          ref.read(localeProvider.notifier).setLocale(set.first);
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 28),
                  Row(
                    children: [
                      Container(
                        width: 58,
                        height: 58,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              SalonColors.espresso,
                              SalonColors.espressoSoft,
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: SalonColors.espresso.withValues(alpha: 0.16),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: const Icon(
                          Icons.content_cut_rounded,
                          color: SalonColors.champagne,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 14),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'COIFFEUR 4 YOU',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SalonTypography.eyebrow,
                            ),
                            SizedBox(height: 2),
                            Text(
                              'Owner Studio',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: SalonTypography.displayTitle,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    t.loginSubtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: SalonColors.stone,
                    ),
                  ),
                  const SizedBox(height: 22),

                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: SalonColors.dangerBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: SalonColors.dangerBorder),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.error_outline_rounded,
                            size: 18,
                            color: SalonColors.dangerText,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _error!,
                              style: const TextStyle(
                                fontSize: 13,
                                color: SalonColors.dangerText,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                  ],

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              t.loginTitle,
                              style: SalonTypography.sectionTitle,
                            ),
                            const SizedBox(height: 16),
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              decoration: InputDecoration(
                                labelText: t.emailLabel,
                                prefixIcon: const Icon(
                                  Icons.mail_outline_rounded,
                                  size: 20,
                                ),
                              ),
                              validator: (v) {
                                if (v == null || !v.trim().contains('@')) {
                                  return t.emailLabel;
                                }
                                return null;
                              },
                            ),
                            const SizedBox(height: 14),
                            TextFormField(
                              controller: _passwordController,
                              obscureText: _obscurePassword,
                              autofillHints: const [AutofillHints.password],
                              decoration: InputDecoration(
                                labelText: t.passwordLabel,
                                prefixIcon: const Icon(
                                  Icons.lock_outline_rounded,
                                  size: 20,
                                ),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
                                    size: 20,
                                  ),
                                ),
                              ),
                              validator: (v) {
                                if (v == null || v.isEmpty) {
                                  return t.passwordLabel;
                                }
                                return null;
                              },
                              onFieldSubmitted: (_) => _submit(),
                            ),
                            const SizedBox(height: 20),
                            FilledButton(
                              onPressed: _loading ? null : _submit,
                              child: Text(
                                _loading ? t.signingIn : t.signInButton,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                onPressed:
                                    _loading ? null : _showForgotPasswordDialog,
                                child: Text(
                                  t.forgotPasswordButton,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: SalonColors.stone,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  if (allowDemoLogin) ...[
                    const SizedBox(height: 14),

                    // Dedicated Interactive Demo Card (debug / staging only)
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: SalonColors.champagneSoft.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: SalonColors.champagne),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.auto_awesome_rounded,
                                size: 16,
                                color: SalonColors.champagneDark,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                t.demoModeBadge,
                                style: SalonTypography.eyebrow,
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            t.demoCredentialsHint,
                            style: const TextStyle(
                              fontSize: 12,
                              color: SalonColors.stone,
                            ),
                          ),
                          const SizedBox(height: 12),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              backgroundColor: SalonColors.surfaceElevated,
                              side: const BorderSide(
                                color: SalonColors.champagne,
                              ),
                            ),
                            onPressed: _loading ? null : _signInDemo,
                            icon: const Icon(
                              Icons.play_arrow_rounded,
                              size: 20,
                              color: SalonColors.champagneDark,
                            ),
                            label: Text(t.demoLoginButton),
                          ),
                        ],
                      ),
                    ),
                  ],

                  if (!firebaseReady) ...[
                    const SizedBox(height: 14),
                    Text(
                      t.firebaseNotConfiguredBody,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 11,
                        height: 1.4,
                        color: SalonColors.stoneLight,
                      ),
                    ),
                  ],

                  const SizedBox(height: 14),
                  Text(
                    t.salonSubtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: SalonColors.stoneLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
