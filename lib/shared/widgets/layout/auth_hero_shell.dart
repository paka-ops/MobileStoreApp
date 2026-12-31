import 'package:flutter/material.dart';

import 'package:mobile_store_app/core/services/sound_service.dart';
import 'package:mobile_store_app/core/theme/app_theme.dart';

/// ============================================================================
/// ÉCRANS D'ENTRÉE — socle « sombre professionnel ».
///
/// Les trois écrans d'entrée (accueil, connexion, inscription) partagent une
/// identité **graphite** volontairement neutre, indépendante du thème
/// clair/sombre de l'application :
///
///   • Fond        graphite `#0F1115` → `#16181D` (aucun dégradé pastel)
///   • Surfaces    `#15181E` + bordure 1 px `#262B33`
///   • Textes      `#F4F6F9` / `#9AA1AC` / `#6B7280`
///   • Accent      **un seul** bleu `#3B82F6` (focus, CTA, progression)
///   • Rayons      boutons 12 · panneaux 16 · pastilles 10 (aucune pilule)
///
/// Le seul visuel est l'emblème 3D « store icon »
/// (`assets/images/store_icon_3d.png`, PNG détouré), posé à nu sur le fond.
///
/// ⚠️ Ces tokens sont **hors `DashColors`** : c'est un choix assumé — l'écran
/// d'entrée est toujours en graphite, même quand l'app est en thème clair. Le
/// sous-arbre reste en `ThemeMode.dark` (`buildAppTheme(true)`) pour que les
/// composants Material (champs, `Stepper`, snackbars) restent lisibles.
/// ============================================================================
class AuthPalette {
  AuthPalette._();

  // ---- Fond ----------------------------------------------------------------
  static const Color backgroundTop = Color(0xFF0F1115);
  static const Color backgroundBottom = Color(0xFF16181D);
  static const Color background = backgroundTop;

  // ---- Surfaces ------------------------------------------------------------
  static const Color surface = Color(0xFF15181E);
  static const Color field = Color(0xFF101317);
  static const Color border = Color(0xFF262B33);
  static const Color borderStrong = Color(0xFF333A44);

  // ---- Textes --------------------------------------------------------------
  static const Color textPrimary = Color(0xFFF4F6F9);
  static const Color textSecondary = Color(0xFF9AA1AC);
  static const Color textTertiary = Color(0xFF6B7280);

  // ---- Accent unique -------------------------------------------------------
  static const Color accent = Color(0xFF3B82F6);
  static const Color accentStrong = Color(0xFF2563EB);
  static const Color accentSoft = Color(0x1F3B82F6);
  static const Color onAccent = Color(0xFFFFFFFF);

  // ---- Sémantique ----------------------------------------------------------
  static const Color danger = Color(0xFFEF4444);
  static const Color success = Color(0xFF22C55E);

  // ---- Géométrie -----------------------------------------------------------
  static const double radiusButton = 12;
  static const double radiusPanel = 16;
  static const double radiusSquare = 10;
  static const double controlHeight = 52;
}

// ---------------------------------------------------------------------------
// COQUE
// ---------------------------------------------------------------------------
class AuthHeroShell extends StatelessWidget {
  /// Titre principal (« Bienvenue », « Connexion »…).
  final String title;

  /// Promesse / consigne affichée sous le titre.
  final String subtitle;

  /// Bloc libre inséré sous la promesse (formulaire, bandeau).
  final Widget? child;

  /// CTA empilés sous [child] (24 px au-dessus, 12 px entre eux).
  final List<Widget> actions;

  /// Mention légale en bas de page ; `null` pour la masquer.
  final String? legalText;

  /// Emblème affiché dans la zone haute, au-dessus du titre
  /// (typiquement `AuthStoreEmblem`).
  final Widget? emblem;

  /// Élément de gauche de la barre haute (marque ou bouton retour).
  final Widget? topLeading;

  /// Élément de droite de la barre haute (action éventuelle).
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
    this.heroSpaceFactor = 0.16,
    this.contentPadding = const EdgeInsets.symmetric(horizontal: 24),
    this.anchorBottom = true,
    this.expandContent = false,
  });

  @override
  Widget build(BuildContext context) {
    // Sous-arbre forcé en thème sombre : les composants Material hérités
    // (champs, Stepper, snackbars) restent lisibles sur le graphite.
    return Theme(
      data: buildAppTheme(true),
      child: Builder(builder: _buildShell),
    );
  }

  Widget _buildShell(BuildContext context) {
    // Bloc de titres (titre + promesse), commun aux deux mises en page.
    final Widget headings = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 28,
            height: 1.2,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.5,
            color: AuthPalette.textPrimary,
          ),
        ),
        if (subtitle.isNotEmpty) ...[
          const SizedBox(height: 10),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              fontWeight: FontWeight.w400,
              color: AuthPalette.textSecondary,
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
          if (i > 0) const SizedBox(height: 12),
          actions[i],
        ],
      ],
    );

    return Scaffold(
      backgroundColor: AuthPalette.background,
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
                      const SizedBox(height: 16),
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
                        Padding(padding: contentPadding, child: actionsBlock),
                      if (legalText != null)
                        Padding(
                          padding: contentPadding,
                          child: Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: AuthLegalText(text: legalText!),
                          ),
                        ),
                      const SizedBox(height: 16),
                    ],
                  );
                }

                // ---- Mode « une page » : barre haute + emblème en haut, bloc
                // de contenu plaqué en bas. `spaceBetween` évite tout flex en
                // hauteur non bornée (donc tout conflit avec les champs).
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
                            const SizedBox(height: 22),
                            child!,
                          ],
                          if (actions.isNotEmpty) ...[
                            const SizedBox(height: 24),
                            actionsBlock,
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
// FOND
// ---------------------------------------------------------------------------
class AuthHeroBackdrop extends StatelessWidget {
  const AuthHeroBackdrop({super.key});

  @override
  Widget build(BuildContext context) {
    return const DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          stops: [0.0, 0.55, 1.0],
          colors: [
            AuthPalette.backgroundTop,
            Color(0xFF12151A),
            AuthPalette.backgroundBottom,
          ],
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
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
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

/// Signature de marque : carré blanc arrondi (logo BouTiKa) + nom + signature.
class AuthHeroBrandMark extends StatelessWidget {
  final String? caption;

  const AuthHeroBrandMark({super.key, this.caption});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 32,
          height: 32,
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFFFF),
            borderRadius: BorderRadius.circular(AuthPalette.radiusSquare),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(7),
            child: Image.asset(
              'assets/images/boutika.png',
              fit: BoxFit.contain,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              "BouTiKa",
              style: TextStyle(
                fontSize: 15,
                height: 1.2,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.2,
                color: AuthPalette.textPrimary,
              ),
            ),
            if (caption != null)
              Text(
                caption!,
                style: const TextStyle(
                  fontSize: 11,
                  height: 1.3,
                  fontWeight: FontWeight.w500,
                  color: AuthPalette.textTertiary,
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Bouton d'icône carré bordé (retour, action).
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
    final Widget button = Material(
      color: AuthPalette.surface,
      borderRadius: BorderRadius.circular(AuthPalette.radiusSquare),
      child: InkWell(
        borderRadius: BorderRadius.circular(AuthPalette.radiusSquare),
        onTap: SoundService.press(onPressed),
        child: Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AuthPalette.radiusSquare),
            border: Border.all(color: AuthPalette.border, width: 1),
          ),
          child: Icon(icon, size: 18, color: AuthPalette.textPrimary),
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

// ---------------------------------------------------------------------------
// CTA
// ---------------------------------------------------------------------------

/// CTA principal : aplat accent (bleu), texte blanc, rayon 12.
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
    return _AuthButton(
      label: label,
      icon: icon,
      isLoading: isLoading,
      onPressed: onPressed,
      background: AuthPalette.accent,
      foreground: AuthPalette.onAccent,
    );
  }
}

/// CTA secondaire : fond surface, bordure 1 px, texte clair.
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
    return _AuthButton(
      label: label,
      icon: icon,
      isLoading: isLoading,
      onPressed: onPressed,
      background: AuthPalette.surface,
      foreground: AuthPalette.textPrimary,
      border: AuthPalette.borderStrong,
    );
  }
}

/// Cœur visuel des CTA (hauteur 52, rayon 12, états pressé / désactivé).
class _AuthButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool isLoading;
  final Color background;
  final Color foreground;
  final Color? border;

  const _AuthButton({
    required this.label,
    required this.onPressed,
    required this.background,
    required this.foreground,
    this.icon,
    this.isLoading = false,
    this.border,
  });

  @override
  State<_AuthButton> createState() => _AuthButtonState();
}

class _AuthButtonState extends State<_AuthButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool enabled = widget.onPressed != null && !widget.isLoading;

    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: AnimatedScale(
        scale: _pressed && enabled ? 0.985 : 1.0,
        duration: const Duration(milliseconds: 120),
        child: Material(
          color: widget.background,
          borderRadius: BorderRadius.circular(AuthPalette.radiusButton),
          child: InkWell(
            enableFeedback: false,
            borderRadius: BorderRadius.circular(AuthPalette.radiusButton),
            onHighlightChanged: (value) =>
                setState(() => _pressed = value && enabled),
            onTap: enabled
                ? () {
                    SoundService.playPress();
                    widget.onPressed!();
                  }
                : null,
            child: Container(
              height: AuthPalette.controlHeight,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(AuthPalette.radiusButton),
                border: widget.border == null
                    ? null
                    : Border.all(color: widget.border!, width: 1),
              ),
              child: widget.isLoading
                  ? SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(widget.foreground),
                      ),
                    )
                  : Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (widget.icon != null) ...[
                          Icon(widget.icon, size: 18, color: widget.foreground),
                          const SizedBox(width: 8),
                        ],
                        Flexible(
                          child: Text(
                            widget.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              height: 1.2,
                              fontWeight: FontWeight.w600,
                              letterSpacing: 0.1,
                              color: widget.foreground,
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      ),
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
    const TextStyle base = TextStyle(
      fontSize: 11.5,
      height: 1.55,
      fontWeight: FontWeight.w400,
      color: AuthPalette.textTertiary,
    );
    const TextStyle emphasized = TextStyle(
      fontSize: 11.5,
      height: 1.55,
      fontWeight: FontWeight.w600,
      color: AuthPalette.textSecondary,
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
// PANNEAU / CHAMPS
// ---------------------------------------------------------------------------

/// Panneau des formulaires : surface graphite + bordure 1 px (aucun flou).
class AuthPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;

  const AuthPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: AuthPalette.surface,
        borderRadius: BorderRadius.circular(AuthPalette.radiusPanel),
        border: Border.all(color: AuthPalette.border, width: 1),
      ),
      child: child,
    );
  }
}

/// Style commun des champs de saisie des écrans d'entrée.
InputDecoration authInputDecoration({
  required String label,
  IconData? icon,
  Widget? suffix,
}) {
  return InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(
      fontSize: 13.5,
      fontWeight: FontWeight.w500,
      color: AuthPalette.textSecondary,
    ),
    prefixIcon: icon == null
        ? null
        : Padding(
            padding: const EdgeInsets.all(13),
            child: Icon(icon, size: 18, color: AuthPalette.textTertiary),
          ),
    suffixIcon: suffix,
    filled: true,
    fillColor: AuthPalette.field,
    contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 16),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AuthPalette.radiusButton),
      borderSide: const BorderSide(color: AuthPalette.border),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AuthPalette.radiusButton),
      borderSide: const BorderSide(color: AuthPalette.border),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AuthPalette.radiusButton),
      borderSide: const BorderSide(color: AuthPalette.accent, width: 1.4),
    ),
    errorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AuthPalette.radiusButton),
      borderSide: const BorderSide(color: AuthPalette.danger, width: 1.2),
    ),
    focusedErrorBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(AuthPalette.radiusButton),
      borderSide: const BorderSide(color: AuthPalette.danger, width: 1.4),
    ),
  );
}

// ---------------------------------------------------------------------------
// EMBLÈME 3D « STORE ICON »
// ---------------------------------------------------------------------------

/// Emblème 3D « boutique » : icône détourée posée à nu sur le graphite
/// (aucun halo, aucune image de fond plein cadre).
class AuthStoreEmblem extends StatelessWidget {
  /// Côté de l'icône en pixels logiques.
  final double size;

  /// Asset de l'icône (1 024 × 1 024, fond transparent).
  static const String asset = 'assets/images/store_icon_3d.png';

  const AuthStoreEmblem({super.key, this.size = 128});

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      // Version 4K interchangeable : on décode à la taille affichée.
      cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
    );
  }
}

// ---------------------------------------------------------------------------
// BARRE DE PROGRESSION
// ---------------------------------------------------------------------------

/// Progression d'un parcours : segments fins accent / bordure.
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
    return Row(
      children: List.generate(stepCount, (index) {
        return Expanded(
          child: Container(
            height: 3,
            margin: const EdgeInsets.symmetric(horizontal: 3),
            decoration: BoxDecoration(
              color: index <= currentStep
                  ? AuthPalette.accent
                  : AuthPalette.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        );
      }),
    );
  }
}

// ---------------------------------------------------------------------------
// PETITE PASTILLE D'INFORMATION
// ---------------------------------------------------------------------------

/// Bandeau d'informations clés : bordure fine, items séparés par un point.
class AuthInfoBar extends StatelessWidget {
  final List<String> items;

  const AuthInfoBar({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AuthPalette.surface,
        borderRadius: BorderRadius.circular(AuthPalette.radiusButton),
        border: Border.all(color: AuthPalette.border, width: 1),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 6,
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0)
              const Text(
                "·",
                style: TextStyle(
                  fontSize: 12,
                  height: 1.3,
                  color: AuthPalette.borderStrong,
                ),
              ),
            Text(
              items[i],
              style: const TextStyle(
                fontSize: 11.5,
                height: 1.3,
                fontWeight: FontWeight.w500,
                color: AuthPalette.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Espacement standard entre deux champs d'un même panneau.
const double kAuthFieldGap = 14;

/// Padding horizontal standard d'un écran d'entrée.
const EdgeInsets kAuthScreenPadding = EdgeInsets.symmetric(horizontal: 20);
