import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/core/widgets/cards/app_card.dart';

/// ============================================================================
/// EXPENSE SUMMARY CARD — résumé de la période, version compacte.
///
/// Une seule ligne : icône + « TOTAL » (rouge fixe) + montant ·
/// « NOMBRE » (violet du thème) + compte.
///
/// L'ancienne version (en-tête + pastille + deux boîtes) prenait ~140 px ;
/// celle-ci tient sur une bande d'environ 40 px.
///
/// Le rose et le rouge sont les teintes **fixes** de la palette, comme dans
/// l'écran d'origine (indépendantes du thème clair / sombre).
/// ============================================================================
class ExpenseSummaryCard extends StatelessWidget {
  final double totalAmount;
  final int expenseCount;

  const ExpenseSummaryCard({
    super.key,
    required this.totalAmount,
    required this.expenseCount,
  });

  static const Color _accent = AppColors.accentPink;
  static const Color _danger = AppColors.badgeRed;

  @override
  Widget build(BuildContext context) {
    final DashColors colors = DashColors(context);

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          const Icon(
            Icons.account_balance_wallet_outlined,
            color: _accent,
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(
            "TOTAL",
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              "${totalAmount.toStringAsFixed(0)} F",
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: _danger,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
              ),
            ),
          ),
          Text(
            "NOMBRE",
            style: TextStyle(
              color: colors.textSecondary,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            "$expenseCount",
            style: TextStyle(
              color: colors.primary,
              fontSize: 15,
              fontWeight: FontWeight.w700,
              letterSpacing: -0.2,
            ),
          ),
        ],
      ),
    );
  }
}
