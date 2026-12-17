import 'package:flutter/material.dart';

import 'package:mobile_store_app/shared/widgets/buttons/chat_fab.dart';

/// ============================================================================
/// STORES ADD FAB — bouton flottant « Nouvelle boutique » (employeur).
///
/// Même composant que le FAB « Vendre » du détail de boutique :
/// `ChatFab.labeled` — pilule 56 px en dégradé encre, ombre flottante,
/// icône blanche + libellé. Le libellé et l'action sont inchangés ;
/// l'écran ne monte ce bouton que pour un employeur, comme avant.
/// ============================================================================
class StoresAddFab extends StatelessWidget {
  final VoidCallback onPressed;

  const StoresAddFab({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return ChatFab.labeled(
      label: "Nouvelle boutique",
      icon: Icons.add_rounded,
      margin: EdgeInsets.zero,
      onTap: onPressed,
    );
  }
}
