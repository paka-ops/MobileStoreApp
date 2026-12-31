import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/constants/app_spacing.dart';
import 'package:mobile_store_app/shared/widgets/layout/auth_hero_shell.dart';

/// ============================================================================
/// SIGNUP STEP CONTROLS — boutons du parcours d'inscription.
///
///   • « Retour » (`AppButton.secondary`) à partir de la deuxième étape
///   • « Suivant » / « Terminer l'inscription » (`AppButton.primary`, flex 2)
///   • `Spacing.xl` au-dessus du bloc, `Spacing.smd` entre les deux boutons
///
/// Pendant l'envoi, le bouton primaire affiche le loader de `AppButton` et est
/// désactivé : c'est exactement le comportement d'origine.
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
      padding: const EdgeInsets.only(top: Spacing.xl),
      child: Row(
        children: [
          if (currentStep > 0)
            Expanded(
              flex: 1,
              child: AuthSecondaryButton(
                label: "Retour",
                onPressed: onCancel,
              ),
            ),
          if (currentStep > 0) const SizedBox(width: Spacing.smd),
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
