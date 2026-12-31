import 'package:flutter/material.dart';

import 'package:mobile_store_app/features/auth/widgets/login_form.dart';
import 'package:mobile_store_app/shared/widgets/layout/auth_hero_shell.dart';

/// ============================================================================
/// LOGIN SCREEN — écran de connexion (route « /login »).
///
/// Composition alignée sur `store_detail_screen.dart` :
///   AuthHeroShell (fond lavande du design system + pastille emblème 3D)
///   → barre haute : retour + bascule clair / sombre
///   → « Connexion » (h1) + consigne (subtitle)
///   → `AuthPanel` = `AppCard` (rayon 16, ombre douce) contenant [LoginForm]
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
      emblem: const AuthStoreEmblem(size: 108),
      topLeading:
          canPop ? const AuthHeroBackButton() : const AuthHeroBrandMark(),
      heroSpaceFactor: 0.10,
      title: "Connexion",
      subtitle: "Entrez vos identifiants pour accéder à votre boutique.",
      child: const AuthPanel(child: LoginForm()),
      legalText: AuthLegalText.defaultText,
    );
  }
}
