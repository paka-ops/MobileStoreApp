import 'dart:async';

import 'package:flutter/material.dart';

import 'package:mobile_store_app/features/auth/controllers/signup_controller.dart';
import 'package:mobile_store_app/features/auth/widgets/signup_step_controls.dart';
import 'package:mobile_store_app/features/auth/widgets/signup_steps.dart';
import 'package:mobile_store_app/shared/widgets/layout/auth_hero_shell.dart';
import 'package:mobile_store_app/utils/message.dart';

/// ============================================================================
/// EMPLOYER FORM PAGE — création de compte employeur (parcours en 3 étapes).
///
/// Identité « sombre professionnelle » (cf. `AuthPalette`) :
///   AuthHeroShell (fond graphite, emblème 3D « store icon »)
///   → barre haute : retour
///   → « Créer votre compte » + consigne
///   → progression + `Stepper` horizontal (3 étapes)
///
/// Le `Theme` local aligne la couleur primaire du `Stepper` sur l'accent bleu et
/// rend son bandeau transparent (le graphite reste visible).
///
/// Comportements conservés :
///   • « Suivant » valide l'étape, avance, ou envoie l'inscription
///   • étape incomplète → « Veuillez remplir tous les champs de cette étape »
///   • « Retour » revient d'une étape
///   • succès → « Compte creer avec success » puis retour à « /login » après 3 s
///   • état de chargement relâché après 7 s par le contrôleur (héritage)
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
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return AuthHeroShell(
          emblem: const AuthStoreEmblem(size: 76),
          topLeading: const AuthHeroBackButton(),
          // Le `Stepper` horizontal contient un `Expanded` + `ListView` : il
          // exige une hauteur bornée. Le contenu occupe donc toute la hauteur
          // restante et gère son propre défilement (aucun scroll externe).
          expandContent: true,
          heroSpaceFactor: 0.0,
          contentPadding: kAuthScreenPadding,
          title: "Créer votre compte",
          subtitle: "Complétez les étapes pour commencer.",
          // `Builder` : on lit le thème **sombre du shell** (et non celui de
          // l'application) pour aligner la couleur primaire du `Stepper` sur
          // l'accent de la palette.
          child: Builder(
            builder: (context) {
              final ThemeData shellTheme = Theme.of(context);

              return Form(
                key: _controller.formKey,
                child: Column(
                  children: [
                    AuthProgressBar(currentStep: _controller.currentStep),
                    const SizedBox(height: 8),

                    // Stepper avec contrôles personnalisés
                    Expanded(
                      child: Theme(
                        data: shellTheme.copyWith(
                          colorScheme: shellTheme.colorScheme.copyWith(
                            primary: AuthPalette.accent,
                          ),
                          // Le bandeau du Stepper est un `Material`
                          // (canvasColor) : transparent, il laisse voir le
                          // fond graphite.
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
                          steps: buildSignupSteps(controller: _controller),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  /// Valide l'étape courante puis avance, envoie ou signale l'incomplet.
  void _handleNext() {
    final SignupStepAction action = _controller.next();

    switch (action) {
      case SignupStepAction.blocked:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text("Veuillez remplir tous les champs de cette étape"),
            backgroundColor: AuthPalette.danger,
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
