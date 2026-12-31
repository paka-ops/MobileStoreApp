import 'package:flutter/material.dart';

import 'package:mobile_store_app/features/auth/signup_screen.dart';
import 'package:mobile_store_app/shared/widgets/layout/auth_hero_shell.dart';

/// ============================================================================
/// WELCOME PRE LOGIN SCREEN — accueil avant connexion (route « / »).
///
/// Même langage visuel que `store_detail_screen.dart` (page boutique) :
///   • fond dégradé lavande (mode sombre : fond neutre profond)
///   • emblème 3D « store icon » sur une pastille `c.card`
///   • signature BouTiKa + bascule clair / sombre en barre haute
///   • « Bienvenue » en `AppTextStyles.h1` + promesse en `subtitle`
///   • pastilles `SoftChip` pour les informations clés
///   • CTA `AppButton.primary` (pilule encre) + `AppButton.secondary`
///   • mention légale en `caption`
///
/// Comportements conservés :
///   • « Se connecter » → `Navigator.pushNamed(context, "/login")`
///   • « Créer un compte » → `EmployerFormPage` en `MaterialPageRoute`
/// ============================================================================
class WelcomePreLoginScreen extends StatelessWidget {
  const WelcomePreLoginScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthHeroShell(
      emblem: const AuthStoreEmblem(size: 140),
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
        icons: [
          Icons.inventory_2_outlined,
          Icons.point_of_sale_outlined,
          Icons.insights_outlined,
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
