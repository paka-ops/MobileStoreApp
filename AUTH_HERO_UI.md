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

`assets/images/auth_hero.jpg` (sac + plante + pièces, rendu 3D lavande) est
recouvert de trois voiles dérivés des jetons du thème :

| Couche | Rôle |
|---|---|
| Voile coloré | blanc 8 % (clair) / `#1B1826` 55 % (sombre) — garde l'image dans la famille lavande |
| Dégradé vertical `0 → 0.26 → 0.62 → 1` | `#E8E4F3` → quasi transparent → `#E8E4F3` 66 % → `#F5F5F7` 97 % (clair) ; `#1B1826` → `#121214` (sombre) : l'image se fond dans le fond de page |
| Halo radial violet | profondeur « spotlight » derrière le sujet |

## 3. Couleurs (aucune couleur nouvelle)

| Élément | Clair | Sombre |
|---|---|---|
| Fond | `primaryGradientStart #E8E4F3` → `primaryGradientEnd #F5F5F7` | `darkBackgroundWash #1B1826` → `darkBackground #121214` |
| Titre | `textPrimary #1A1A1A` | `darkTextPrimary #F2F2F7` |
| Promesse / légale | `textSecondary #8E8E93` | `darkTextSecondary #9A9AA1` |
| CTA principal | pilule **encre** `#1A1A1A`, texte blanc | pilule **claire** `#F2F2F7`, texte encre (le « bouton blanc » de la maquette) |
| CTA secondaire | verre `card` 66 %, bordure blanche 90 % | verre blanc 14 %, bordure blanche 22 % |
| Panneau de formulaire | `card` 70 % + flou 18 + bordure blanche | `darkCard` 55 % + flou 18 |
| Focus des champs | violet `#9C27B0` (via le thème) | `#CE93D8` |

## 4. Composants exposés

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

## 5. Comportements conservés

- Connexion : `LoginController`, `Navigator.pushReplacement` vers
  `WelcomeScreen(stores, userType)`, message « Identifiants incorrects ».
- Inscription : `SignupController`, stepper 3 étapes, messages et délais
  identiques (`Compte creer avec success`, retour `/login` après 3 s).
- Bascule thème clair / sombre : `appDarkMode`, présente sur les trois écrans.
- Un CTA « Créer un compte » a été ajouté sous le bouton de connexion
  (même parcours que depuis l'accueil) : c'est le second bouton de la maquette.

## 6. Fichiers retirés

`welcome_hero.dart`, `login_header.dart`, `signup_header.dart` : leur contenu
est repris par `AuthHeroShell` (titres, marque, pastilles). Le bandeau
`WelcomeHighlightsBar` est conservé et réutilisé dans le héro.
