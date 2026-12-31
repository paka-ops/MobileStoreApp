# 🔐 Écrans d'entrée — identité « sombre professionnelle »

Accueil pré-login, connexion et inscription partagent une identité **graphite
neutre**, pensée pour une application de gestion : aucun dégradé pastel, aucun
halo coloré, aucun effet de verre. Un **seul accent** (bleu) porte l'action.

| Écran | Fichier | Rôle |
|---|---|---|
| Accueil pré-login (`/`) | `lib/features/welcome/welcome_pre_login_screen.dart` | « Bienvenue » + informations clés + 2 CTA + mentions légales |
| Connexion (`/login`) | `lib/features/auth/login_screen.dart` | « Connexion » + panneau contenant `LoginForm` |
| Inscription | `lib/features/auth/signup_screen.dart` | « Créer votre compte » + progression + `Stepper` 3 étapes |

Socle commun : **`AuthHeroShell`**
(`lib/shared/widgets/layout/auth_hero_shell.dart`).

---

## 1. Palette — `AuthPalette`

Ces tokens sont **volontairement hors `DashColors`** : les écrans d'entrée sont
toujours en graphite, même quand l'application est en thème clair.

| Token | Valeur | Usage |
|---|---|---|
| `backgroundTop` → `backgroundBottom` | `#0F1115` → `#12151A` → `#16181D` | fond (dégradé vertical très doux) |
| `surface` | `#15181E` | panneaux, bouton secondaire, pastilles d'icône |
| `field` | `#101317` | fond des champs de saisie |
| `border` / `borderStrong` | `#262B33` / `#333A44` | bordures 1 px, séparateurs |
| `textPrimary` | `#F4F6F9` | titres, textes saisis, libellés de CTA |
| `textSecondary` | `#9AA1AC` | promesses, libellés de champs |
| `textTertiary` | `#6B7280` | mentions légales, icônes de champ |
| `accent` / `accentStrong` | `#3B82F6` / `#2563EB` | CTA principal, focus, progression, étape active |
| `danger` / `success` | `#EF4444` / `#22C55E` | erreurs (snackbar) / validations |

**Rayons & géométrie** : boutons 12 · panneaux 16 · pastilles 10 · champs 12 ·
hauteur de contrôle 52 · marge d'écran 20 · entre-deux champs 14.

> Plus aucune pilule (rayon 100), plus de flou `BackdropFilter`, plus de halo :
> ce sont précisément les éléments qui donnaient un rendu « grand public ».

## 2. Composition (`AuthHeroShell`)

```
┌──────────────────────────────────────────┐
│   fond graphite (aucune image)            │
│  [ marque / retour ]        [ action ]    │  ← AuthHeroTopBar
│                                           │
│            emblème 3D (size)              │  ← AuthStoreEmblem
│                                           │
│            Titre (28 w700)                │
│          promesse (14, 1.5)               │
│            child (panneau / bandeau)      │
│        ▐ CTA accent pleine largeur ▐      │  ← AuthPrimaryButton
│        ▐ CTA secondaire bordée     ▐      │  ← AuthSecondaryButton
│   mention légale (11.5, centrée)          │  ← AuthLegalText
└──────────────────────────────────────────┘
```

Réglages de mise en page :

| Réglage | Effet |
|---|---|
| `anchorBottom: true` (défaut) | bloc de contenu plaqué en bas (`spaceBetween`) : aucun `Spacer`, donc aucun conflit avec les champs. |
| `anchorBottom: false` | le contenu suit le fil. |
| `expandContent: true` | `child` reçoit une **hauteur bornée** (obligatoire pour le `Stepper` horizontal, qui contient un `Expanded` + `ListView`). |
| `heroSpaceFactor` | respiration haute (0.14 accueil, 0.10 connexion, 0.0 inscription). |
| `emblem` | emblème de la zone haute (`AuthStoreEmblem`) : 132 accueil, 96 connexion, 76 inscription. |

Le sous-arbre est forcé en **thème sombre** (`buildAppTheme(true)`) pour que les
composants Material hérités (champs, `Stepper`, snackbars) restent lisibles sur
le graphite.

## 3. Visuel — emblème 3D « store icon »

| Élément | Détail |
|---|---|
| Asset embarqué | `assets/images/store_icon_3d.png` — 1 024 × 1 024, fond transparent, 484 Ko |
| Livrable 4K | `assets/images/store_icon_3d_4k.png` — 4 096 × 4 096, transparent, 3,4 Mo (hors bundle) |
| Rendu | icône posée **à nu** sur le graphite : aucun halo, aucune image plein cadre |
| Mémoire | `cacheWidth = size × devicePixelRatio` : la version 4K peut remplacer l'asset sans coût |

## 4. Composants exposés

| Widget | Rôle |
|---|---|
| `AuthHeroShell` | coque complète (fond, emblème, barre haute, titres, CTA, légale) |
| `AuthHeroBackdrop` | fond graphite |
| `AuthHeroTopBar` / `AuthHeroBrandMark` | barre haute, signature BouTiKa (carré blanc 32 px) |
| `AuthHeroIconButton` / `AuthHeroBackButton` | pastilles carrées bordées (retour) |
| `AuthPrimaryButton` / `AuthSecondaryButton` | CTA accent / CTA bordé |
| `AuthPanel` | panneau graphite des formulaires |
| `authInputDecoration(label, icon?, suffix?)` | style unique des champs (surface, bordure, focus accent) |
| `AuthLegalText` | mention légale, fragments en `textSecondary` |
| `AuthStoreEmblem` | emblème 3D |
| `AuthProgressBar` / `AuthInfoBar` | progression d'inscription / bandeau d'informations |

## 5. Champs de saisie

`authInputDecoration` remplace les trois styles qui coexistaient
(`AppTextField`, `_inputStyle` de l'inscription) sur ces trois écrans :
fond `#101317`, bordure 1 px `#262B33`, focus accent 1.4 px, erreur `#EF4444`,
rayon 12, libellé 13.5 `textSecondary`, icône de préfixe `textTertiary`.

`AppTextField` du socle n'est **pas modifié** (il conserve son style du design
system pour les autres écrans).

## 6. Comportements conservés

- Connexion : `LoginController`, `Navigator.pushReplacement` vers
  `WelcomeScreen(stores, userType)`, message « Identifiants incorrects ».
- Inscription : `SignupController`, stepper 3 étapes, mêmes validateurs et
  messages, `Compte creer avec success`, retour `/login` après 3 s.
- Routes `/`, `/login`, push vers `EmployerFormPage` inchangés.
- Un CTA « Créer un compte » reste disponible sous « Se connecter ».

## 7. Changements d'ergonomie assumés

- La **bascule clair / sombre n'est plus proposée** sur les écrans d'entrée (le
  graphite ne dépend pas du thème) : elle reste accessible après connexion, sur le
  tableau de bord (`appDarkMode`).
- Les rayons passent de la pilule (100) à 12 / 16 et le verre dépoli est
  supprimé : rendu « logiciel de gestion » plutôt que « app grand public ».

## 8. Fichiers retirés

`welcome_hero.dart`, `login_header.dart`, `signup_header.dart`,
`welcome_highlights_bar.dart`, `signup_progress_bar.dart` — remplacés par les
widgets du socle (`AuthStoreEmblem`, `AuthHeroBrandMark`, `AuthInfoBar`,
`AuthProgressBar`, `AuthLegalText`).
