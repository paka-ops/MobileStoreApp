import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/constants/app_spacing.dart';
import 'package:mobile_store_app/core/services/sound_service.dart';
import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/core/widgets/inputs/app_text_field.dart';
import 'package:mobile_store_app/features/auth/controllers/login_controller.dart';
import 'package:mobile_store_app/features/auth/signup_screen.dart';
import 'package:mobile_store_app/features/stores/stores_screen.dart';
import 'package:mobile_store_app/shared/widgets/layout/auth_hero_shell.dart';
import 'package:mobile_store_app/utils/message.dart';

/// ============================================================================
/// LOGIN FORM — formulaire de connexion (identifiant + mot de passe).
///
/// Posé dans le `AuthPanel` de `LoginScreen`, il n'utilise que les primitives
/// du design system :
///   `AppTextField` (champ « Nom d'utilisateur »)
///   · `Spacing.smd` · `AppTextField` (mot de passe, œil, focus violet)
///   · `Spacing.xl` · `AuthPrimaryButton` (= `AppButton.primary`)
///   · `Spacing.smd` · `AuthSecondaryButton` (= `AppButton.secondary`)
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
    final DashColors c = DashColors(context);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return Form(
          key: _controller.formKey,
          child: Column(
            children: [
              AppTextField(
                controller: _controller.usernameController,
                label: "Nom d'utilisateur",
                icon: Icons.person_outline_rounded,
                enabled: !_controller.isLoading,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: Spacing.smd),
              AppTextField(
                controller: _controller.passwordController,
                label: "Mot de passe",
                icon: Icons.lock_outline_rounded,
                obscure: _controller.isObscured,
                enabled: !_controller.isLoading,
                suffix: IconButton(
                  enableFeedback: false,
                  icon: Icon(
                    _controller.isObscured
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: c.textSecondary,
                    size: 20,
                  ),
                  onPressed: SoundService.press(_controller.toggleObscured),
                ),
              ),
              const SizedBox(height: Spacing.xl),
              AuthPrimaryButton(
                label: "Se connecter",
                isLoading: _controller.isLoading,
                onPressed: _handleLogin,
              ),
              const SizedBox(height: Spacing.smd),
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
