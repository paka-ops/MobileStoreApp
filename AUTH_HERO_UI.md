# 🔐 Écrans d'entrée — alignés sur la page boutique

Accueil pré-login, connexion et inscription sont bâtis avec **exactement les
mêmes primitives que `store_detail_screen.dart`** : aucune palette parallèle,
aucun composant inventé, aucune valeur magique.

| Écran | Fichier | Rôle |
|---|---|---|
| Accueil pré-login (`/`) | `lib/features/welcome/welcome_pre_login_screen.dart` | « Bienvenue » + pastilles d'infos + 2 CTA + mentions légales |
| Connexion (`/login`) | `lib/features/auth/login_screen.dart` | « Connexion » + `AuthPanel` contenant `LoginForm` |
| Inscription | `lib/features/auth/signup_screen.dart` | « Créer votre compte » + progression + `Stepper` 3 étapes |

Socle commun : **`AuthHeroShell`**
(`lib/shared/widgets/layout/auth_hero_shell.dart`).

---

## 1. Règle de base

> Les écrans d'entrée n'ont pas de design propre : ils **empruntent** le design
> system. Si la page boutique change, les écrans d'entrée changent avec elle.

| Élément | Primitive utilisée | Identique à `store_detail_screen.dart` |
|---|---|---|
| Fond | `AppBackground` (branché dans `MaterialApp.builder`) | ✅ dégradé lavande `#E8E4F3 → #F5F5F7 → #FAFAFA`, sombre `#1B1826 → #121214` |
| Cartes / panneaux | `AppCard` (rayon `AppRadius.lg` = 16, `c.softShadow`, bordure transparente) | ✅ |
| CTA | `AppButton.primary` (pilule encre, hauteur `AppSizes.primaryButtonHeight` = 52) / `AppButton.secondary` | ✅ |
| Champs | `AppTextField` (fond `c.fill`, rayon 16, focus `c.primary`) | ✅ |
| Typographie | `AppTextStyles.h1` / `subtitle` / `caption` / `chip` / `brand` | ✅ |
| Couleurs | `DashColors(context)` — clair **et** sombre | ✅ |
| Espaces / rayons | `Spacing.*`, `AppRadius.*`, `AppSizes.*` | ✅ |
| Barre haute | `AppIconButton` (pastille circulaire `c.card` + ombre) | ✅ même bouton que les en-têtes |

Conséquences :

* **La bascule clair / sombre fonctionne** : `AuthHeroThemeToggle` (barre haute
  des trois écrans) pilote le même `appDarkMode` que la page boutique.
* Les accents restent ceux de l'app : violet `#9C27B0` (progression, focus,
  étape active), rose `#E91E8C` (alertes douces), gris iOS pour le texte.

## 2. Composition (`AuthHeroShell`)

```
┌──────────────────────────────────────────┐
│  dégradé lavande (AppBackground)          │
│  [ pastille logo + BouTiKa ]   [ ☾ thème ]│  ← AuthHeroTopBar
│                                           │
│        emblème 3D sur pastille c.card     │  ← AuthStoreEmblem
│                                           │
│            Titre (AppTextStyles.h1)       │
│          promesse (subtitle, gris iOS)    │
│        child (AuthPanel / chips / step)   │
│        ▐ CTA primaire (pilule encre) ▐    │  ← AuthPrimaryButton
│        ▐ CTA secondaire (bordure)    ▐    │  ← AuthSecondaryButton
│   mention légale (caption, centrée)       │  ← AuthLegalText
└──────────────────────────────────────────┘
```

| Réglage | Effet |
|---|---|
| `anchorBottom: true` (défaut) | bloc de contenu plaqué en bas (`spaceBetween`), aucun `Spacer` : pas de conflit avec les champs. |
| `expandContent: true` | `child` reçoit une **hauteur bornée** (obligatoire pour le `Stepper` horizontal, qui contient un `Expanded` + `ListView`). |
| `heroSpaceFactor` | respiration haute (0.14 accueil, 0.10 connexion, 0.0 inscription). |
| `emblem` | `AuthStoreEmblem` 128 accueil (verre) / 108 connexion / 84 inscription. |
| `frosted: true` | accueil uniquement : bloc de contenu posé sur une **feuille de verre dépoli** (§3 bis). |
| `topTrailing` | `AuthHeroThemeToggle` par défaut (bascule clair / sombre). |

## 3. Visuel — emblème 3D

| Élément | Détail |
|---|---|
| Asset embarqué | `assets/images/store_icon_3d.png` — 1 024 × 1 024, fond transparent |
| Livrable 4K | `assets/images/store_icon_3d_4k.png` — 4 096 × 4 096 (hors bundle) |
| Couleurs | **toiture rouge vif** `#E8272C`, **murs blancs**, porte rouge, vitrine gris froid |
| Rendu | icône détourée centrée sur une pastille : `c.fill` (connexion, inscription) ou verre translucide (`glass: true`, accueil) — **aucun halo coloré** |
| Mémoire | `cacheWidth = (size − 2 × inset) × devicePixelRatio` |

> La pastille est volontairement `c.fill` (et non `c.card`) : les murs de l'icône
> étant blancs, il faut une surface légèrement contrastée pour la détacher.

## 3 bis. Effet de transparence — accueil (`frosted: true`)

```
fond lavande + 2 halos (violet 30 %, rose 20 %)
   ┌ barre haute (marque · thème) ┐
   │      emblème (pastille verre) │
   ╭───────────────────────────────╮
   │  feuille de verre dépoli       │  ClipRRect(top 26) + BackdropFilter(blur 22)
   │  Colors.white 55 % (sombre 6%) │  + liseré blanc (1 px) + ombre de feuille
   │  titre · promesse · pastilles  │
   │  CTA primaire · CTA secondaire │
   │  mention légale                │
   ╰───────────────────────────────╯
```

* Les pastilles d'informations passent en verre (`AuthInfoBar(glass: true)`) :
  `Colors.white` 60 % (sombre 8 %) + liseré blanc, icône en `c.primary`.
* Les halos placés **derrière** la feuille donnent de la matière au flou : sans
  eux, un fond déjà uniforme ne rendrait pas l'effet visible.
* Les CTA restent des `AppButton` opaques : la lisibilité prime sur l'effet.

## 4. Composants exposés (`shared/widgets/ui_kit.dart`)

| Widget | Rôle |
|---|---|
| `AuthHeroShell` | coque complète (barre haute, emblème, titres, CTA, légale) |
| `AuthHeroTopBar` / `AuthHeroBrandMark` | barre haute, signature BouTiKa (pastille `AppCard` 40 px) |
| `AuthHeroIconButton` / `AuthHeroBackButton` | `AppIconButton` (retour) |
| `AuthHeroThemeToggle` | bascule `appDarkMode` |
| `AuthPrimaryButton` / `AuthSecondaryButton` | `AppButton.primary` / `.secondary` |
| `AuthPanel` | `AppCard` du design system |
| `AuthLegalText` | mention légale (`AppTextStyles.caption`) |
| `AuthStoreEmblem` | emblème 3D |
| `AuthProgressBar` / `AuthInfoBar` | progression (segments `c.primary`/`c.fill`) / `SoftChip` d'informations |

## 5. Comportements conservés

- Connexion : `LoginController`, `Navigator.pushReplacement` vers
  `WelcomeScreen(stores, userType)`, message « Identifiants incorrects ».
- Inscription : `SignupController`, stepper 3 étapes, mêmes validateurs et
  messages, `Compte creer avec success`, retour `/login` après 3 s.
- Routes `/`, `/login`, push vers `EmployerFormPage` inchangés.
- CTA « Créer un compte » sous « Se connecter ».
- Bascule clair / sombre disponible sur les trois écrans (comme avant).

## 6. Fichiers retirés

`welcome_hero.dart`, `login_header.dart`, `signup_header.dart`,
`welcome_highlights_bar.dart`, `signup_progress_bar.dart` — remplacés par les
widgets ci-dessus et par les primitives du design system.
