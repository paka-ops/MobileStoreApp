import 'package:flutter/material.dart';

import 'package:mobile_store_app/features/auth/signup_screen.dart';
import 'package:mobile_store_app/shared/widgets/layout/auth_hero_shell.dart';

/// ============================================================================
/// WELCOME PRE LOGIN SCREEN — accueil avant connexion (route « / »).
///
/// Même langage visuel que `store_detail_screen.dart` (page boutique), avec en
/// plus un **effet de transparence** propre à l'accueil :
///
///   • fond dégradé lavande (`AppBackground`) + deux halos très doux
///   • emblème 3D « store icon » (toiture rouge vif, murs blancs) sur une
///     pastille en verre
///   • signature BouTiKa + bascule clair / sombre en barre haute
///   • le bloc de contenu (titre, promesse, pastilles, CTA, légale) est posé
///     sur une **feuille de verre dépoli** : `BackdropFilter` (flou 22 px) +
///     voile blanc translucide + liseré lumineux (`frosted: true`)
///   • pastilles d'informations en verre (`AuthInfoBar(glass: true)`)
///   • CTA `AppButton.primary` (pilule encre) + `AppButton.secondary`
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
      frosted: true,
      emblem: const AuthStoreEmblem(size: 128, glass: true),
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
        glass: true,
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
