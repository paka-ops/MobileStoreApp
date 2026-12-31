import 'package:flutter/material.dart';

import 'package:mobile_store_app/features/auth/widgets/login_form.dart';
import 'package:mobile_store_app/shared/widgets/layout/auth_hero_shell.dart';

/// ============================================================================
/// LOGIN SCREEN — écran de connexion (route « /login »).
///
/// Identité « sombre professionnelle » (cf. `AuthPalette`) :
///   AuthHeroShell (fond graphite, emblème 3D « store icon »)
///   → barre haute : retour + signature
///   → « Connexion » + consigne
///   → panneau graphite contenant [LoginForm]
///   → mention légale
///
/// La logique vit dans [LoginController] (via `LoginForm`), la navigation et
/// les messages dans `LoginForm` : cet écran ne fait que composer.
/// ============================================================================
class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final bool canPop = ModalRoute.of(context)?.canPop ?? false;

    return AuthHeroShell(
      emblem: const AuthStoreEmblem(size: 96),
      topLeading:
          canPop ? const AuthHeroBackButton() : const AuthHeroBrandMark(),
      heroSpaceFactor: 0.10,
      contentPadding: kAuthScreenPadding,
      title: "Connexion",
      subtitle: "Entrez vos identifiants pour accéder à votre boutique.",
      child: const AuthPanel(child: LoginForm()),
      legalText: AuthLegalText.defaultText,
    );
  }
}
