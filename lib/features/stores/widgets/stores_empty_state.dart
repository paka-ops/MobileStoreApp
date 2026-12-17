import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/core/theme/app_text_styles.dart';
import 'package:mobile_store_app/shared/widgets/buttons/primary_button.dart';

/// ============================================================================
/// STORES EMPTY STATE — aucune boutique rattachée.
///
/// Même recette que l'`EmptyState` global du design system (utilisé par
/// les écrans de stock, de catégories et d'historique) :
///   • cercle `primarySoft` bordé (116 px, 76 px en hauteur compacte) +
///     icône storefront à 42 % du cercle
///   • titre 19 / w700 (16.5 en compact), message centré 13.5 / 1.5
///   • CTA pilule encre « Créer une boutique » pour l'employeur —
///     l'`EmptyState` partagé forçant une icône « réessayer », le bouton
///     reste ici un `PrimaryButton` explicite
///
/// Défilement interne (`SingleChildScrollView` + hauteur minimale) pour
/// ne jamais déborder lorsque l'en-tête occupe une grande partie
/// de l'écran. Textes et conditions inchangés.
/// ============================================================================
class StoresEmptyState extends StatelessWidget {
  /// Type d'utilisateur connecté (`employer` ou autre).
  final String userType;

  /// Ouvre le dialogue de création (bouton et conditions employeur).
  final VoidCallback onCreateStore;

  const StoresEmptyState({
    super.key,
    required this.userType,
    required this.onCreateStore,
  });

  @override
  Widget build(BuildContext context) {
    final DashColors colors = DashColors(context);
    final bool isEmployer = userType == "employer";

    return LayoutBuilder(
      builder: (context, constraints) {
        final bool compact = constraints.maxHeight < 340;
        final double circle = compact ? 76 : 116;

        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: compact ? 12 : 24,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: circle,
                      height: circle,
                      decoration: BoxDecoration(
                        color: colors.primarySoft,
                        shape: BoxShape.circle,
                        border: Border.all(color: colors.border),
                      ),
                      child: Icon(
                        Icons.storefront_rounded,
                        size: circle * 0.42,
                        color: colors.primary,
                      ),
                    ),
                    SizedBox(height: compact ? 14 : 26),
                    Text(
                      "Aucune boutique trouvée",
                      textAlign: TextAlign.center,
                      style: AppTextStyles.h3.copyWith(
                        color: colors.textPrimary,
                        fontSize: compact ? 16.5 : 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: compact ? 6 : 10),
                    Text(
                      isEmployer
                          ? "Créez votre première boutique pour commencer"
                              " à piloter votre stock en temps réel."
                          : "Vous n'êtes rattaché à aucune boutique pour le moment.",
                      textAlign: TextAlign.center,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: AppTextStyles.body.copyWith(
                        color: colors.textSecondary,
                        fontSize: compact ? 12.5 : 13.5,
                        height: 1.5,
                      ),
                    ),
                    if (isEmployer) ...[
                      SizedBox(height: compact ? 14 : 24),
                      PrimaryButton(
                        label: "Créer une boutique",
                        icon: Icons.add_rounded,
                        expand: false,
                        height: compact ? 42 : 48,
                        onPressed: onCreateStore,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
