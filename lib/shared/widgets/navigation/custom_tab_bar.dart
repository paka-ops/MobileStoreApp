import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/constants/app_durations.dart';
import 'package:mobile_store_app/core/constants/app_spacing.dart';
import 'package:mobile_store_app/core/services/sound_service.dart';
import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/core/theme/app_text_styles.dart';
import 'package:mobile_store_app/core/widgets/glass/glass_container.dart';
import 'package:mobile_store_app/core/utils/formatters.dart';

/// ============================================================================
/// CUSTOM TAB BAR — onglets texte du design system.
///
///   • Piste grise arrondie (hauteur 44 px, padding 4)
///   • Segment ACTIF : pastille blanche + ombre douce, texte noir
///   • Segments INACTIFS : texte gris `pillInactiveText`
///
///   CustomTabBar(
///     tabs: const ["Catégories", "Gérer"],
///     currentIndex: _inventoryTab,
///     onTap: (i) => setState(() => _inventoryTab = i),   // logique inchangée
///   )
///
/// Variante `CustomTabBar.items` pour des libellés avec compteurs, et
/// `scrollable: true` pour un défilement horizontal.
/// Le widget ne gère PAS le contenu : fournissez votre `IndexedStack` /
/// `PageView` comme avant (le callback reste identique).
/// ============================================================================
class CustomTabItem {
  final String label;

  /// Compteur optionnel affiché dans une petite pastille.
  final int badgeCount;

  const CustomTabItem(this.label, {this.badgeCount = 0});
}

class CustomTabBar extends StatelessWidget {
  final List<CustomTabItem> items;
  final int currentIndex;
  final ValueChanged<int> onTap;

  /// Scroll horizontal (au lieu de répartir sur la largeur).
  final bool scrollable;

  /// Affiche une ligne de séparation fine sous la barre.
  final bool showBottomLine;

  final EdgeInsetsGeometry padding;
  final Color? activeColor;

  CustomTabBar({
    super.key,
    required List<String> tabs,
    required this.currentIndex,
    required this.onTap,
    this.scrollable = false,
    this.showBottomLine = true,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSizes.screenPadding,
    ),
    this.activeColor,
  }) : items = tabs
            .map((String label) => CustomTabItem(label))
            .toList(growable: false);

  /// Constructeur riche : libellés + compteurs.
  const CustomTabBar.items({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.onTap,
    this.scrollable = false,
    this.showBottomLine = true,
    this.padding = const EdgeInsets.symmetric(
      horizontal: AppSizes.screenPadding,
    ),
    this.activeColor,
  });

  @override
  Widget build(BuildContext context) {
    final DashColors c = DashColors(context);
    // Onglet actif : texte NOIR sur pastille blanche (pillActiveText).
    final Color active = activeColor ?? c.pillActiveText;

    final List<CustomTabItem> tabs = items.isNotEmpty
        ? items
        : const <CustomTabItem>[CustomTabItem("Sans titre")];

    // Rendu « pills » : piste arrondie, segment actif blanc + ombre.
    final List<Widget> children = List.generate(tabs.length, (index) {
      final bool selected = index == currentIndex;
      final CustomTabItem tab = tabs[index];

      final Widget tabChild = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          SoundService.playPress();
          onTap(index);
        },
        child: AnimatedContainer(
          duration: AppDurations.normal,
          curve: AppCurves.standard,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? c.card : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            boxShadow: selected ? c.activePillShadow : null,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  tab.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.pillText.copyWith(
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? active : c.pillInactiveText,
                  ),
                ),
                if (tab.badgeCount > 0) ...[
                  const SizedBox(width: 5),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 1,
                    ),
                    // Pastille circulaire rouge de la spécification.
                    decoration: BoxDecoration(
                      color: c.badgeRed,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    child: Text(
                      AppFormatters.badgeCount(tab.badgeCount),
                      style: AppTextStyles.label.copyWith(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );

      if (scrollable) {
        return Padding(
          padding: const EdgeInsets.only(right: 8),
          child: tabChild,
        );
      }
      return Expanded(child: Center(child: tabChild));
    });

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Padding(
          padding: padding,
          child: GlassContainer.pill(
            padding: const EdgeInsets.all(4),
            tint: c.pillBackground,
            tintOpacity: 0.22,
            child: SizedBox(
              height: 44,
              child: scrollable
                ? SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(children: children),
                  )
                : Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: children,
                  ),
            ),
          ),
        ),
        if (showBottomLine) Container(height: 1, color: c.hairline),
      ],
    );
  }
}
