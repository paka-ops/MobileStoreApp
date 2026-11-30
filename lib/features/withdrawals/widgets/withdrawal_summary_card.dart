import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/core/widgets/cards/app_card.dart';

/// Résumé des retraits, version compacte : une seule ligne
/// (« TOTAL RETIRÉ » + montant · « NOMBRE » + compte).
///
/// L'ancienne version (en-tête + icône + deux boîtes) prenait ~140 px ;
/// celle-ci tient sur une bande d'environ 40 px.
class WithdrawalSummaryCard extends StatelessWidget {
  final double totalAmount;
  final int withdrawalCount;

  const WithdrawalSummaryCard({
    super.key,
    required this.totalAmount,
    required this.withdrawalCount,
  });

  @override
  Widget build(BuildContext context) {
    final DashColors colors = DashColors(context);

    return AppCard(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Icon(
            Icons.savings_outlined,
            color: colors.primary,
            size: 16,
          ),
          const SizedBox(width: 8),
          Text(
            "TOTAL RETIRÉ",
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
              style: TextStyle(
                color: colors.danger,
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
            "$withdrawalCount",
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
