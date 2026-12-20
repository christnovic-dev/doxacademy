import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../core/animations.dart';
import '../../core/theme.dart';
import '../../core/theme_controller.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});
  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _name = TextEditingController();
  bool _signUp = false, _loading = false;

  SupabaseClient get _sb => Supabase.instance.client;

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    _name.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      if (_signUp) {
        await _sb.auth.signUp(
          email: _email.text.trim(),
          password: _password.text,
          data: {'full_name': _name.text.trim()},
        );
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Vérifie ta boîte mail pour confirmer ton compte.'),
            ),
          );
        }
      } else {
        await _sb.auth.signInWithPassword(
          email: _email.text.trim(),
          password: _password.text,
        );
      }
    } on AuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message)));
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _google() => _sb.auth.signInWithOAuth(OAuthProvider.google);

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.of(context).size.width >= 900;

    final form = Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _signUp ? 'Rejoins la communauté' : 'Bon retour 👋',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 8),
              Text(
                _signUp
                    ? 'Crée ton compte pour accéder aux formations.'
                    : 'Connecte-toi pour reprendre là où tu t\'es arrêté.',
                style: TextStyle(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 28),
              if (_signUp) ...[
                TextField(
                  controller: _name,
                  decoration: const InputDecoration(
                    labelText: 'Nom complet',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: _email,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  prefixIcon: Icon(Icons.mail_outline_rounded),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _password,
                obscureText: true,
                onSubmitted: (_) => _submit(),
                decoration: const InputDecoration(
                  labelText: 'Mot de passe',
                  prefixIcon: Icon(Icons.lock_outline_rounded),
                ),
              ),
              const SizedBox(height: 22),
              FilledButton(
                onPressed: _loading ? null : _submit,
                child: _loading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(_signUp ? 'Créer mon compte' : 'Se connecter'),
              ),
              const SizedBox(height: 12),
              const Row(
                children: [
                  Expanded(child: Divider()),
                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    child: Text('ou'),
                  ),
                  Expanded(child: Divider()),
                ],
              ),
              /*const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _google,
                icon: const Icon(Icons.g_mobiledata_rounded, size: 30),
                label: const Text('Continuer avec Google'),
              ),
              */
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => setState(() => _signUp = !_signUp),
                child: Text(
                  _signUp
                      ? 'J\'ai déjà un compte'
                      : 'Pas de compte ? S\'inscrire',
                ),
              ),
            ],
          ),
        ),
      ),
    );

    final brand = Container(
      decoration: const BoxDecoration(gradient: AppColors.gradient),
      padding: const EdgeInsets.all(56),
      child: Stack(
        children: [
          Positioned(
            right: -80,
            top: -80,
            child: CircleAvatar(
              radius: 170,
              backgroundColor: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Positioned(
            left: -60,
            bottom: -100,
            child: CircleAvatar(
              radius: 150,
              backgroundColor: Colors.white.withValues(alpha: 0.08),
            ),
          ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.school_rounded, color: Colors.white, size: 48),
              const SizedBox(height: 24),
              Text(
                'doxAcademy',
                style: Theme.of(context).textTheme.headlineLarge
                    ?.copyWith(color: Colors.white, fontSize: 44),
              ),
              const SizedBox(height: 16),
              Text(
                'Apprends, progresse et grandis avec la communauté.\nFormations, webinaires et annonces au même endroit.',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.9),
                  fontSize: 18,
                  height: 1.5,
                ),
              ),
            ],
          ),
        ],
      ),
    );

    return Scaffold(
      body: Stack(
        children: [
          wide
              ? Row(
                  children: [
                    Expanded(
                      flex: 5,
                      child: FadeSlideIn(
                        dx: -40,
                        dy: 0,
                        duration: const Duration(milliseconds: 700),
                        child: brand,
                      ),
                    ),
                    Expanded(
                      flex: 4,
                      child: FadeSlideIn(
                        dx: 40,
                        dy: 0,
                        delay: const Duration(milliseconds: 150),
                        duration: const Duration(milliseconds: 700),
                        child: form,
                      ),
                    ),
                  ],
                )
              : FadeSlideIn(child: form),
          const Positioned(
            top: 12,
            right: 12,
            child: SafeArea(child: ThemeToggleButton()),
          ),
        ],
      ),
    );
  }
}
