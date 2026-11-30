import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/constants/app_spacing.dart';
import 'package:mobile_store_app/core/services/sound_service.dart';
import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/core/theme/app_text_styles.dart';

/// ============================================================================
/// REPORT UNPAID CARD — tuile « Impayés » du rapport général.
///
/// Affiche le total des ordres au statut `CREDIT` (achats sous prêt) et leur
/// nombre. Toute la carte est cliquable : [onTap] ouvre la liste détaillée.
///
/// Charte identique à [ReportKpiCard] — uniquement des couleurs du thème
/// ([DashColors]) :
///   • surface `card`, bordure `border`, ombre `cardShadow`, rayon xl
///   • pastille d'icône `dangerSoft` / icône `danger`
///   • valeur `textPrimary`, libellé `textSecondary`
///   • badge du nombre d'ordres `dangerSoft` / `danger`, chevron `textTertiary`
/// ============================================================================
class ReportUnpaidCard extends StatelessWidget {
  final double amount;
  final int count;
  final VoidCallback onTap;

  const ReportUnpaidCard({
    super.key,
    required this.amount,
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final DashColors colors = DashColors(context);
    final BorderRadius radius = BorderRadius.circular(AppRadius.xl);

    return Container(
      decoration: BoxDecoration(
        color: colors.card,
        borderRadius: radius,
        border: Border.all(color: colors.border),
        boxShadow: colors.cardShadow,
      ),
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          borderRadius: radius,
          onTap: SoundService.press(onTap),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: colors.dangerSoft,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Icon(Icons.money_off_rounded,
                      color: colors.danger, size: 18),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "${amount.toStringAsFixed(0)} CFA",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTextStyles.heading.copyWith(
                          fontSize: 17,
                          color: colors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Impayés",
                        style: AppTextStyles.label.copyWith(
                          color: colors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: colors.dangerSoft,
                    borderRadius: BorderRadius.circular(AppRadius.sm),
                  ),
                  child: Text(
                    count > 1 ? "$count ordres" : "$count ordre",
                    style: AppTextStyles.chip.copyWith(color: colors.danger),
                  ),
                ),
                const SizedBox(width: 6),
                Icon(Icons.chevron_right_rounded,
                    color: colors.textTertiary, size: 22),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
