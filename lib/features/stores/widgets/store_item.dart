import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/constants/app_spacing.dart';
import 'package:mobile_store_app/core/services/sound_service.dart';
import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/core/theme/app_text_styles.dart';
import 'package:mobile_store_app/core/utils/color_utils.dart';
import 'package:mobile_store_app/core/widgets/common/primitives.dart';
import 'package:mobile_store_app/features/stores/controllers/store_actions_controller.dart';
import 'package:mobile_store_app/features/stores/widgets/store_delete_dialog.dart';
import 'package:mobile_store_app/features/stores/widgets/store_update_dialog.dart';
import 'package:mobile_store_app/shared/models/Store.dart';
import 'package:mobile_store_app/features/store_detail/store_detail_screen.dart' hide appDarkMode, DashColors, AppColors;
import 'package:mobile_store_app/shared/services/user_service.dart';
import 'package:mobile_store_app/shared/widgets/cards/gradient_info_card.dart';
import 'package:mobile_store_app/utils/message.dart';

/// ============================================================================
/// STORE ITEM — carte d'une boutique dans la liste d'accueil.
///
/// Présentation alignée sur `StoreCategoryCard` (l'écran de détail) :
///   • carte blanche rayon `lg`, ombre douce qui passe à `floatingShadow`
///     en 220 ms `easeOut` quand les actions sont dépliées, pression
///     `PressableScale` (0.98) comme les cartes du design system
///   • en-tête : pastille circulaire pastel 48 px (déterministe du nom)
///     + nom (titre de carte 15.5 / w700) + emplacement en sous-titre —
///     l'adresse remplace le texte d'aide devenu superflu (« Appuyez pour
///     ouvrir… » est désormais indiqué une seule fois, dans l'en-tête de
///     section de la liste)
///   • pastille d'accès circulaire `fill` avec chevron / croix animés,
///     comme le bouton d'expansion des cartes de catégorie
///   • séparateur `hairline`, puis les deux mêmes informations (« Magasin »,
///     « Admin »/« Staff ») en `GradientCardChip` (pilules du design system)
///   • actions dépliées en fondu + ouverture verticale (`AnimatedCrossFade`
///     220 ms, la même mécanique que la carte de catégorie) : trois boutons
///     horizontaux icône + libellé — Modifier en contour, Supprimer en
///     teinte danger *thémée* (clair/sombre), Fermer en `fill`
///
/// Interactions inchangées :
///   • appui simple → ouvre le détail, ou referme les actions si dépliées
///   • appui long → bascule les actions
///
/// Toute la logique réseau des dialogues reste dans
/// [StoreActionsController] et les deux boîtes de dialogue dédiées.
/// ============================================================================
class StoreItem extends StatefulWidget {
  final Store store;
  final List<Store> otherStores;
  final VoidCallback? onRefresh;
  final void Function(bool value) isDeleted;

  const StoreItem({
    super.key,
    required this.isDeleted,
    required this.store,
    required this.otherStores,
    this.onRefresh,
  });

  @override
  State<StoreItem> createState() => _StoreItemState();
}

class _StoreItemState extends State<StoreItem> {
  final StoreActionsController _actions = StoreActionsController();

  bool _showActions = false;
  late Store _store;

  @override
  void initState() {
    super.initState();
    _store = widget.store;
  }

  @override
  void didUpdateWidget(covariant StoreItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    _store = widget.store;
  }

  /// Ouvre la fiche boutique en excluant la boutique courante de la liste des
  /// « autres boutiques » (même filtrage que l'original).
  void _openStoreDetails() {
    final List<Store> filteredStores = List<Store>.from(widget.otherStores)
      ..removeWhere((item) => item.id == _store.id);

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => StoreDetailScreen(
          store: _store,
          userType: UserService.userType ?? '',
          otherStores: filteredStores,
        ),
      ),
    );
  }

  /// Ouvre le dialogue de modification (non fermable au clic extérieur).
  void _openUpdateDialog() {
    showStoreUpdateDialog(
      context: context,
      store: _store,
      actions: _actions,
      onUpdated: (Store updatedStore) {
        if (!mounted) return;
        setState(() {
          _store = updatedStore;
          _showActions = false;
        });
        widget.onRefresh?.call();
        showSuccessMessage("Boutique mise à jour avec succès !", context);
      },
    );
  }

  /// Ouvre le dialogue de suppression.
  void _openDeleteDialog() {
    showStoreDeleteDialog(
      context: context,
      store: _store,
      actions: _actions,
      onDeleted: () {
        if (!mounted) return;
        showSuccessMessage("Boutique ${_store.name} supprimée", context);
        widget.isDeleted(true);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkMode,
      builder: (context, _, __) {
        final DashColors colors = DashColors(context);

        final Color pastel = AppColorUtils.pastelForName(_store.name, colors);
        final Color pastelIcon = AppColorUtils.iconTint(pastel);

        final bool isEmployer = (UserService.userType ?? "") == "employer";
        final String location = (_store.location != null &&
                _store.location!.trim().isNotEmpty)
            ? _store.location!.trim()
            : "Adresse non renseignée";

        return PressableScale(
          // PressableScale joue déjà le son de pression : ne pas le
          // rejouer ici (anciennement joué par le closure InkWell).
          onTap: () {
            if (_showActions) {
              setState(() => _showActions = false);
              return;
            }
            _openStoreDetails();
          },
          onLongPress: () => setState(() => _showActions = !_showActions),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            decoration: BoxDecoration(
              color: colors.card,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              boxShadow:
                  _showActions ? colors.floatingShadow : colors.cardShadow,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // --- HEADER (même recette que StoreCategoryCard) ---
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                  child: Row(
                    children: [
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: AppSizes.categoryIcon,
                        height: AppSizes.categoryIcon,
                        decoration: BoxDecoration(
                          color: pastel,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.storefront_rounded,
                          color: pastelIcon,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _store.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.cardTitle.copyWith(
                                color: colors.textPrimary,
                                fontSize: 15.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTextStyles.bodySecondary.copyWith(
                                color: colors.textSecondary,
                                fontSize: 12.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Pastille d'accès `fill` des cartes de catégorie :
                      // chevron vers la fiche, croix quand les actions
                      // sont dépliées (bascule en fondu 200 ms).
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: colors.fill,
                          shape: BoxShape.circle,
                        ),
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 200),
                          child: Icon(
                            _showActions
                                ? Icons.close_rounded
                                : Icons.chevron_right_rounded,
                            key: ValueKey<bool>(_showActions),
                            color: colors.textSecondary,
                            size: 19,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // --- DÉTAILS : filet + informations en pilules ---
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(height: 1, color: colors.hairline),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          GradientCardChip(
                            icon: Icons.store_mall_directory_outlined,
                            label: "Magasin",
                          ),
                          const SizedBox(width: 8),
                          GradientCardChip(
                            icon: Icons.verified_user_rounded,
                            label: isEmployer ? "Admin" : "Staff",
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // --- ACTIONS (dépliage identique à la carte de catégorie) ---
                AnimatedCrossFade(
                  duration: const Duration(milliseconds: 220),
                  sizeCurve: Curves.easeOut,
                  crossFadeState: _showActions
                      ? CrossFadeState.showSecond
                      : CrossFadeState.showFirst,
                  firstChild: const SizedBox(width: double.infinity),
                  secondChild: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Row(
                      children: [
                        Expanded(
                          child: StoreActionButton(
                            icon: Icons.edit_outlined,
                            label: "Modifier",
                            color: colors.textPrimary,
                            backgroundColor: Colors.transparent,
                            labelColor: colors.textPrimary,
                            borderColor: colors.border,
                            onTap: () {
                              setState(() => _showActions = false);
                              _openUpdateDialog();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: StoreActionButton(
                            icon: Icons.delete_outline_rounded,
                            label: "Supprimer",
                            color: colors.danger,
                            backgroundColor: colors.dangerSoft,
                            labelColor: colors.danger,
                            onTap: () {
                              setState(() => _showActions = false);
                              _openDeleteDialog();
                            },
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: StoreActionButton(
                            icon: Icons.close_rounded,
                            label: "Fermer",
                            color: colors.textSecondary,
                            backgroundColor: colors.fill,
                            labelColor: colors.textPrimary,
                            onTap: () =>
                                setState(() => _showActions = false),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Bouton d'action de la barre dépliée — même géométrie que
/// `StoreCategoryActionButton` : icône 16 + libellé 12.5 / w600 centrés,
/// rayon `sm`, fond teinté (ou contour si [borderColor] est fourni).
class StoreActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final Color backgroundColor;
  final Color labelColor;

  /// Bordure du bouton (variante contour, comme « Modifier » d'une
  /// catégorie) ; `null` → aucun contour.
  final Color? borderColor;

  final VoidCallback onTap;

  const StoreActionButton({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.backgroundColor,
    required this.labelColor,
    this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: backgroundColor,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.sm),
        onTap: SoundService.press(onTap),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.sm),
            border: borderColor != null
                ? Border.all(color: borderColor!, width: 1.2)
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 16, color: color),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTextStyles.button.copyWith(
                    fontSize: 12.5,
                    color: labelColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
