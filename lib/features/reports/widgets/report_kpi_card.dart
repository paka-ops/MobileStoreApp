import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/constants/app_spacing.dart';
import 'package:mobile_store_app/core/services/sound_service.dart';
import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/core/theme/app_text_styles.dart';

/// ============================================================================
/// REPORT KPI CARD — tuile d'indicateur d'un rapport.
///
///   • carte surface, rayon 20, bordure 1 px, ombre douce, padding 16
///   • pastille d'icône 9 px teintée à 10 %
///   • valeur 17 / w700 sur une ligne (ellipsis), libellé 13.5 / w600
///
/// Constantes identiques à l'écran d'origine (padding, gaps 14 et 4).
///
/// [onTap] (optionnel) rend la tuile cliquable : ripple sur toute la carte et
/// chevron `textTertiary` à droite de la pastille (ex. tuile « Impayés »).
/// Sans [onTap], le rendu est strictement celui d'origine.
/// ============================================================================
class ReportKpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const ReportKpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final DashColors colors = DashColors(context);

    final BorderRadius radius = BorderRadius.circular(AppRadius.xl);

    final Widget content = Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              if (onTap != null) ...[
                const Spacer(),
                Icon(Icons.chevron_right_rounded,
                    color: colors.textTertiary, size: 20),
              ],
            ],
          ),
          const SizedBox(height: 14),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppTextStyles.heading.copyWith(
              fontSize: 17,
              color: colors.textPrimary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppTextStyles.label.copyWith(
              color: colors.textSecondary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: radius,
        border: Border.all(color: colors.border),
        boxShadow: colors.cardShadow,
      ),
      child: onTap == null
          ? content
          : Material(
              type: MaterialType.transparency,
              child: InkWell(
                enableFeedback: false,

                borderRadius: radius,
                onTap: SoundService.press(onTap),
                child: content,
              ),
            ),
    );
  }
}
