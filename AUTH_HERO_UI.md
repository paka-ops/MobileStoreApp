# 🖼️ Écrans d'entrée — « héro immersif » (palette boutique)

Refonte des **trois écrans d'entrée** dans l'esprit de la maquette de référence
(illustration plein cadre, gros titre centré, CTA pilule pleine largeur, second
CTA en verre dépoli, mention légale discrète) — mais avec **la palette de la
page `store_detail`** (lavande / violet de marque / rose d'accent / encre),
aucune trace du vert de la maquette.

| Écran | Fichier | Rôle |
|---|---|---|
| Accueil pré-login (`/`) | `lib/features/welcome/welcome_pre_login_screen.dart` | « Bienvenue » + bandeau d'avantages + 2 CTA + mentions légales |
| Connexion (`/login`) | `lib/features/auth/login_screen.dart` | « Connexion » + panneau de verre contenant `LoginForm` |
| Inscription | `lib/features/auth/signup_screen.dart` | « Créer votre compte » + progression + `Stepper` 3 étapes |

Le socle visuel commun est **`AuthHeroShell`**
(`lib/shared/widgets/layout/auth_hero_shell.dart`).

---

## 1. Composition (`AuthHeroShell`)

```
┌──────────────────────────────────────────┐
│  illustration plein cadre (cover) + voiles│
│  [ marque / retour ]        [ thème ]     │  ← AuthHeroTopBar
│                                           │
│            (respiration héro)             │  ← heroSpaceFactor
│                                           │
│                Titre (30 w700)            │
│           promesse (14, 2 lignes)         │
│              child (formulaire…)          │
│        ▐ CTA pilule encre pleine ▐        │  ← AuthPillButton
│        ▐ CTA verre dépoli bordé  ▐        │  ← AuthGlassButton
│   mention légale (11.5, centrée)          │  ← AuthLegalText
└──────────────────────────────────────────┘
```

Trois réglages de mise en page :

| Réglage | Effet |
|---|---|
| `anchorBottom: true` (défaut) | le bloc de contenu est **plaqué en bas** (`MainAxisAlignment.spaceBetween`), comme la maquette. Aucun `Spacer` ni `IntrinsicHeight` → aucun conflit avec les champs de formulaire. |
| `anchorBottom: false` | le contenu suit le fil et défile naturellement. |
| `expandContent: true` | `child` reçoit une **hauteur bornée** (toute la hauteur restante, pas de scroll externe). Obligatoire pour le `Stepper` horizontal de l'inscription : il contient un `Expanded` + `ListView` et lève une exception sans hauteur finie. |
| `heroSpaceFactor` | zone réservée à l'illustration (0.30 accueil, 0.12 connexion, 0.0 inscription). |

## 2. Fond (`AuthHeroBackdrop`)

`assets/images/auth_hero.jpg` — **emblème 3D « boutique »** (logo) en
**2160 × 3840 (4K portrait)** : vitrine stylisée symétrique, auvent satiné
lavande/violet, arêtes dorées, deux plantes, intérieur flou sans produit
identifiable, aucune enseigne ni lettrage. Il est posé sur un dégradé lavande
puis recouvert de trois voiles dérivés des jetons du thème :

| Couche | Rôle |
|---|---|
| Voile coloré | `#E8E4F3` 16 % (clair) / `#1B1826` 58 % (sombre) — garde l'image dans la famille lavande du thème |
| Dégradé vertical `0 → 0.26 → 0.62 → 1` | `#E8E4F3` → quasi transparent → `#E8E4F3` 66 % → `#F5F5F7` 97 % (clair) ; `#1B1826` → `#121214` (sombre) : l'image se fond dans le fond de page |
| Halo radial violet | profondeur « spotlight » derrière le sujet |

## 3. Surfaces en verre (UI transparente)

Aucune surface n'est opaque : l'illustration reste visible derrière l'UI.

| Surface | Mise en œuvre |
|---|---|
| Panneau des formulaires | `AuthGlassPanel` : `ClipRRect` + `BackdropFilter(σ = 22)` + blanc 42 % / 10 % + bordure blanche |
| Bandeau d'avantages | `WelcomeHighlightsBar` : flou σ = 18 + blanc 42 % / 10 % |
| CTA secondaire | `AuthGlassButton` : blanc 42 % / 10 % bordé de blanc |
| Pastilles d'icônes | `AuthHeroIconButton` : blanc 40 % / 10 % bordé de blanc |
| Champs | fond translucide (`AppTextField.fillColor`) au lieu du `fill` opaque du thème |
| Stepper de l'inscription | `canvasColor: Colors.transparent` → le `Material` du bandeau ne peint plus d'aplat |
| CTA principal | **seul élément opaque** (pilule encre / claire) : il porte l'action principale |

> `AppTextField` gagne un paramètre optionnel `fillColor` (défaut `c.fill`) :
> aucun écran existant n'est modifié.

## 4. Couleurs (aucune couleur nouvelle)

| Élément | Clair | Sombre |
|---|---|---|
| Fond | `primaryGradientStart #E8E4F3` → `primaryGradientEnd #F5F5F7` | `darkBackgroundWash #1B1826` → `darkBackground #121214` |
| Titre | `textPrimary #1A1A1A` | `darkTextPrimary #F2F2F7` |
| Promesse / légale | `textSecondary #8E8E93` | `darkTextSecondary #9A9AA1` |
| CTA principal | pilule **encre** `#1A1A1A`, texte blanc | pilule **claire** `#F2F2F7`, texte encre (le « bouton blanc » de la maquette) |
| CTA secondaire | verre blanc 42 %, bordure blanche 80 % | verre blanc 10 %, bordure blanche 20 % |
| Panneau de formulaire | verre blanc 42 % + flou 22 + bordure blanche 75 % | verre blanc 10 % + flou 22 + bordure blanche 18 % |
| Champs de formulaire | verre blanc 55 % (`AppTextField.fillColor`) | verre blanc 8 % |
| Pastilles (retour, thème, logo) | verre blanc 40 % | verre blanc 10 % |
| Champs de l'inscription | verre blanc 55 % (`_inputStyle`) + `canvasColor` transparent sur le `Stepper` | verre blanc 10 % |
| Focus des champs | violet `#9C27B0` (via le thème) | `#CE93D8` |

### Assets livrés

| Fichier | Format | Usage |
|---|---|---|
| `assets/images/auth_hero.jpg` | JPEG 2160 × 3840 (4K portrait, 330 Ko) | fond des trois écrans d'entrée |
| `assets/images/boutique_logo_3d_4096.jpg` | JPEG 4096 × 4096 (1,3 Mo) | le logo 3D seul, en 4K carré, pour réutilisation (store listing, splash, présentation) — hors bundle |

L'image du héro est décodée à la largeur réelle de l'écran
(`cacheWidth = largeur × devicePixelRatio`) : le fichier reste en 4K sans coûter
~33 Mo de bitmap sur les appareils modestes.

## 5. Composants exposés

| Widget | Usage |
|---|---|
| `AuthHeroShell` | coque complète (fond, barre haute, titres, CTA, légale) |
| `AuthHeroBackdrop` | fond seul (illustration + voiles) |
| `AuthHeroTopBar` | barre haute (leading / trailing) |
| `AuthHeroBrandMark` | pastille logo `boutika.png` + « BouTiKa » + sous-titre |
| `AuthHeroIconButton` / `AuthHeroBackButton` / `AuthHeroThemeToggle` | pastilles verre (retour, thème) |
| `AuthPillButton` | CTA principal (pilule encre / claire) |
| `AuthGlassButton` | CTA secondaire en verre dépoli |
| `AuthGlassPanel` | panneau de verre dépoli (formulaires) |
| `AuthLegalText` | mention légale avec fragments en gras |

## 6. Comportements conservés

- Connexion : `LoginController`, `Navigator.pushReplacement` vers
  `WelcomeScreen(stores, userType)`, message « Identifiants incorrects ».
- Inscription : `SignupController`, stepper 3 étapes, messages et délais
  identiques (`Compte creer avec success`, retour `/login` après 3 s).
- Bascule thème clair / sombre : `appDarkMode`, présente sur les trois écrans.
- Un CTA « Créer un compte » a été ajouté sous le bouton de connexion
  (même parcours que depuis l'accueil) : c'est le second bouton de la maquette.

## 7. Fichiers retirés

`welcome_hero.dart`, `login_header.dart`, `signup_header.dart` : leur contenu
est repris par `AuthHeroShell` (titres, marque, pastilles). Le bandeau
`WelcomeHighlightsBar` est conservé et réutilisé dans le héro.
