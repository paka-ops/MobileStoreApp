import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/constants/app_spacing.dart';
import 'package:mobile_store_app/core/services/sound_service.dart';
import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/core/theme/app_text_styles.dart';
import 'package:mobile_store_app/core/widgets/inputs/app_text_field.dart';
import 'package:mobile_store_app/features/auth/controllers/signup_controller.dart';

/// ============================================================================
/// SIGNUP STEPS — les trois étapes du parcours d'inscription employeur.
///
///   1. Identité  : nom (obligatoire) + prénom (obligatoire)
///   2. Contact   : nom d'utilisateur (obligatoire) + téléphone (obligatoire)
///   3. Sécurité  : mot de passe (≥ 4 caractères) + confirmation identique
///
/// Champs : `AppTextField` du design system (mêmes champs que la page
/// boutique : fond `c.fill`, rayon 16, focus violet).
/// Libellés d'étape : `AppTextStyles.chip`, `c.primary` pour l'étape courante,
/// `c.textSecondary` sinon.
///
/// Les états d'étape reproduisent la logique d'origine :
///   • étapes 0 et 1 → `complete` après validation, sinon `indexed`
///   • étape 2       → ni `complete` ni `indexed` (indicateur neutre)
/// ============================================================================
List<Step> buildSignupSteps({
  required SignupController controller,
  required DashColors colors,
}) {
  return [
    // =========================================================================
    // ÉTAPE 1 — Nom et prénom
    // =========================================================================
    Step(
      title: _stepLabel("Identité", controller.currentStep >= 0, colors),
      content: Column(
        children: [
          AppTextField(
            controller: controller.lastnameController,
            label: "Nom",
            icon: Icons.person_outline_rounded,
            validator: (value) => value!.isEmpty ? "Champ requis" : null,
          ),
          const SizedBox(height: Spacing.smd),
          AppTextField(
            controller: controller.firstnameController,
            label: "Prénom",
            icon: Icons.person_outline_rounded,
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
      title: _stepLabel("Contact", controller.currentStep >= 1, colors),
      content: Column(
        children: [
          AppTextField(
            controller: controller.usernameController,
            label: "Nom d'utilisateur",
            icon: Icons.alternate_email_rounded,
            validator: (value) => value!.isEmpty ? "Champ requis" : null,
          ),
          const SizedBox(height: Spacing.smd),
          AppTextField(
            controller: controller.phoneController,
            label: "Téléphone",
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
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
      title: _stepLabel("Sécurité", controller.currentStep >= 2, colors),
      content: Column(
        children: [
          AppTextField(
            controller: controller.passwordController,
            label: "Mot de passe",
            icon: Icons.lock_outline_rounded,
            obscure: controller.isObscured,
            suffix: IconButton(
              enableFeedback: false,
              icon: Icon(
                controller.isObscured
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: colors.textSecondary,
                size: 20,
              ),
              onPressed: SoundService.press(controller.toggleObscured),
            ),
            validator: (value) =>
                value!.length < 4 ? "4 caractères minimum" : null,
          ),
          const SizedBox(height: Spacing.smd),
          AppTextField(
            controller: controller.confirmPasswordController,
            label: "Confirmer mot de passe",
            icon: Icons.lock_reset_rounded,
            obscure: controller.isConfirmObscured,
            suffix: IconButton(
              enableFeedback: false,
              icon: Icon(
                controller.isConfirmObscured
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                color: colors.textSecondary,
                size: 20,
              ),
              onPressed: SoundService.press(controller.toggleConfirmObscured),
            ),
            validator: (value) => value != controller.passwordController.text
                ? "Les mots de passe diffèrent"
                : null,
          ),
          const SizedBox(height: Spacing.md),
          Align(
            alignment: Alignment.centerLeft,
            child: Text(
              "Assurez-vous que les mots de passe correspondent",
              style: AppTextStyles.caption.copyWith(
                color: colors.textTertiary,
              ),
            ),
          ),
        ],
      ),
      isActive: controller.currentStep >= 2,
    ),
  ];
}

/// Libellé d'étape : violet primaire pour l'étape courante, gris sinon.
Widget _stepLabel(String label, bool active, DashColors colors) {
  return Text(
    label,
    style: AppTextStyles.chip.copyWith(
      color: active ? colors.primary : colors.textSecondary,
    ),
  );
}
