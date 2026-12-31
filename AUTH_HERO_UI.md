# 🖼️ Écrans d'entrée — « héro immersif » (palette boutique)

Refonte des **trois écrans d'entrée** dans l'esprit de la maquette de référence
(gros titre centré, CTA pilule pleine largeur, second CTA en verre dépoli,
mention légale discrète) — mais avec **la palette de la page `store_detail`**
(lavande / violet de marque / rose d'accent / encre), aucune trace du vert de la
maquette. **Aucune image de fond** : le décor est un dégradé de marque, avec un
**emblème 3D « store icon »** (icône détourée) en haut de l'écran.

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
│   fond dégradé de marque + halos diffus   │
│  [ marque / retour ]        [ thème ]     │  ← AuthHeroTopBar
│                                           │
│            (respiration / halo violet)    │  ← heroSpaceFactor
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
| `heroSpaceFactor` | respiration minimale en haut (0.12 accueil et connexion, 0.0 inscription). |
| `emblem` | emblème affiché dans la zone haute, au-dessus du titre (`AuthStoreEmblem`) : 156 accueil, 104 connexion, 84 inscription. |

## 2. Emblème 3D (`AuthStoreEmblem`)

Le seul visuel des écrans d'entrée est un **store icon 3D** détouré :

| Élément | Détail |
|---|---|
| Asset embarqué | `assets/images/store_icon_3d.png` — 1 024 × 1 024, **fond transparent**, 484 Ko |
| Livrable 4K | `assets/images/store_icon_3d_4k.png` — **4 096 × 4 096**, transparent, 3,4 Mo (hors bundle : remplacer l'asset embarqué par ce fichier suffit) |
| Rendu | icône posée sur un halo violet radial (`primary` 15 % clair / 24 % sombre), taille passée par `size` |
| Mémoire | `cacheWidth = size × devicePixelRatio` : même en 4K, le bitmap décodé reste minuscule |

Le fond reste un dégradé : aucune image plein cadre n'est chargée.

## 3. Fond (`AuthHeroBackdrop`) — sans image

Plus aucune photo ni illustration : le décor est **uniquement** un dégradé de
marque rehaussé de deux halos radiaux très diffus. Rien n'est chargé depuis les
assets (aucun bitmap en mémoire, aucun `pubspec` à modifier).

| Couche | Clair | Sombre |
|---|---|---|
| Dégradé vertical `0 → 0.45 → 1` | `#E8E4F3` → `#F0EDF7` → `#F5F5F7` | `#1B1826` → `#181528` → `#121214` |
| Halo violet (haut, centre `(0, -0.55)`, rayon 1.1) | violet 14 % | violet 22 % |
| Halo rose (bas-gauche, centre `(-0.9, 0.9)`, rayon 0.9) | rose 10 % | rose 14 % |

## 4. Surfaces en verre (UI transparente)

Aucune surface n'est opaque : le dégradé de fond reste visible derrière l'UI.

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

## 5. Couleurs (aucune couleur nouvelle)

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

### Asset livré

| Fichier | Format | Usage |
|---|---|---|
Aucun asset d'image n'est nécessaire : les écrans n'embarquent que des
dégradés (coût mémoire nul, rendu identique sur tous les écrans).

## 6. Composants exposés

| Widget | Usage |
|---|---|
| `AuthHeroShell` | coque complète (fond, emblème, barre haute, titres, CTA, légale) |
| `AuthStoreEmblem` | emblème 3D « store icon » (icône détourée + halo violet) |
| `AuthHeroBackdrop` | fond seul (illustration + voiles) |
| `AuthHeroTopBar` | barre haute (leading / trailing) |
| `AuthHeroBrandMark` | pastille logo `boutika.png` + « BouTiKa » + sous-titre |
| `AuthHeroIconButton` / `AuthHeroBackButton` / `AuthHeroThemeToggle` | pastilles verre (retour, thème) |
| `AuthPillButton` | CTA principal (pilule encre / claire) |
| `AuthGlassButton` | CTA secondaire en verre dépoli |
| `AuthGlassPanel` | panneau de verre dépoli (formulaires) |
| `AuthLegalText` | mention légale avec fragments en gras |

## 7. Comportements conservés

- Connexion : `LoginController`, `Navigator.pushReplacement` vers
  `WelcomeScreen(stores, userType)`, message « Identifiants incorrects ».
- Inscription : `SignupController`, stepper 3 étapes, messages et délais
  identiques (`Compte creer avec success`, retour `/login` après 3 s).
- Bascule thème clair / sombre : `appDarkMode`, présente sur les trois écrans.
- Un CTA « Créer un compte » a été ajouté sous le bouton de connexion
  (même parcours que depuis l'accueil) : c'est le second bouton de la maquette.

## 8. Fichiers retirés

`welcome_hero.dart`, `login_header.dart`, `signup_header.dart` : leur contenu
est repris par `AuthHeroShell` (titres, marque, pastilles). Le bandeau
`WelcomeHighlightsBar` est conservé et réutilisé dans le héro.
