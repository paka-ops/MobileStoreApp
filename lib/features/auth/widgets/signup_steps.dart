import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/services/sound_service.dart';
import 'package:mobile_store_app/features/auth/controllers/signup_controller.dart';
import 'package:mobile_store_app/shared/widgets/layout/auth_hero_shell.dart';

/// ============================================================================
/// SIGNUP STEPS — les trois étapes du parcours d'inscription employeur.
///
///   1. Identité  : nom (obligatoire) + prénom (obligatoire)
///   2. Contact   : nom d'utilisateur (obligatoire) + téléphone (obligatoire)
///   3. Sécurité  : mot de passe (≥ 4 caractères) + confirmation identique
///
/// Style « sombre professionnel » : champs `authInputDecoration` (surface
/// graphite, bordure 1 px, focus bleu accent), libellés d'étape en accent pour
/// l'étape courante et en gris tertiaire sinon — aucune couleur pastel.
///
/// Les états d'étape reproduisent la logique d'origine :
///   • étapes 0 et 1 → `complete` après validation, sinon `indexed`
///   • étape 2       → ni `complete` ni `indexed` (indicateur neutre)
/// ============================================================================
List<Step> buildSignupSteps({required SignupController controller}) {
  return [
    // =========================================================================
    // ÉTAPE 1 — Nom et prénom
    // =========================================================================
    Step(
      title: _stepLabel("Identité", controller.currentStep == 0),
      content: Column(
        children: [
          TextFormField(
            controller: controller.lastnameController,
            style: _fieldStyle,
            decoration: authInputDecoration(
              label: "Nom",
              icon: Icons.person_outline_rounded,
            ),
            validator: (value) => value!.isEmpty ? "Champ requis" : null,
          ),
          const SizedBox(height: kAuthFieldGap),
          TextFormField(
            controller: controller.firstnameController,
            style: _fieldStyle,
            decoration: authInputDecoration(
              label: "Prénom",
              icon: Icons.person_outline_rounded,
            ),
            validator: (value) => value!.isEmpty ? "Champ requis" : null,
          ),
        ],
      ),
      isActive: controller.currentStep >= 0,
      state:
          controller.currentStep > 0 ? StepState.complete : StepState.indexed,
    ),

    // =========================================================================
    // ÉTAPE 2 — Nom d'utilisateur et téléphone
    // =========================================================================
    Step(
      title: _stepLabel("Contact", controller.currentStep == 1),
      content: Column(
        children: [
          TextFormField(
            controller: controller.usernameController,
            style: _fieldStyle,
            decoration: authInputDecoration(
              label: "Nom d'utilisateur",
              icon: Icons.alternate_email_rounded,
            ),
            validator: (value) => value!.isEmpty ? "Champ requis" : null,
          ),
          const SizedBox(height: kAuthFieldGap),
          TextFormField(
            controller: controller.phoneController,
            keyboardType: TextInputType.phone,
            style: _fieldStyle,
            decoration: authInputDecoration(
              label: "Téléphone",
              icon: Icons.phone_outlined,
            ),
            validator: (value) => value!.isEmpty ? "Champ requis" : null,
          ),
        ],
      ),
      isActive: controller.currentStep >= 1,
      state:
          controller.currentStep > 1 ? StepState.complete : StepState.indexed,
    ),

    // =========================================================================
    // ÉTAPE 3 — Mot de passe et confirmation
    // =========================================================================
    Step(
      title: _stepLabel("Sécurité", controller.currentStep == 2),
      content: Column(
        children: [
          TextFormField(
            controller: controller.passwordController,
            obscureText: controller.isObscured,
            style: _fieldStyle,
            decoration: authInputDecoration(
              label: "Mot de passe",
              icon: Icons.lock_outline_rounded,
              suffix: IconButton(
                enableFeedback: false,
                icon: Icon(
                  controller.isObscured
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AuthPalette.textTertiary,
                  size: 19,
                ),
                onPressed: SoundService.press(controller.toggleObscured),
              ),
            ),
            validator: (value) =>
                value!.length < 4 ? "4 caractères minimum" : null,
          ),
          const SizedBox(height: kAuthFieldGap),
          TextFormField(
            controller: controller.confirmPasswordController,
            obscureText: controller.isConfirmObscured,
            style: _fieldStyle,
            decoration: authInputDecoration(
              label: "Confirmer mot de passe",
              icon: Icons.lock_reset_rounded,
              suffix: IconButton(
                enableFeedback: false,
                icon: Icon(
                  controller.isConfirmObscured
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  color: AuthPalette.textTertiary,
                  size: 19,
                ),
                onPressed:
                    SoundService.press(controller.toggleConfirmObscured),
              ),
            ),
            validator: (value) =>
                value != controller.passwordController.text
                    ? "Les mots de passe diffèrent"
                    : null,
          ),
          const SizedBox(height: 12),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "Assurez-vous que les mots de passe correspondent",
              style: TextStyle(
                fontSize: 11.5,
                height: 1.4,
                color: AuthPalette.textTertiary,
              ),
            ),
          ),
        ],
      ),
      isActive: controller.currentStep >= 2,
    ),
  ];
}

/// Libellé d'étape : accent pour l'étape courante, gris tertiaire sinon.
Widget _stepLabel(String label, bool active) {
  return Text(
    label,
    style: TextStyle(
      fontSize: 12,
      fontWeight: FontWeight.w600,
      letterSpacing: 0.1,
      color: active ? AuthPalette.accent : AuthPalette.textTertiary,
    ),
  );
}

/// Style du texte saisi dans les champs du parcours.
const TextStyle _fieldStyle = TextStyle(
  fontSize: 14.5,
  fontWeight: FontWeight.w500,
  color: AuthPalette.textPrimary,
);
