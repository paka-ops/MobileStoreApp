import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/core/theme/app_text_styles.dart';
import 'package:mobile_store_app/core/widgets/buttons/app_button.dart';
import 'package:mobile_store_app/shared/services/user_service.dart';
import 'package:mobile_store_app/shared/widgets/cards/gradient_info_card.dart';
import 'package:mobile_store_app/shared/widgets/navigation/greeting_header.dart';

/// ============================================================================
/// STORES HEADER — en-tête de la liste des boutiques, aligné sur la barre
/// supérieure de `StoreDetailScreen` (`_buildTopBar`) :
///
///   • `AppGreetingHeader` : « Bonjour, {utilisateur} 👋 » en eyebrow,
///     titre « Mes boutiques » (22 / w700) puis sous-titre discret
///     « {n} boutique(s) • Propriétaire/Staff » avec icône boutique.
///     Le chevron de sélection n'apparaît pas (il n'y a rien à sélectionner
///     sur cet écran) et la cloche est masquée (aucune alerte ici).
///   • bascule clair / sombre en bouton circulaire `AppIconButton`,
///     insérée avant l'avatar — même langage que la cloche du détail.
///   • avatar boutique (`storefront_rounded`) : la même pastille que
///     l'écran de détail.
///   • rangée KPI en `GradientInfoCard` (wash pastel → blanc), copiée sur
///     `_buildKpiRow` du détail : compteur de boutiques à gauche et, à
///     droite, la carte « Dashboard » cliquable (employeur, chevron) ou
///     la carte de statut (employé).
///
/// Les informations précédemment portées par les chips violettes sont
/// toutes conservées : nombre de boutiques (sous-titre + carte KPI),
/// statut Admin/Staff (sous-titre ; « Staff » sur la carte KPI employé)
/// et accès Dashboard (carte KPI employeur). Présentation uniquement :
/// [onOpenDashboard] reste le seul callback.
/// ============================================================================
class StoresHeader extends StatelessWidget {
  /// Type d'utilisateur connecté (`employer` ou autre).
  final String userType;

  /// Nombre de boutiques affichées.
  final int storeCount;

  /// Ouvre le tableau de bord (carte KPI « Dashboard », employeur).
  final VoidCallback onOpenDashboard;

  const StoresHeader({
    super.key,
    required this.userType,
    required this.storeCount,
    required this.onOpenDashboard,
  });

  @override
  Widget build(BuildContext context) {
    final DashColors colors = DashColors(context);
    final bool isEmployer = userType == "employer";

    // Même accroche que la barre supérieure du détail de boutique.
    final String? username = UserService.username?.trim();
    final String greeting = (username != null && username.isNotEmpty)
        ? "Bonjour, $username 👋"
        : "Bonjour 👋";

    final String countLabel = storeCount == 0
        ? "Aucune boutique"
        : storeCount == 1
            ? "1 boutique"
            : "$storeCount boutiques";

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // ------------------------------------------------ Barre supérieure
        // (même composant et mêmes réglages que StoreDetailScreen,
        //  hormis le sélecteur de boutique, la cloche et le thème)
        AppGreetingHeader(
          greeting: greeting,
          title: "Mes boutiques",
          subtitle: "$countLabel • ${isEmployer ? "Propriétaire" : "Staff"}",
          subtitleIcon: Icons.storefront_outlined,
          showSubtitleChevron: false,
          showBell: false,
          avatarIcon: Icons.storefront_rounded,
          extraActions: [
            AppIconButton(
              icon: appDarkMode.value
                  ? Icons.light_mode_rounded
                  : Icons.dark_mode_rounded,
              size: 42,
              onTap: () => appDarkMode.value = !appDarkMode.value,
            ),
          ],
        ),

        // --------------------------------------------------------- Rangée KPI
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
          child: SizedBox(
            height: 128,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: GradientInfoCard(
                    icon: Icons.storefront_outlined,
                    label: "Boutiques",
                    value: "$storeCount",
                    caption: storeCount == 0
                        ? "aucune boutique"
                        : storeCount == 1
                            ? "boutique active"
                            : "boutiques actives",
                    tint: colors.pastelAt(1),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: GradientInfoCard(
                    tint: colors.pastelAt(3),
                    onTap: isEmployer ? onOpenDashboard : null,
                    child: _buildInfoChild(
                      colors,
                      icon: isEmployer
                          ? Icons.query_stats
                          : Icons.verified_user_rounded,
                      iconColor:
                          isEmployer ? colors.starYellow : colors.textPrimary,
                      title: isEmployer ? "Dashboard" : "Staff",
                      caption: isEmployer ? "Info rapide" : "Votre statut",
                      showChevron: isEmployer,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Contenu compact d'une carte KPI secondaire : pastille blanche d'icône
  /// (40 px, rayon 14 — comme `GradientInfoCard`), titre 15 / w700 et
  /// légende grise. Le titre reste en 15 px (et non en valeur « metric »)
  /// afin que « Dashboard » ne soit jamais tronqué sur petit écran ;
  /// l'ambre de la carte « Alertes » du détail est repris pour l'icône.
  Widget _buildInfoChild(
    DashColors colors, {
    required IconData icon,
    required Color iconColor,
    required String title,
    required String caption,
    bool showChevron = false,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: colors.card,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: iconColor, size: 20),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.cardTitle.copyWith(
                  color: colors.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                caption,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.label.copyWith(
                  color: colors.textSecondary,
                ),
              ),
            ],
          ),
        ),
        if (showChevron)
          Padding(
            padding: const EdgeInsets.only(left: 6),
            child: Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: colors.textTertiary,
            ),
          ),
      ],
    );
  }
}
