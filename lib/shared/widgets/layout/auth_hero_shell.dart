import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/constants/app_spacing.dart';
import 'package:mobile_store_app/core/services/sound_service.dart';
import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/core/theme/app_text_styles.dart';
import 'package:mobile_store_app/core/widgets/buttons/app_button.dart';
import 'package:mobile_store_app/core/widgets/cards/app_card.dart';
import 'package:mobile_store_app/core/widgets/common/primitives.dart';

/// ============================================================================
/// ÉCRANS D'ENTRÉE — socle aligné sur le design system « Lavande ».
///
/// ⚠️ Règle de base : **aucun token local, aucune palette parallèle**. Les trois
/// écrans d'entrée sont bâtis avec EXACTEMENT les mêmes primitives que
/// `store_detail_screen.dart` (page de la boutique) :
///
///   • fond          → dégradé `AppBackground` (branché dans `MaterialApp`)
///   • surfaces      → `AppCard` (blanc / `darkCard`), rayon 16, ombre douce
///   • CTA           → `AppButton.primary` (pilule encre) / `.secondary`
///   • champs        → `AppTextField` (fill `c.fill`, Barre de focus `c.primary`)
///   • typographie   → `AppTextStyles` (h1, subtitle, caption, chip, brand)
///   • couleurs      → `DashColors(context)` (clair ET sombre)
///   • rayons/espaces→ `AppRadius`, `Spacing`, `AppSizes`
///
/// Conséquence directe : les écrans d'entrée suivent la bascule clair / sombre
/// de l'application (`appDarkMode`) comme toutes les autres pages.
///
/// Le seul visuel propre aux écrans d'entrée reste l'emblème 3D
/// (`assets/images/store_icon_3d.png`), posé sur une pastille.
///
/// **Effet de transparence** (`frosted: true`, accueil uniquement) : le bloc de
/// contenu est posé sur une feuille « verre » — `BackdropFilter` (flou 22 px) +
/// voile blanc translucide (`Colors.white` 55 % en clair, 6 % en sombre) +
/// liseré lumineux. Deux halos très doux (violet / rose) sont placés derrière la
/// feuille pour que le flou ait de la matière. Les CTA restent les
/// `AppButton` du design system.
/// ============================================================================
class AuthHeroShell extends StatelessWidget {
  /// Titre principal (« Bienvenue », « Connexion »…).
  final String title;

  /// Promesse / consigne affichée sous le titre.
  final String subtitle;

  /// Bloc libre inséré sous la promesse (panneau, bandeau, stepper).
  final Widget? child;

  /// CTA empilés sous [child] (`Spacing.smd` entre eux).
  final List<Widget> actions;

  /// Mention légale en bas de page ; `null` pour la masquer.
  final String? legalText;

  /// Emblème affiché dans la zone haute (typiquement `AuthStoreEmblem`).
  final Widget? emblem;

  /// Élément de gauche de la barre haute (marque ou bouton retour).
  final Widget? topLeading;

  /// Élément de droite de la barre haute (bascule de thème par défaut).
  final Widget? topTrailing;

  /// Hauteur réservée en haut du bloc de contenu, en fraction de l'écran.
  final double heroSpaceFactor;

  /// Marge intérieure du bloc de contenu.
  final EdgeInsetsGeometry contentPadding;

  /// `true` (défaut) : bloc de contenu plaqué en bas.
  final bool anchorBottom;

  /// `true` : [child] occupe toute la hauteur restante (hauteur bornée, pas de
  /// défilement externe). Indispensable à un `Stepper` horizontal, qui contient
  /// un `Expanded` + `ListView` et exige donc une hauteur finie.
  final bool expandContent;

  /// `true` : le bloc de contenu est posé sur une feuille « verre dépoli »
  /// (`BackdropFilter` + voile translucide) — utilisé par l'accueil avant
  /// connexion. Sans effet en mode [expandContent].
  final bool frosted;

  const AuthHeroShell({
    super.key,
    required this.title,
    required this.subtitle,
    this.child,
    this.actions = const <Widget>[],
    this.legalText,
    this.emblem,
    this.topLeading,
    this.topTrailing = const AuthHeroThemeToggle(),
    this.heroSpaceFactor = 0.16,
    this.contentPadding = Spacing.screenH,
    this.anchorBottom = true,
    this.expandContent = false,
    this.frosted = false,
  });

  @override
  Widget build(BuildContext context) {
    final DashColors c = DashColors(context);

    // Bloc de titres (titre + promesse), commun aux deux mises en page.
    final Widget headings = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTextStyles.h1.copyWith(color: c.textPrimary),
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: Spacing.sm),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.subtitle.copyWith(
              color: c.textSecondary,
              height: 1.45,
            ),
          ),
        ],
      ],
    );

    final Widget actionsBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        for (int i = 0; i < actions.length; i++) ...[
          if (i > 0) const SizedBox(height: Spacing.smd),
          actions[i],
        ],
      ],
    );

    // `Scaffold` transparent : le dégradé lavande (ou le fond sombre) de
    // `AppBackground` transparaît, exactement comme sur la page boutique.
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double heroSpace = constraints.maxHeight *
                heroSpaceFactor.clamp(0.0, 0.5).toDouble();

            // ---- Mode « verre dépoli » : barre haute + emblème au-dessus,
            // puis une feuille translucide qui occupe le reste de l'écran.
            if (frosted) {
              return Stack(
                children: [
                  // Halos doux : ils donnent de la matière au flou du verre.
                  Positioned(
                    top: constraints.maxHeight * 0.40,
                    right: -70,
                    child: _AuthGlow(
                      color: c.primary.withValues(
                        alpha: c.isDark ? 0.22 : 0.30,
                      ),
                    ),
                  ),
                  Positioned(
                    top: constraints.maxHeight * 0.58,
                    left: -80,
                    child: _AuthGlow(
                      color: c.accent.withValues(
                        alpha: c.isDark ? 0.16 : 0.20,
                      ),
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      AuthHeroTopBar(
                        leading: topLeading,
                        trailing: topTrailing,
                      ),
                      SizedBox(height: heroSpace * 0.5),
                      if (emblem != null) Center(child: emblem!),
                      const SizedBox(height: Spacing.lg),
                      Expanded(
                        child: _AuthGlassSheet(
                          padding: contentPadding,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              headings,
                              if (child != null) ...[
                                const SizedBox(height: Spacing.xl),
                                child!,
                              ],
                              if (actions.isNotEmpty) ...[
                                const SizedBox(height: Spacing.xl),
                                actionsBlock,
                              ],
                              if (legalText != null) ...[
                                const SizedBox(height: Spacing.lg),
                                AuthLegalText(text: legalText!),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              );
            }

            // ---- Mode « contenu étendu » : pas de défilement externe,
            // [child] reçoit une hauteur bornée (Stepper).
            if (expandContent) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AuthHeroTopBar(
                    leading: topLeading,
                    trailing: topTrailing,
                  ),
                  SizedBox(height: heroSpace),
                  if (emblem != null) Center(child: emblem!),
                  const SizedBox(height: Spacing.lg),
                  Padding(padding: contentPadding, child: headings),
                  const SizedBox(height: Spacing.lg),
                  if (child != null)
                    Expanded(
                      child: Padding(
                        padding: contentPadding,
                        child: child,
                      ),
                    )
                  else
                    const Spacer(),
                  if (actions.isNotEmpty)
                    Padding(padding: contentPadding, child: actionsBlock),
                  if (legalText != null)
                    Padding(
                      padding: contentPadding,
                      child: Padding(
                        padding: const EdgeInsets.only(top: Spacing.md),
                        child: AuthLegalText(text: legalText!),
                      ),
                    ),
                  const SizedBox(height: Spacing.md),
                ],
              );
            }

            // ---- Mode « une page » : barre haute + emblème en haut, bloc de
            // contenu plaqué en bas (`spaceBetween`, sans flex en hauteur non
            // bornée).
            final Widget body = Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: anchorBottom
                  ? MainAxisAlignment.spaceBetween
                  : MainAxisAlignment.start,
              children: [
                Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AuthHeroTopBar(
                      leading: topLeading,
                      trailing: topTrailing,
                    ),
                    SizedBox(height: heroSpace),
                    if (emblem != null) Center(child: emblem!),
                  ],
                ),
                Padding(
                  padding: contentPadding,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      headings,
                      if (child != null) ...[
                        const SizedBox(height: Spacing.xl),
                        child!,
                      ],
                      if (actions.isNotEmpty) ...[
                        const SizedBox(height: Spacing.xl),
                        actionsBlock,
                      ],
                      if (legalText != null) ...[
                        const SizedBox(height: Spacing.lg),
                        AuthLegalText(text: legalText!),
                      ],
                      const SizedBox(height: Spacing.md),
                    ],
                  ),
                ),
              ],
            );

            return SingleChildScrollView(
              padding: EdgeInsets.zero,
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: body,
              ),
            );
          },
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// BARRE HAUTE
// ---------------------------------------------------------------------------
class AuthHeroTopBar extends StatelessWidget {
  final Widget? leading;
  final Widget? trailing;

  const AuthHeroTopBar({super.key, this.leading, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        Spacing.lg,
        Spacing.md,
        Spacing.lg,
        Spacing.sm,
      ),
      child: Row(
        children: [
          if (leading != null) leading! else const SizedBox.shrink(),
          const Spacer(),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Signature de marque : pastille carrée `AppCard` (logo BouTiKa) + nom.
class AuthHeroBrandMark extends StatelessWidget {
  final String? caption;

  const AuthHeroBrandMark({super.key, this.caption});

  @override
  Widget build(BuildContext context) {
    final DashColors c = DashColors(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: AppSizes.avatarSm,
          height: AppSizes.avatarSm,
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: c.glassFillSolid,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.xs),
            child: Image.asset(
              'assets/images/boutika.png',
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(width: Spacing.smd),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "BouTiKa",
              style: AppTextStyles.brand.copyWith(
                color: c.textPrimary,
                fontSize: 16,
              ),
            ),
            if (caption != null)
              Text(
                caption!,
                style: AppTextStyles.label.copyWith(color: c.textSecondary),
              ),
          ],
        ),
      ],
    );
  }
}

/// Bouton d'icône de la barre haute : `AppIconButton` du design system
/// (pastille circulaire `c.card` + ombre douce).
class AuthHeroIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onPressed;
  final String? tooltip;

  const AuthHeroIconButton({
    super.key,
    required this.icon,
    this.onPressed,
    this.tooltip,
  });

  @override
  Widget build(BuildContext context) {
    return AppIconButton(
      icon: icon,
      onTap: onPressed,
      tooltip: tooltip,
    );
  }
}

/// Bouton retour des écrans d'entrée.
class AuthHeroBackButton extends StatelessWidget {
  const AuthHeroBackButton({super.key});

  @override
  Widget build(BuildContext context) {
    return AuthHeroIconButton(
      icon: Icons.arrow_back_ios_new_rounded,
      tooltip: 'Retour',
      onPressed: () => Navigator.of(context).maybePop(),
    );
  }
}

/// Bascule clair / sombre — même mécanisme (`appDarkMode`) et même style
/// d'icône que la bascule de la page boutique.
class AuthHeroThemeToggle extends StatelessWidget {
  const AuthHeroThemeToggle({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkMode,
      builder: (context, isDark, _) {
        return AuthHeroIconButton(
          icon: isDark ? Icons.light_mode_rounded : Icons.dark_mode_outlined,
          tooltip: isDark ? "Thème clair" : "Thème sombre",
          onPressed: () {
            SoundService.playPress();
            appDarkMode.value = !appDarkMode.value;
          },
        );
      },
    );
  }
}

// ---------------------------------------------------------------------------
// CTA
// ---------------------------------------------------------------------------

/// CTA principal : `AppButton.primary` (pilule encre du design system).
class AuthPrimaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isLoading;

  const AuthPrimaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppButton.primary(
      label: label,
      icon: icon,
      isLoading: isLoading,
      onPressed: onPressed,
      height: AppSizes.primaryButtonHeight,
    );
  }
}

/// CTA secondaire : `AppButton.secondary` (bordure fine, fond transparent).
class AuthSecondaryButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isLoading;

  const AuthSecondaryButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    return AppButton.secondary(
      label: label,
      icon: icon,
      isLoading: isLoading,
      onPressed: onPressed,
      height: AppSizes.primaryButtonHeight,
    );
  }
}

// ---------------------------------------------------------------------------
// MENTION LÉGALE
// ---------------------------------------------------------------------------
class AuthLegalText extends StatelessWidget {
  /// Texte complet ; [highlights] en sont mis en valeur.
  final String text;

  /// Fragments mis en avant (conditions, confidentialité…).
  final List<String> highlights;

  /// Texte par défaut des écrans d'entrée.
  static const String defaultText =
      "En continuant, vous acceptez nos Conditions d'utilisation "
      "et notre Politique de confidentialité.";

  static const List<String> _defaultHighlights = <String>[
    "Conditions d'utilisation",
    "Politique de confidentialité",
  ];

  const AuthLegalText({
    super.key,
    required this.text,
    this.highlights = _defaultHighlights,
  });

  @override
  Widget build(BuildContext context) {
    final DashColors c = DashColors(context);

    final TextStyle base = AppTextStyles.caption.copyWith(
      color: c.textTertiary,
      height: 1.5,
    );
    final TextStyle emphasized = base.copyWith(
      color: c.textSecondary,
      fontWeight: FontWeight.w600,
    );

    final List<InlineSpan> spans = <InlineSpan>[];
    int cursor = 0;

    while (cursor < text.length) {
      int nextIndex = -1;
      String nextHighlight = '';

      for (final String highlight in highlights) {
        if (highlight.isEmpty) continue;
        final int index = text.indexOf(highlight, cursor);
        if (index == -1) continue;
        if (nextIndex == -1 || index < nextIndex) {
          nextIndex = index;
          nextHighlight = highlight;
        }
      }

      if (nextIndex == -1) {
        spans.add(TextSpan(text: text.substring(cursor), style: base));
        break;
      }

      if (nextIndex > cursor) {
        spans.add(
          TextSpan(text: text.substring(cursor, nextIndex), style: base),
        );
      }
      spans.add(TextSpan(text: nextHighlight, style: emphasized));
      cursor = nextIndex + nextHighlight.length;
    }

    return Text.rich(
      TextSpan(children: spans),
      textAlign: TextAlign.center,
    );
  }
}

// ---------------------------------------------------------------------------
// PANNEAU
// ---------------------------------------------------------------------------

/// Panneau des formulaires : `AppCard` du design system (rayon 16, ombre
/// douce, fond `c.card`), identique aux cartes de la page boutique.
class AuthPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const AuthPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(Spacing.lg),
  });

  @override
  Widget build(BuildContext context) {
    final DashColors c = DashColors(context);

    return AppCard(
      padding: padding,
      radius: AppRadius.lg,
      // `color` non forcé : `AppCard` utilise `c.cardElevated` (blanc /
      // #2C2C2E), sinon le panneau se confondait avec le fond en mode sombre.
      borderColor: c.border,
      shadow: c.softShadow,
      child: child,
    );
  }
}

// ---------------------------------------------------------------------------
// EMBLÈME 3D « STORE ICON »
// ---------------------------------------------------------------------------

/// Emblème 3D « boutique » : icône détourée posée sur une pastille `c.card`
/// (même traitement qu'un avatar de carte : surface + ombre douce, sans halo
/// coloré).
class AuthStoreEmblem extends StatelessWidget {
  /// Diamètre de la pastille en pixels logiques.
  final double size;

  /// `true` : pastille en verre translucide (accueil), sinon `c.fill` du
  /// design system — indispensable pour détacher les murs blancs de l'icône.
  final bool glass;

  /// Asset de l'icône (1 024 × 1 024, fond transparent) : toiture rouge vif,
  /// murs blancs.
  static const String asset = 'assets/images/store_icon_3d.png';

  const AuthStoreEmblem({super.key, this.size = 128, this.glass = false});

  @override
  Widget build(BuildContext context) {
    final DashColors c = DashColors(context);
    final double inset = size * 0.16;

    final Color fill = glass
        ? (c.isDark
            ? Colors.white.withValues(alpha: 0.22)
            : Colors.white.withValues(alpha: 0.70))
        : c.fill;
    final Color? stroke = glass
        ? (c.isDark
            ? Colors.white.withValues(alpha: 0.16)
            : Colors.white.withValues(alpha: 0.85))
        : null;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        shape: BoxShape.circle,
        border: stroke == null ? null : Border.all(color: stroke, width: 1),
      ),
      child: Padding(
        padding: EdgeInsets.all(inset),
        child: Image.asset(
          asset,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.high,
          // Version 4K interchangeable : on décode à la taille affichée.
          cacheWidth:
              ((size - inset * 2) * MediaQuery.devicePixelRatioOf(context))
                  .round(),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// BARRE DE PROGRESSION
// ---------------------------------------------------------------------------

/// Progression d'un parcours : segments arrondis `c.fill` / `c.primary`.
class AuthProgressBar extends StatelessWidget {
  final int currentStep;
  final int stepCount;

  const AuthProgressBar({
    super.key,
    required this.currentStep,
    this.stepCount = 3,
  });

  @override
  Widget build(BuildContext context) {
    final DashColors c = DashColors(context);

    return Row(
      children: List.generate(stepCount, (index) {
        return Expanded(
          child: Container(
            height: 6,
            margin: const EdgeInsets.symmetric(horizontal: 2),
            decoration: BoxDecoration(
              color: index <= currentStep ? c.primary : c.fill,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        );
      }),
    );
  }
}

// ---------------------------------------------------------------------------
// BANDEAU D'INFORMATIONS
// ---------------------------------------------------------------------------

/// Bandeau d'informations clés : `SoftChip` du design system (même composant
/// que les pastilles d'état de la page boutique).
class AuthInfoBar extends StatelessWidget {
  final List<String> items;
  final List<IconData>? icons;

  /// `true` : pastilles en verre translucide (accueil), sinon `SoftChip` du
  /// design system.
  final bool glass;

  const AuthInfoBar({
    super.key,
    required this.items,
    this.icons,
    this.glass = false,
  });

  @override
  Widget build(BuildContext context) {
    final DashColors c = DashColors(context);

    if (!glass) {
      return Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: Spacing.sm,
        runSpacing: Spacing.sm,
        children: [
          for (int i = 0; i < items.length; i++)
            SoftChip(
              label: items[i],
              icon: icons != null && i < icons!.length ? icons![i] : null,
              color: c.primary,
              softColor: c.primarySoft,
            ),
        ],
      );
    }

    final Color fill = c.isDark
        ? Colors.white.withValues(alpha: 0.22)
        : Colors.white.withValues(alpha: 0.72);
    final Color stroke = c.isDark
        ? Colors.white.withValues(alpha: 0.14)
        : Colors.white.withValues(alpha: 0.95);

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: Spacing.sm,
      runSpacing: Spacing.sm,
      children: [
        for (int i = 0; i < items.length; i++)
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: Spacing.smd,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: fill,
              borderRadius: BorderRadius.circular(AppRadius.sm),
              border: Border.all(color: stroke, width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icons != null && i < icons!.length) ...[
                  Icon(icons![i], size: 14, color: c.primary),
                  const SizedBox(width: 5),
                ],
                Text(
                  items[i],
                  style: AppTextStyles.chip.copyWith(
                    color: c.textPrimary,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// EFFET « VERRE DÉPOLI »
// ---------------------------------------------------------------------------

/// Halo circulaire très doux placé **derrière** la feuille de verre : c'est lui
/// que le `BackdropFilter` floute, ce qui rend la transparence visible.
class _AuthGlow extends StatelessWidget {
  final Color color;
  final double size;

  const _AuthGlow({required this.color, this.size = 280});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(
            colors: [
              color,
              color.withValues(alpha: 0),
            ],
          ),
        ),
      ),
    );
  }
}

/// Feuille « verre dépoli » : flou de ce qui se trouve derrière + voile blanc
/// translucide + liseré clair. Les coins supérieurs reprennent le rayon des
/// feuilles du design system (`AppRadius.xxl`).
class _AuthGlassSheet extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const _AuthGlassSheet({required this.child, required this.padding});

  @override
  Widget build(BuildContext context) {
    final DashColors c = DashColors(context);

    const BorderRadius radius = BorderRadius.vertical(
      top: Radius.circular(AppRadius.xxl),
    );

    final Color fill = c.isDark
        ? Colors.white.withValues(alpha: 0.42)
        : Colors.white.withValues(alpha: 0.74);
    final Color stroke = c.isDark
        ? Colors.white.withValues(alpha: 0.22)
        : Colors.white.withValues(alpha: 0.90);

    return Container(
      decoration: const BoxDecoration(borderRadius: radius),
      child: ClipRRect(
        borderRadius: radius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            decoration: BoxDecoration(
              color: fill,
              borderRadius: radius,
              border: Border(top: BorderSide(color: stroke, width: 1)),
            ),
            child: SingleChildScrollView(
              padding: padding.add(
                const EdgeInsets.only(top: Spacing.xl, bottom: Spacing.md),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
