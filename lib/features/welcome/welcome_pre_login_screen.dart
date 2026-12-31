import 'package:flutter/material.dart';

import 'package:mobile_store_app/features/auth/signup_screen.dart';
import 'package:mobile_store_app/shared/widgets/layout/auth_hero_shell.dart';

/// ============================================================================
/// WELCOME PRE LOGIN SCREEN — accueil avant connexion (route « / »).
///
/// Identité « sombre professionnelle » (cf. `AuthPalette`) :
///
///   • fond graphite, emblème 3D « store icon » sans halo
///   • signature BouTiKa en haut
///   • « Bienvenue » + promesse, bandeau d'informations clés
///   • CTA principal accent « Se connecter » + CTA secondaire bordé
///   • mention légale discrète en bas
///
/// Comportements conservés :
///   • « Se connecter » → `Navigator.pushNamed(context, "/login")`
///   • « Créer un compte » → `EmployerFormPage` en `MaterialPageRoute`
///
/// ⚠️ La bascule clair / sombre n'est plus proposée ici : les écrans d'entrée
/// sont toujours en graphite. Elle reste disponible après connexion, sur le
/// tableau de bord (`appDarkMode`).
/// ============================================================================
class WelcomePreLoginScreen extends StatelessWidget {
  const WelcomePreLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthHeroShell(
      emblem: const AuthStoreEmblem(size: 132),
      topLeading: const AuthHeroBrandMark(caption: "gestion de boutique"),
      heroSpaceFactor: 0.14,
      title: "Bienvenue",
      subtitle:
          "Gérez votre stock, suivez vos ventes et pilotez votre boutique "
          "en toute simplicité.",
      child: const AuthInfoBar(
        items: [
          "Stock en temps réel",
          "Ventes rapides",
          "Analyses claires",
        ],
      ),
      actions: [
        AuthPrimaryButton(
          label: "Se connecter",
          icon: Icons.login_rounded,
          onPressed: () => Navigator.pushNamed(context, "/login"),
        ),
        AuthSecondaryButton(
          label: "Créer un compte",
          icon: Icons.person_add_alt_1_rounded,
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const EmployerFormPage(),
            ),
          ),
        ),
      ],
      legalText: AuthLegalText.defaultText,
    );
  }
}
