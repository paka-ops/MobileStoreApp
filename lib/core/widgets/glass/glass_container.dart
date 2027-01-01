import 'dart:ui' show ImageFilter;

import 'package:flutter/material.dart';

import '../../constants/app_spacing.dart';
import '../../theme/app_colors.dart';

/// ============================================================================
/// GLASSMORPHISM — socle unique du « verre dépoli » de l'application.
///
/// ⚠️ Aucune couleur nouvelle : le verre est toujours une **version translucide
/// d'une couleur du thème** (`c.card`, `c.fill`, `c.primarySoft`…). La palette
/// (`AppColors`, `ThemeData`, `ColorScheme`) n'est pas touchée.
///
///   GlassContainer(child: Text('Bonjour'))                 // carte en verre
///   GlassContainer.pill(child: ...)                        // pilule (999)
///   GlassContainer(child: ..., tint: c.primarySoft)        // teinte du thème
///   GlassContainer.blurred: false                          // verre statique
///   GlassContainer(child: ..., tintOpacity: 0.22)          // hiérarchie
///
/// Règles du design system :
///   • flou           `ImageFilter.blur` sigma 15 (voir [GlassConfig.sigma])
///   • opacité        **0.94** par défaut ([GlassConfig.cardOpacity]) : le verre
///                    reste perceptiblement translucide mais les cartes sont
///                    franchement visibles (0.10–0.25 les rendait invisibles
///                    sur le dégradé). Une valeur plus basse reste possible
///                    via `tintOpacity` pour une surface purement décorative.
///   • teinte         `c.cardElevated` (blanc / #2C2C2E) par défaut
///   • bordure        1 px `c.glassBorder` (visible en clair et en sombre)
///   • ombres         aucune par défaut (les ombres lourdes sont supprimées)
///
/// PERFORMANCE — règle stricte : `BackdropFilter` est coûteux. À utiliser sur
/// les conteneurs **parents**, les barres fixes et les éléments clés, jamais sur
/// des dizaines de petites cellules d'un `ListView.builder` (préférer alors
/// `GlassContainer(blurred: false)`, qui ne coûte rien).
/// ============================================================================

/// Réglages globaux du verre — un seul endroit à modifier.
class GlassConfig {
  GlassConfig._();

  /// Flou par défaut (px). `BackdropFilter` coûte cher : rester ≤ 20.
  static const double sigma = 15;

  /// Opacité par défaut d'une surface en verre (cartes, panneaux, barres).
  ///
  /// ⚠️ Réglage crucial : à 0.10–0.25 le verre devenait **invisible** sur le
  /// dégradé (constat en conditions réelles). On travaille désormais à 0.94 :
  /// la surface se lit immédiatement, tout en gardant une légère translucidité.
  static const double cardOpacity = 0.94;

  /// Opacité d'un verre **statique** (aucun `BackdropFilter`).
  static const double staticOpacity = 0.94;

  /// Bornes basses conservées pour les surfaces purement décoratives.
  static const double minOpacity = 0.10;
  static const double maxOpacity = 1.0;

  /// Opacité d'un verre **renforcé** : blocs denses qui doivent être
  /// parfaitement lisibles (sections de la page boutique, listes de cartes).
  static const double strongOpacity = 0.96;

  /// Rayons du verre.
  static const double cardRadius = 20; // cartes
  static const double pillRadius = 999; // barres, boutons, champs

  /// Coupe le flou partout (batterie faible, appareil lent, tests widgets).
  static bool blurEnabled = true;
}

class GlassContainer extends StatelessWidget {
  final Widget child;

  /// Intensité du flou. `0` → aucun `BackdropFilter`.
  final double sigma;

  /// Rayon des coins (ignoré si [borderRadius] est fourni).
  final double radius;

  /// Rayon libre (coins haut seulement, formes mixtes…).
  final BorderRadiusGeometry? borderRadius;

  /// Couleur d'origine du thème (jamais une couleur inventée).
  final Color? tint;

  /// Opacité du voile. Bornée par [GlassConfig] sauf si [blurred] est `false`.
  final double? tintOpacity;

  /// Opacité de la bordure 1 px (0.12 par défaut).
  final double borderOpacity;

  /// Couleur explicite de la bordure (sinon `c.glassBorder`).
  final Color? borderColor;

  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  /// `false` → verre statique : voile translucide **sans** `BackdropFilter`.
  /// À utiliser dans les listes longues (perf).
  final bool blurred;

  /// Liseré lumineux en haut de la surface (profondeur « verre »).
  final bool highlight;

  /// Ombre optionnelle — aucune par défaut.
  final List<BoxShadow>? shadow;

  const GlassContainer({
    super.key,
    required this.child,
    this.sigma = GlassConfig.sigma,
    this.radius = GlassConfig.cardRadius,
    this.borderRadius,
    this.tint,
    this.tintOpacity,
    this.borderOpacity = 0.12,
    this.borderColor,
    this.padding,
    this.margin,
    this.blurred = true,
    this.highlight = true,
    this.shadow,
  });

  /// Variante « verre renforcé » : voile à 0.94 et **sans flou**, pour les
  /// blocs qui doivent rester franchement visibles sur le dégradé (sections
  /// denses, cartes empilées). Transparence conservée mais sans ambiguïté.
  const GlassContainer.strong({
    super.key,
    required this.child,
    this.radius = GlassConfig.cardRadius,
    this.borderRadius,
    this.tint,
    this.borderColor,
    this.borderOpacity = 0.85,
    this.padding,
    this.margin,
    this.highlight = true,
    this.shadow,
  })  : sigma = 0,
        tintOpacity = GlassConfig.strongOpacity,
        blurred = false;

  /// Variante pilule (`BorderRadius.circular(999)`).
  const GlassContainer.pill({
    super.key,
    required this.child,
    this.sigma = GlassConfig.sigma,
    this.tint,
    this.tintOpacity,
    this.borderOpacity = 0.12,
    this.borderColor,
    this.padding,
    this.margin,
    this.blurred = true,
    this.highlight = true,
    this.shadow,
  })  : radius = GlassConfig.pillRadius,
        borderRadius = null;

  @override
  Widget build(BuildContext context) {
    final DashColors c = DashColors(context);

    final double opacity = (tintOpacity ??
            (blurred ? GlassConfig.cardOpacity : GlassConfig.staticOpacity))
        .clamp(0.0, 1.0);

    final BorderRadiusGeometry shape =
        borderRadius ?? BorderRadius.circular(radius);

    final bool useBlur = blurred && sigma > 0 && GlassConfig.blurEnabled;

    // `cardElevated` : blanc en clair, #2C2C2E en sombre — la carte se détache
    // du fond dans les deux thèmes (avec `card` seul, elle se confondait en
    // mode sombre).
    final Color fill = (tint ?? c.cardElevated).withValues(alpha: opacity);
    final Color stroke = borderColor ?? c.glassBorder;

    Widget surface = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: shape,
        border: Border.all(color: stroke, width: 1),
        boxShadow: shadow,
        gradient: highlight
            ? LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.white
                      .withValues(alpha: c.isDark ? 0.04 : 0.10),
                  Colors.white.withValues(alpha: 0),
                ],
              )
            : null,
      ),
      child: child,
    );

    if (useBlur) {
      surface = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: surface,
      );
    }

    final Widget clipped = ClipRRect(
      borderRadius: shape is BorderRadius
          ? shape
          : BorderRadius.circular(radius),
      child: surface,
    );

    if (margin == null) return clipped;
    return Padding(padding: margin!, child: clipped);
  }
}

/// ============================================================================
/// HALOS D'ARRIÈRE-PLAN — rendent le flou perceptible.
///
/// Un `BackdropFilter` sur un fond parfaitement uni ne se voit pas : on place
/// donc derrière le contenu 2 à 3 halos radiaux très doux, construits
/// uniquement à partir des couleurs existantes du thème.
///
///   Stack(children: [GlassHaloBackground(), ...contenu])
/// ============================================================================
class GlassHaloBackground extends StatelessWidget {
  const GlassHaloBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final DashColors c = DashColors(context);

    return IgnorePointer(
      child: Stack(
        children: [
          Positioned(
            top: -60,
            right: -80,
            child: _Halo(
              color: c.primary.withValues(alpha: c.isDark ? 0.20 : 0.16),
              size: 340,
            ),
          ),
          Positioned(
            top: 220,
            left: -110,
            child: _Halo(
              color: c.accent.withValues(alpha: c.isDark ? 0.14 : 0.12),
              size: 320,
            ),
          ),
          Positioned(
            bottom: -90,
            right: -60,
            child: _Halo(
              color: c.primary.withValues(alpha: c.isDark ? 0.14 : 0.10),
              size: 360,
            ),
          ),
        ],
      ),
    );
  }
}

class _Halo extends StatelessWidget {
  final Color color;
  final double size;

  const _Halo({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [color, color.withValues(alpha: 0)],
        ),
      ),
    );
  }
}
