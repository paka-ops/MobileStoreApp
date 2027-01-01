import 'dart:async';

import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/constants/app_spacing.dart';
import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/features/auth/controllers/signup_controller.dart';
import 'package:mobile_store_app/features/auth/widgets/signup_step_controls.dart';
import 'package:mobile_store_app/features/auth/widgets/signup_steps.dart';
import 'package:mobile_store_app/shared/widgets/layout/auth_hero_shell.dart';
import 'package:mobile_store_app/utils/message.dart';

/// ============================================================================
/// EMPLOYER FORM PAGE — création de compte employeur (parcours en 3 étapes).
///
/// Composition alignée sur `store_detail_screen.dart` :
///   AuthHeroShell (fond lavande + pastille emblème 3D)
///   → barre haute : retour + bascule clair / sombre
///   → « Créer votre compte » (h1) + consigne (subtitle)
///   → barre de progression (`c.primary` / `c.fill`)
///   → `AuthPanel` = `AppCard` contenant le `Stepper` horizontal
///   → CTA `AppButton` (contrôles personnalisés `SignupStepControls`)
///
/// Le `Stepper` est un `Material` : son `canvasColor` est rendu transparent pour
/// laisser apparaître la carte, comme la page boutique le fait pour ses onglets.
///
/// Comportements conservés :
///   • « Suivant » valide l'étape, avance, ou envoie l'inscription
///   • étape incomplète → « Veuillez remplir tous les champs de cette étape »
///   • « Retour » revient d'une étape
///   • succès → « Compte creer avec success » puis retour à « /login » après 3 s
/// ============================================================================
class EmployerFormPage extends StatefulWidget {
  const EmployerFormPage({super.key});

  @override
  State<EmployerFormPage> createState() => _EmployerFormPageState();
}

class _EmployerFormPageState extends State<EmployerFormPage> {
  final SignupController _controller = SignupController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DashColors c = DashColors(context);

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return AuthHeroShell(
          emblem: const AuthStoreEmblem(size: 84),
          topLeading: const AuthHeroBackButton(),
          // Le `Stepper` horizontal contient un `Expanded` + `ListView` : il
          // exige une hauteur bornée. Le contenu occupe donc toute la hauteur
          // restante et gère son propre défilement (aucun scroll externe).
          expandContent: true,
          heroSpaceFactor: 0.0,
          title: "Créer votre compte",
          subtitle: "Complétez les étapes pour commencer.",
          child: Form(
            key: _controller.formKey,
            child: Column(
              children: [
                AuthProgressBar(currentStep: _controller.currentStep),
                const SizedBox(height: Spacing.md),
                Expanded(
                  child: AuthPanel(
                    padding: const EdgeInsets.fromLTRB(
                      Spacing.sm,
                      Spacing.sm,
                      Spacing.sm,
                      Spacing.md,
                    ),
                    child: Theme(
                      // Carte blanche (ou sombre) : le bandeau du Stepper est un
                      // `Material`, on le rend transparent.
                      data: Theme.of(context).copyWith(
                        canvasColor: Colors.transparent,
                      ),
                      child: Stepper(
                        type: StepperType.horizontal,
                        elevation: 0,
                        currentStep: _controller.currentStep,
                        onStepContinue: _handleNext,
                        onStepCancel: _controller.back,
                        controlsBuilder: (context, details) =>
                            SignupStepControls(
                          currentStep: _controller.currentStep,
                          isLoading: _controller.isLoading,
                          onContinue: details.onStepContinue,
                          onCancel: details.onStepCancel,
                        ),
                        steps: buildSignupSteps(
                          controller: _controller,
                          colors: c,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Valide l'étape courante puis avance, envoie ou signale l'incomplète.
  void _handleNext() {
    final SignupStepAction action = _controller.next();

    switch (action) {
      case SignupStepAction.blocked:
        final DashColors c = DashColors(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                const Text("Veuillez remplir tous les champs de cette étape"),
            backgroundColor: c.danger,
          ),
        );
        break;
      case SignupStepAction.submit:
        // Appel non attendu, comme auparavant.
        unawaited(_submit());
        break;
      case SignupStepAction.advance:
      case SignupStepAction.none:
        break;
    }
  }

  /// Envoie l'inscription et gère le retour utilisateur.
  Future<void> _submit() async {
    final bool isCreated = await _controller.submit(context);

    if (!mounted) return;

    if (isCreated) {
      showSuccessMessage("Compte creer avec success", context);
      Future.delayed(const Duration(seconds: 3), () {
        if (!mounted) return;
        Navigator.pushNamed(context, "/login");
      });
    }
  }
}
