import 'package:flutter/material.dart';

import 'package:mobile_store_app/features/auth/widgets/login_form.dart';
import 'package:mobile_store_app/shared/widgets/layout/auth_hero_shell.dart';

/// ============================================================================
/// LOGIN SCREEN — écran de connexion (route « /login »).
///
/// Mise en page « héro immersif » (maquette de référence) avec la palette de la
/// page boutique :
///   AuthHeroShell (illustration voilée lavande/violet)
///   → barre haute : retour + bascule de thème
///   → « Connexion » + consigne
///   → panneau de verre dépoli contenant [LoginForm]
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
      emblem: const AuthStoreEmblem(size: 104),
      topLeading:
          canPop ? const AuthHeroBackButton() : const AuthHeroBrandMark(),
      topTrailing: const AuthHeroThemeToggle(),
      heroSpaceFactor: 0.12,
      contentPadding: const EdgeInsets.symmetric(horizontal: 20),
      title: "Connexion",
      subtitle: "Entrez vos identifiants pour accéder à votre boutique.",
      child: const AuthGlassPanel(child: LoginForm()),
      legalText: AuthLegalText.defaultText,
    );
  }
}
