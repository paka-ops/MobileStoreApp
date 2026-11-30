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
/// Même gabarit visuel que [ReportKpiCard] (rayon xl, bordure, ombre douce).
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
    final Color tint = colors.danger;

    return Material(
      color: colors.card,
      borderRadius: BorderRadius.circular(AppRadius.xl),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.xl),
        onTap: SoundService.press(onTap),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            border: Border.all(
              color: count > 0 ? tint.withValues(alpha: 0.35) : colors.border,
            ),
            boxShadow: colors.cardShadow,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: tint.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(Icons.money_off_rounded, color: tint, size: 22),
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
                        color: count > 0 ? tint : colors.textPrimary,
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
                  color: tint.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  count > 1 ? "$count ordres" : "$count ordre",
                  style: TextStyle(
                    color: tint,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded,
                  color: colors.textSecondary, size: 22),
            ],
          ),
        ),
      ),
    );
  }
}
