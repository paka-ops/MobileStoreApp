import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/services/sound_service.dart';
import 'package:mobile_store_app/features/auth/controllers/login_controller.dart';
import 'package:mobile_store_app/features/auth/signup_screen.dart';
import 'package:mobile_store_app/features/stores/stores_screen.dart';
import 'package:mobile_store_app/shared/widgets/layout/auth_hero_shell.dart';
import 'package:mobile_store_app/utils/message.dart';

/// ============================================================================
/// LOGIN FORM — formulaire de connexion (identifiant + mot de passe).
///
/// Composition (posée dans le `AuthPanel` de `LoginScreen`) :
///   champ « Nom d'utilisateur » · 14 px · champ « Mot de passe » (œil)
///   · 24 px · CTA accent « Se connecter »
///   · 12 px · CTA secondaire bordé « Créer un compte »
///
/// Style des champs : `authInputDecoration` (surface graphite, bordure 1 px,
/// focus bleu accent) — identique aux champs du parcours d'inscription.
///
/// Comportements conservés :
///   • champs et bouton désactivés pendant l'appel (`isLoading`)
///   • bascule d'affichage du mot de passe
///   • succès → `Navigator.pushReplacement` vers la liste des boutiques
///     (`WelcomeScreen(stores, userType)`)
///   • refus → message « Identifiants incorrects »
/// ============================================================================
class LoginForm extends StatefulWidget {
  const LoginForm({super.key});

  @override
  State<LoginForm> createState() => _LoginFormState();
}

class _LoginFormState extends State<LoginForm> {
  final LoginController _controller = LoginController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    final LoginResult? result = await _controller.submit(context);

    // Écran démonté pendant l'appel.
    if (!mounted) return;

    // Tentative ignorée (une connexion était déjà en cours).
    if (result == null) return;

    if (result.success) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => WelcomeScreen(
            stores: result.stores,
            userType: result.userType,
          ),
        ),
      );
    } else {
      showErrorMessage("Identifiants incorrects", context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Form(
          key: _controller.formKey,
          child: Column(
            children: [
              TextFormField(
                controller: _controller.usernameController,
                enabled: !_controller.isLoading,
                textInputAction: TextInputAction.next,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: AuthPalette.textPrimary,
                ),
                decoration: authInputDecoration(
                  label: "Nom d'utilisateur",
                  icon: Icons.person_outline_rounded,
                ),
              ),
              const SizedBox(height: kAuthFieldGap),
              TextFormField(
                controller: _controller.passwordController,
                enabled: !_controller.isLoading,
                obscureText: _controller.isObscured,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: AuthPalette.textPrimary,
                ),
                decoration: authInputDecoration(
                  label: "Mot de passe",
                  icon: Icons.lock_outline_rounded,
                  suffix: IconButton(
                    enableFeedback: false,
                    icon: Icon(
                      _controller.isObscured
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                      color: AuthPalette.textTertiary,
                      size: 19,
                    ),
                    onPressed: SoundService.press(_controller.toggleObscured),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              AuthPrimaryButton(
                label: "Se connecter",
                isLoading: _controller.isLoading,
                onPressed: _handleLogin,
              ),
              const SizedBox(height: 12),
              AuthSecondaryButton(
                label: "Créer un compte",
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const EmployerFormPage(),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
