import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import 'package:mobile_store_app/core/constants/app_spacing.dart';
import 'package:mobile_store_app/core/services/sound_service.dart';
import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/core/theme/app_text_styles.dart';
import 'package:mobile_store_app/core/widgets/lists/empty_state.dart';
import 'package:mobile_store_app/core/widgets/buttons/app_button.dart';
import 'package:mobile_store_app/features/reports/controllers/general_report_calculator.dart';
import 'package:mobile_store_app/shared/models/order.dart';

/// ============================================================================
/// UNPAID ORDERS SCREEN — liste des ordres impayés (statut `CREDIT`).
///
/// Ouvert depuis la tuile « Impayés » du rapport général. En-tête récapitulatif
/// (total + nombre d'ordres) puis une carte dépliable par ordre : numéro, date,
/// vendeur, montant et détail des produits.
/// ============================================================================
class UnpaidOrdersScreen extends StatelessWidget {
  final List<Order> orders;

  const UnpaidOrdersScreen({super.key, required this.orders});

  @override
  Widget build(BuildContext context) {
    final DashColors colors = DashColors(context);
    final double total = orders.fold<double>(
        0, (sum, o) => sum + GeneralReportCalculator.orderTotal(o));

    return Scaffold(
      appBar: AppBar(
        // Bouton retour du design system : joue le son « press » (press.mp3),
        // contrairement au BackButton par défaut de Material.
        leading: const AppBackButton(),
        title: Text(
          "Impayés",
          style: AppTextStyles.heading.copyWith(
            fontSize: 17,
            color: colors.textPrimary,
          ),
        ),
        backgroundColor: Colors.transparent,
        foregroundColor: colors.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),
      body: SafeArea(
        child: orders.isEmpty
            ? EmptyState(
                icon: Icons.verified_rounded,
                iconColor: colors.success,
                iconSoftColor: colors.successSoft,
                title: "Aucun impayé",
                message:
                    "Aucun ordre acheté sous prêt sur la période sélectionnée.",
              )
            : ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                itemCount: orders.length + 1,
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 16),
                      child: _UnpaidSummary(
                        total: total,
                        count: orders.length,
                      ),
                    );
                  }
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _UnpaidOrderCard(order: orders[index - 1]),
                  );
                },
              ),
      ),
    );
  }
}

// =====================================================================
// RÉCAPITULATIF
// =====================================================================
class _UnpaidSummary extends StatelessWidget {
  final double total;
  final int count;

  const _UnpaidSummary({required this.total, required this.count});

  @override
  Widget build(BuildContext context) {
    final DashColors c = DashColors(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(color: c.border),
        boxShadow: c.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: c.dangerSoft,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Icon(Icons.money_off_rounded, color: c.danger, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "TOTAL IMPAYÉ",
                  style: AppTextStyles.overline.copyWith(
                    letterSpacing: 1.1,
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "${total.toStringAsFixed(0)} CFA",
                  style: AppTextStyles.heading.copyWith(
                    fontSize: 20,
                    color: c.textPrimary,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: c.dangerSoft,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Text(
              count > 1 ? "$count ordres" : "$count ordre",
              style: AppTextStyles.chip.copyWith(color: c.danger),
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// CARTE D'UN ORDRE IMPAYÉ (dépliable)
// =====================================================================
class _UnpaidOrderCard extends StatefulWidget {
  final Order order;

  const _UnpaidOrderCard({required this.order});

  @override
  State<_UnpaidOrderCard> createState() => _UnpaidOrderCardState();
}

class _UnpaidOrderCardState extends State<_UnpaidOrderCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final DashColors c = DashColors(context);
    final Order order = widget.order;
    final double total = GeneralReportCalculator.orderTotal(order);
    final String shortId = order.orderId.length > 8
        ? order.orderId.substring(0, 8)
        : order.orderId;
    final String? maker = order.maker['username']?.toString();

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      decoration: BoxDecoration(
        color: c.card,
        borderRadius: BorderRadius.circular(AppRadius.xl),
        border: Border.all(
          color: _expanded ? c.danger : c.border,
          width: _expanded ? 1.3 : 1,
        ),
        boxShadow: c.cardShadow,
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(AppRadius.xl),
            onTap: SoundService.press(
                () => setState(() => _expanded = !_expanded)),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: c.dangerSoft,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Icon(Icons.receipt_long_rounded,
                        color: c.danger, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "N°$shortId",
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14.5,
                            color: c.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.access_time_rounded,
                                size: 12, color: c.textSecondary),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                DateFormat('dd MMM yyyy • HH:mm')
                                    .format(order.createdAt),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: c.textSecondary,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        "${total.toStringAsFixed(0)} F",
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: c.danger,
                          fontSize: 14.5,
                        ),
                      ),
                      const SizedBox(height: 2),
                      AnimatedRotation(
                        turns: _expanded ? 0.5 : 0,
                        duration: const Duration(milliseconds: 220),
                        child: Icon(Icons.expand_more_rounded,
                            size: 18, color: c.textSecondary),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            sizeCurve: Curves.easeOut,
            crossFadeState: _expanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: const SizedBox(width: double.infinity),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(height: 1, color: c.border),
                  const SizedBox(height: 12),
                  if (order.products.isEmpty)
                    Text(
                      "Aucun produit dans cet ordre.",
                      style: AppTextStyles.caption
                          .copyWith(color: c.textSecondary),
                    )
                  else
                    ...order.products.entries.map((entry) {
                      final product = entry.key;
                      final double qty =
                          (entry.value as num?)?.toDouble() ?? 0;
                      final double lineTotal =
                          qty * (product.stock?.sellingPrice ?? 0);
                      final String qtyLabel = qty == qty.roundToDouble()
                          ? qty.toStringAsFixed(0)
                          : qty.toString();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Icon(Icons.shopping_bag_outlined,
                                size: 14, color: c.textSecondary),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                "${product.name} × $qtyLabel",
                                style: TextStyle(
                                  color: c.textPrimary,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                            Text(
                              "${lineTotal.toStringAsFixed(0)} F",
                              style: TextStyle(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  if (maker != null) ...[
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.person_outline_rounded,
                            size: 14, color: c.textSecondary),
                        const SizedBox(width: 8),
                        Text(
                          "Vendeur : $maker",
                          style: AppTextStyles.caption
                              .copyWith(color: c.textSecondary),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
