import 'package:flutter/material.dart';

import 'package:mobile_store_app/shared/widgets/layout/auth_hero_shell.dart';

/// ============================================================================
/// SIGNUP STEP CONTROLS — boutons du parcours d'inscription.
///
///   • « Retour » (secondaire bordé) à partir de la deuxième étape
///   • « Suivant » / « Terminer l'inscription » (accent, flex 2)
///   • Espacement 15 px entre les deux, 24 px au-dessus du bloc
///
/// Pendant l'envoi, le bouton primaire affiche son loader et est désactivé :
/// c'est exactement le comportement d'origine.
/// ============================================================================
class SignupStepControls extends StatelessWidget {
  /// Étape courante (0 → 2).
  final int currentStep;

  /// `true` pendant l'envoi : le bouton primaire est chargé et désactivé.
  final bool isLoading;

  /// Callback « Suivant » fourni par le `Stepper`.
  final VoidCallback? onContinue;

  /// Callback « Retour » fourni par le `Stepper`.
  final VoidCallback? onCancel;

  const SignupStepControls({
    super.key,
    required this.currentStep,
    required this.isLoading,
    required this.onContinue,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    final bool isLastStep = currentStep == 2;

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Row(
        children: [
          if (currentStep > 0)
            Expanded(
              child: AuthSecondaryButton(
                label: "Retour",
                onPressed: onCancel,
              ),
            ),
          if (currentStep > 0) const SizedBox(width: 12),
          Expanded(
            flex: 2,
            child: AuthPrimaryButton(
              label: isLastStep ? "Terminer l'inscription" : "Suivant",
              isLoading: isLoading,
              onPressed: isLoading ? null : onContinue,
            ),
          ),
        ],
      ),
    );
  }
}
