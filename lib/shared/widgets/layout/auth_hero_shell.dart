import 'dart:ui';

import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/constants/app_spacing.dart';
import 'package:mobile_store_app/core/services/sound_service.dart';
import 'package:mobile_store_app/core/theme/app_colors.dart';
import 'package:mobile_store_app/core/theme/app_text_styles.dart';
import 'package:mobile_store_app/core/widgets/buttons/app_button.dart';

/// ============================================================================
/// AUTH HERO SHELL — coque « héro immersif » des écrans d'entrée.
///
/// Reprend la composition de la maquette de référence (titre + promesse en bas,
/// CTA pilule pleine largeur, second CTA en verre dépoli, mention légale
/// discrète) mais avec **la palette de la page boutique (`store_detail`)** :
/// lavande, violet de marque, rose d'accent, encre et surfaces blanches.
/// Le fond illustré de la maquette a été retiré : décor 100 % dégradé de
/// marque, sans aucune image.
///
/// Le rendu suit le thème courant (`DashColors`) :
///
///   | Élément            | Clair                         | Sombre              |
///   |--------------------|-------------------------------|---------------------|
///   | Fond               | lavande `#E8E4F3` → `#F5F5F7` | `#1B1826` → `#121214` |
///   | Titre / promesse   | encre `#1A1A1A` / gris        | `#F2F2F7` / gris    |
///   | CTA principal      | pilule encre (texte blanc)    | pilule claire (texte encre) |
///   | CTA secondaire     | verre clair, bordure blanche  | verre blanc 12 %    |
///
/// **Aucune image de fond** : le décor est un dégradé de marque (lavande
/// `#E8E4F3` → `#F5F5F7` en clair, `#1B1826` → `#121214` en sombre) rehaussé de
/// deux halos radiaux très diffus (violet en haut, rose en bas à gauche). Le
/// seul visuel est l'emblème 3D « store icon » ([AuthStoreEmblem], PNG
/// détouré : `assets/images/store_icon_3d.png`, version 4K fournie à part).
///
/// Contenu : [title], [subtitle], [child] (formulaire, bandeau…), [actions]
/// (CTA), [legalText]. Les écrans ne fournissent que le contenu et les
/// callbacks : aucune logique métier ici.
/// ============================================================================

// ---------------------------------------------------------------------------
// COQUE
// ---------------------------------------------------------------------------
class AuthHeroShell extends StatelessWidget {
  /// Titre principal (« Bienvenue », « Connexion »…).
  final String title;

  /// Promesse / consigne affichée sous le titre.
  final String subtitle;

  /// Bloc libre inséré sous la promesse (formulaire, stepper, bandeau).
  final Widget? child;

  /// CTA empilés sous [child] (16 px au-dessus, 12 px entre eux).
  final List<Widget> actions;

  /// Mention légale en bas de page ; `null` pour la masquer.
  final String? legalText;

  /// Icône / emblème affiché dans la zone haute, au-dessus du titre
  /// (typiquement `AuthStoreEmblem`).
  final Widget? emblem;

  /// Élément de gauche de la barre haute (marque ou bouton retour).
  final Widget? topLeading;

  /// Élément de droite de la barre haute (bascule de thème…).
  final Widget? topTrailing;

  /// Hauteur réservée à l'illustration avant le bloc de contenu,
  /// exprimée en fraction de la hauteur d'écran (0 → 0.5).
  final double heroSpaceFactor;

  /// Marge intérieure du bloc de contenu.
  final EdgeInsetsGeometry contentPadding;

  /// `true` (défaut) : le bloc de contenu est plaqué en bas de l'écran, comme
  /// sur la maquette. `false` : le contenu suit le fil, idéal pour les
  /// formulaires longs (inscription) qui défilent naturellement.
  final bool anchorBottom;

  /// `true` : [child] occupe **toute la hauteur restante** (hauteur bornée, pas
  /// de défilement externe). Indispensable pour un `Stepper` horizontal, qui
  /// contient un `Expanded` + `ListView` et exige donc une hauteur finie.
  final bool expandContent;

  const AuthHeroShell({
    super.key,
    required this.title,
    required this.subtitle,
    this.child,
    this.actions = const <Widget>[],
    this.legalText,
    this.emblem,
    this.topLeading,
    this.topTrailing,
    this.heroSpaceFactor = 0.30,
    this.contentPadding = const EdgeInsets.symmetric(horizontal: 24),
    this.anchorBottom = true,
    this.expandContent = false,
  });

  @override
  Widget build(BuildContext context) {
    final DashColors colors = DashColors(context);

    // Bloc de titres (titre + promesse), commun aux deux mises en page.
    final Widget headings = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: AppTextStyles.display.copyWith(
            color: colors.textPrimary,
            fontSize: 30,
          ),
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 12),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: AppTextStyles.body.copyWith(
              color: colors.textSecondary,
              height: 1.5,
            ),
          ),
        ],
      ],
    );

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          const Positioned.fill(child: AuthHeroBackdrop()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final double heroSpace = constraints.maxHeight *
                    heroSpaceFactor.clamp(0.0, 0.5).toDouble();

                // ---- Mode « contenu étendu » : pas de défilement externe,
                // [child] reçoit une hauteur bornée (Stepper, onglets…).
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
                      Padding(padding: contentPadding, child: headings),
                      const SizedBox(height: 16),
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
                        Padding(
                          padding: contentPadding,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              for (int i = 0; i < actions.length; i++) ...[
                                if (i > 0) const SizedBox(height: 12),
                                actions[i],
                              ],
                            ],
                          ),
                        ),
                      if (legalText != null)
                        Padding(
                          padding: contentPadding,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 18),
                            child: AuthLegalText(text: legalText!),
                          ),
                        ),
                      const SizedBox(height: 16),
                    ],
                  );
                }

                // ---- Mode « une page » : deux groupes — barre haute +
                // respiration d'un côté, bloc de contenu de l'autre.
                // `spaceBetween` plaque le bloc en bas (maquette) sans
                // `Spacer` : aucun flex en hauteur non bornée, donc aucun
                // conflit avec les champs de formulaire.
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
                            const SizedBox(height: 24),
                            child!,
                          ],
                          if (actions.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            for (int i = 0; i < actions.length; i++) ...[
                              if (i > 0) const SizedBox(height: 12),
                              actions[i],
                            ],
                          ],
                          if (legalText != null) ...[
                            const SizedBox(height: 18),
                            AuthLegalText(text: legalText!),
                          ],
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ],
                );

                return SingleChildScrollView(
                  padding: EdgeInsets.zero,
                  child: ConstrainedBox(
                    constraints:
                        BoxConstraints(minHeight: constraints.maxHeight),
                    child: body,
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// FOND : illustration + voiles aux couleurs de la marque
// ---------------------------------------------------------------------------
class AuthHeroBackdrop extends StatelessWidget {
  const AuthHeroBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    final DashColors colors = DashColors(context);
    final bool isDark = colors.isDark;

    const Color lightTop = AppColors.primaryGradientStart; // #E8E4F3
    const Color lightMid = Color(0xFFF0EDF7);
    const Color lightBottom = AppColors.primaryGradientEnd; // #F5F5F7
    const Color darkTop = AppColors.darkBackgroundWash; // #1B1826
    const Color darkMid = Color(0xFF181528);
    const Color darkBottom = AppColors.darkBackground; // #121214

    return DecoratedBox(
      // 1. Fond de marque : dégradé lavande (clair) / nuit violette (sombre).
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: const [0.0, 0.45, 1.0],
          colors: isDark
              ? [darkTop, darkMid, darkBottom]
              : [lightTop, lightMid, lightBottom],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 2. Halo violet en haut (profondeur derrière les titres).
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0, -0.55),
                radius: 1.1,
                colors: [
                  colors.primary.withValues(alpha: isDark ? 0.22 : 0.14),
                  colors.primary.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),

          // 3. Halo rose très diffus en bas à gauche (trace de marque).
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(-0.9, 0.9),
                radius: 0.9,
                colors: [
                  colors.accent.withValues(alpha: isDark ? 0.14 : 0.10),
                  colors.accent.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// EMBLÈME 3D « STORE ICON » (icône 4K détourée, posée sur le dégradé)
// ---------------------------------------------------------------------------

/// Emblème 3D « boutique » : icône détourée (fond transparent) posée sur un
/// halo violet doux. Aucune image de fond plein cadre : c'est le seul visuel
/// des écrans d'entrée.
class AuthStoreEmblem extends StatelessWidget {
  /// Côté de l'icône en pixels logiques (le halo occupe 1.5×).
  final double size;

  /// Asset de l'icône (1 024 × 1 024, alpha).
  static const String asset = 'assets/images/store_icon_3d.png';

  const AuthStoreEmblem({super.key, this.size = 152});

  @override
  Widget build(BuildContext context) {
    final DashColors colors = DashColors(context);

    return SizedBox(
      width: size * 1.55,
      height: size * 1.55,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Halo violet derrière l'icône (profondeur, « spotlight »).
          Container(
            width: size * 1.5,
            height: size * 1.5,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  colors.primary.withValues(alpha: colors.isDark ? 0.24 : 0.15),
                  colors.primary.withValues(alpha: 0.0),
                ],
              ),
            ),
          ),
          Image.asset(
            asset,
            width: size,
            height: size,
            fit: BoxFit.contain,
            filterQuality: FilterQuality.high,
            // Le fichier source peut être remplacé par la version 4K sans
            // coût mémoire : on décode à la taille affichée.
            cacheWidth:
                (size * MediaQuery.devicePixelRatioOf(context)).round(),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// BARRE HAUTE : marque / retour + action (bascule de thème)
// ---------------------------------------------------------------------------
class AuthHeroTopBar extends StatelessWidget {
  final Widget? leading;
  final Widget? trailing;

  const AuthHeroTopBar({super.key, this.leading, this.trailing});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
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

/// Signature de marque posée sur le héro (pastille logo + « BouTiKa »).
class AuthHeroBrandMark extends StatelessWidget {
  final String? caption;

  const AuthHeroBrandMark({super.key, this.caption});

  @override
  Widget build(BuildContext context) {
    final DashColors colors = DashColors(context);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.all(2),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: colors.isDark ? 0.18 : 0.55),
            shape: BoxShape.circle,
            boxShadow: colors.softShadow,
          ),
          child: ClipOval(
            child: Image.asset(
              'assets/images/boutika.png',
              height: 34,
              width: 34,
              fit: BoxFit.cover,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "BouTiKa",
              style: AppTextStyles.brand.copyWith(color: colors.textPrimary),
            ),
            if (caption != null)
              Text(
                caption!,
                style: AppTextStyles.label.copyWith(
                  color: colors.textSecondary,
                  fontStyle: FontStyle.italic,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Pastille d'icône en verre dépoli (retour, bascule de thème…).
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
    final DashColors colors = DashColors(context);

    final Widget button = Material(
      color: Colors.white.withValues(alpha: colors.isDark ? 0.10 : 0.40),
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: SoundService.press(onPressed),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: Colors.white.withValues(alpha: colors.isDark ? 0.18 : 0.75),
              width: 1.1,
            ),
          ),
          child: Icon(icon, size: 19, color: colors.textPrimary),
        ),
      ),
    );

    if (tooltip == null) return button;
    return Tooltip(message: tooltip!, child: button);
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

/// Bascule clair / sombre (le choix est mémorisé par `appDarkMode`).
class AuthHeroThemeToggle extends StatelessWidget {
  const AuthHeroThemeToggle({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: appDarkMode,
      builder: (context, isDark, _) => AuthHeroIconButton(
        icon: isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
        tooltip: isDark
            ? 'Activer le thème clair'
            : 'Activer le thème sombre',
        onPressed: () => appDarkMode.value = !isDark,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// CTA
// ---------------------------------------------------------------------------

/// CTA principal : pilule encre (encre claire + texte encre en mode sombre).
class AuthPillButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isLoading;

  const AuthPillButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final DashColors colors = DashColors(context);

    return AppButton.primary(
      label: label,
      icon: icon,
      onPressed: onPressed,
      isLoading: isLoading,
      height: AppSizes.primaryButtonHeight,
      background: colors.ink,
      foreground: colors.onInk,
    );
  }
}

/// CTA secondaire : pilule en verre dépoli bordée de blanc.
class AuthGlassButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isLoading;

  const AuthGlassButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.isLoading = false,
  });

  @override
  Widget build(BuildContext context) {
    final DashColors colors = DashColors(context);
    final bool isDark = colors.isDark;

    return AppButton.secondary(
      label: label,
      icon: icon,
      onPressed: onPressed,
      isLoading: isLoading,
      height: AppSizes.primaryButtonHeight,
      background: Colors.white.withValues(alpha: isDark ? 0.10 : 0.42),
      foreground: colors.textPrimary,
      borderColor: Colors.white.withValues(alpha: isDark ? 0.20 : 0.80),
    );
  }
}

// ---------------------------------------------------------------------------
// MENTION LÉGALE
// ---------------------------------------------------------------------------
class AuthLegalText extends StatelessWidget {
  /// Texte complet ; [highlights] en sont mis en valeur (gras, encre).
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
    final DashColors colors = DashColors(context);

    final TextStyle base = AppTextStyles.caption.copyWith(
      fontSize: 11.5,
      height: 1.55,
      color: colors.textSecondary,
    );
    final TextStyle emphasized = base.copyWith(
      color: colors.textPrimary,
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
// PANNEAU EN VERRE DÉPOLI (formulaires posés sur le héro)
// ---------------------------------------------------------------------------
class AuthGlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const AuthGlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    final DashColors colors = DashColors(context);
    final bool isDark = colors.isDark;

    return ClipRRect(
      borderRadius: BorderRadius.circular(AppRadius.xxl),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
        child: Container(
          padding: padding,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: isDark ? 0.10 : 0.42),
            borderRadius: BorderRadius.circular(AppRadius.xxl),
            border: Border.all(
              color: Colors.white.withValues(alpha: isDark ? 0.18 : 0.75),
              width: 1.1,
            ),
            boxShadow: colors.softShadow,
          ),
          child: child,
        ),
      ),
    );
  }
}
