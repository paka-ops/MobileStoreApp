import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/constants/app_spacing.dart';
import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/core/theme/app_text_styles.dart';

/// ============================================================================
/// REPORT WIDE KPI CARD — tuile d'indicateur pleine largeur d'un rapport.
///
/// Variante « longue » de [ReportKpiCard] (même charte, disposition en ligne) :
///   • surface `card`, bordure `border`, ombre `cardShadow`, rayon xl, padding 16
///   • pastille d'icône [softColor] / icône [color]
///   • valeur 17 / w700 `textPrimary` (ellipsis), libellé `textSecondary`
///
/// Utilisée pour la tuile « Bénéfices » du rapport général (employeur).
/// Couleurs : uniquement des variables du thème ([DashColors]).
/// ============================================================================
class ReportWideKpiCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;

  /// Couleur de l'icône (ex. `colors.accentPurple`).
  final Color color;

  /// Fond de la pastille d'icône (ex. `colors.accentPurpleSoft`).
  final Color softColor;

  const ReportWideKpiCard({
    super.key,
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
    required this.softColor,
  });

  @override
  Widget build(BuildContext context) {
    final DashColors colors = DashColors(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: colors.border),
        boxShadow: colors.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: softColor,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(icon, color: color, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
          ),
        ],
      ),
    );
  }
}
