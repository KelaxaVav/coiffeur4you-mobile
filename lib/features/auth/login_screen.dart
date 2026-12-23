import 'package:firebase_auth/firebase_auth.dart';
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
    final t = ref.read(stringsProvider);
    final email = _emailController.text.trim().toLowerCase();
    final password = _passwordController.text;

    // Allow built-in demo credentials to sign in immediately without Firebase
    if (email == demoOwnerEmail && password == demoOwnerPassword) {
      ref.read(demoModeProvider.notifier).enterDemo();
      return;
    }

    if (!ref.read(firebaseConfiguredProvider)) {
      setState(() => _error = t.demoCredentialsHint);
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

      // Force token refresh to inspect `owner: true` custom claim
      final tokenResult = await user.getIdTokenResult(true);
      if (tokenResult.claims?['owner'] != true) {
        await FirebaseAuth.instance.signOut();
        setState(() => _error = t.notOwnerError);
        return;
      }

      // Invalidate claim provider so HomeShell mounts cleanly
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
    _emailController.text = demoOwnerEmail;
    _passwordController.text = demoOwnerPassword;
    ref.read(demoModeProvider.notifier).enterDemo();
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
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'de', label: Text('DE')),
                        ButtonSegment(value: 'en', label: Text('EN')),
                      ],
                      selected: {locale},
                      onSelectionChanged: (set) {
                        ref.read(localeProvider.notifier).setLocale(set.first);
                      },
                    ),
                  ),
                  const SizedBox(height: 24),
                  Container(
                    width: 64,
                    height: 64,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: SalonColors.espresso,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.content_cut_rounded,
                      color: SalonColors.champagne,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'COIFFEUR 4 YOU',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 2.2,
                      color: SalonColors.champagneDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t.loginTitle,
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w600,
                      color: SalonColors.espresso,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    t.loginSubtitle,
                    style: const TextStyle(
                      fontSize: 14,
                      height: 1.45,
                      color: SalonColors.stone,
                    ),
                  ),
                  const SizedBox(height: 24),

                  if (!firebaseReady) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: SalonColors.amberBg,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: SalonColors.champagne,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.firebaseNotConfiguredTitle,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              color: SalonColors.amberText,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            t.firebaseNotConfiguredBody,
                            style: const TextStyle(
                              fontSize: 13,
                              height: 1.4,
                              color: SalonColors.amberText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                  ],

                  if (_error != null) ...[
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: SalonColors.dangerBg,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          fontSize: 13,
                          color: SalonColors.dangerText,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Form(
                        key: _formKey,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TextFormField(
                              controller: _emailController,
                              keyboardType: TextInputType.emailAddress,
                              autofillHints: const [AutofillHints.email],
                              decoration: InputDecoration(
                                labelText: t.emailLabel,
                                prefixIcon: const Icon(Icons.email_outlined),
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
                                prefixIcon: const Icon(Icons.lock_outline),
                                suffixIcon: IconButton(
                                  onPressed: () => setState(
                                    () => _obscurePassword = !_obscurePassword,
                                  ),
                                  icon: Icon(
                                    _obscurePassword
                                        ? Icons.visibility_outlined
                                        : Icons.visibility_off_outlined,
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
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: _loading ? null : _signInDemo,
                              icon: const Icon(
                                Icons.play_circle_outline,
                                size: 18,
                                color: SalonColors.champagneDark,
                              ),
                              label: Text(t.demoLoginButton),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              t.demoCredentialsHint,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 12,
                                color: SalonColors.stone,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    t.salonSubtitle,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      color: SalonColors.stone,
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
