import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/features/auth/signup_screen.dart';
import 'package:mobile_store_app/features/welcome/widgets/welcome_highlights_bar.dart';
import 'package:mobile_store_app/shared/widgets/layout/auth_hero_shell.dart';

/// ============================================================================
/// WELCOME PRE LOGIN SCREEN — accueil avant connexion (route « / »).
///
/// Mise en page « héro immersif » de la maquette de référence, dans la palette
/// de la page boutique (lavande / violet / encre, cf. `AuthHeroShell`) :
///
///   • illustration plein cadre voilée aux couleurs de la marque
///   • signature BouTiKa + bascule clair / sombre en haut
///   • « Bienvenue » + promesse, bandeau d'avantages en verre dépoli
///   • CTA pilule « Se connecter » puis CTA verre « Créer un compte »
///   • mention légale discrète en bas
///
/// Comportements conservés :
///   • bascule thème clair / sombre depuis l'en-tête
///   • « Se connecter » → `Navigator.pushNamed(context, "/login")`
///   • « Créer un compte » → `EmployerFormPage` en `MaterialPageRoute`
/// ============================================================================
class WelcomePreLoginScreen extends StatelessWidget {
  const WelcomePreLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkMode,
      builder: (context, _, __) {
        return AuthHeroShell(
          emblem: const AuthStoreEmblem(size: 156),
          topLeading: const AuthHeroBrandMark(caption: "ma boutique autrement"),
          topTrailing: const AuthHeroThemeToggle(),
          heroSpaceFactor: 0.12,
          title: "Bienvenue",
          subtitle:
              "Gérez votre stock, suivez vos ventes et pilotez votre boutique "
              "en toute simplicité.",
          child: const WelcomeHighlightsBar(),
          actions: [
            AuthPillButton(
              label: "Se connecter",
              icon: Icons.login_rounded,
              onPressed: () => Navigator.pushNamed(context, "/login"),
            ),
            AuthGlassButton(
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
      },
    );
  }
}
