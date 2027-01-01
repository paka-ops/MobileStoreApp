# 🔎 Passe 11 — Opacité du verre corrigée partout

- **Cause** : le verre travaillait à 0.18 (flouté) / 0.62 (statique) avec une
  bordure à 12 % → sur le dégradé lavande, toutes les cartes, barres et panneaux
  paraissaient **invisibles**, particulièrement en mode sombre.
- **`GlassConfig`** : `cardOpacity` et `staticOpacity` = **0.94**,
  `strongOpacity` = **0.96** ; la borne haute d'opacité passe à 1.0.
- **`GlassContainer`** : teinte par défaut `c.cardElevated` (blanc en clair,
  `#2C2C2E` en sombre) et bordure par défaut `c.glassBorder` (85 %, nette) ;
  liseré interne adouci (0.10 / 0.04).
- **`DashColors`** : `glassFill` et `glassFillSolid` à **0.94**,
  `glassBorder` à **85 %**, `glassField` à 90 % (85 % en sombre).
- **`AppCard`** : teinte `c.cardElevated` par défaut ; `AuthPanel` ne force plus
  `c.card`.
- **Concerne donc** : toutes les `AppCard`, panneaux d'entrée, dialog, bottom
  sheet, barre de navigation flottante, barre d'onglets, en-tête de marque,
  boutons secondaires, boutons d'icône, `OrderCard`, cartes de section de la
  page boutique, et les ~40 écrans passés en `c.glassFillSolid`.
- **Ajustés aussi** : barres de filtres (historique, dépenses, stock, retraits)
  passées de `card` 72 % à `glassFillSolid` ; `history_nav_bar` aligné ;
  feuille et pastilles de l'accueil (mode sombre) remontées à 0.42 / 0.22.
- `GLASSMORPHISM.md` mis à jour (valeurs + justification).

---

# 💸 Passe 10 — Mode emprunt : encaisser une commande CREDIT depuis l'historique

- **`OrderCard`** (`order_story/widgets/order_card.dart`) : nouveau callback
  `onValidateCredit`. Une commande au statut **`CREDIT`** (achat sous prêt)
  affiche, dans son panneau déplié, l'action **« Encaisser le paiement »**
  (`AppButton.soft`, teinte `success`) + une ligne d'explication
  « Commande sous prêt : le passage en « Validé » solde l'impayé ».
- **`OrderStoryScreen`** : `_confirmValidateCredit(order)` — dialogue de
  confirmation (icône `price_check`, montant de la commande) qui appelle
  `OrderService.changeOrderStatus(OrderStatus.VALIDATED.name, orderId, context)`.
- Après succès : `order.status = updated.status` sur l'instance locale (produits
  et contenus déjà chargés conservés), `_runFilterLogic()` réapplique le filtre,
  message « Paiement encaissé — commande validée ». En cas de refus :
  « Opération refusée ».
- Droits : l'action est proposée au **propriétaire** de la boutique et au
  **vendeur** qui a enregistré la commande (même règle que les autres actions
  de la carte).
- Les impayés (rapport général, écran « Impayés ») se mettent à jour
  naturellement puisque la commande n'est plus au statut `CREDIT`.

---

# 👁️ Passe 9 — Sections de la page boutique lisibles en verre

- **Problème** : `_buildEmployeeSection` (et toutes les `_sectionCard` de
  `store_detail_screen.dart`) passaient par un verre flouté à 0.18 → carte
  quasi invisible sur le dégradé + les halos.
- **Nouvelle variante `GlassContainer.strong`** : voile à
  `GlassConfig.strongOpacity` (**0.94**), **sans** `BackdropFilter` (coût nul),
  teinte `c.cardElevated` (blanc en clair, `#2C2C2E` en sombre), bordure 1 px
  `c.border` et ombre douce → surface immédiatement lisible dans les deux
  thèmes, tout en restant légèrement translucide.
- `_sectionCard` utilise désormais cette variante : la section « Équipe de
  vente » (avatars, bouton « Ajouter », état vide) est nettement visible.
- État vide de la section : icône à 75 % d'opacité (au lieu de 50 %).
- `GLASSMORPHISM.md` documente la variante et son usage.

---

# 🧊 Passe 8 — Glassmorphism sur toute l'interface

- **Nouveau socle** `GlassContainer` (+ `GlassConfig`, `GlassHaloBackground`)
  dans `lib/core/widgets/glass/glass_container.dart` : flou `ImageFilter.blur`
  sigma 15, voile translucide de la couleur du thème (0.10–0.25), bordure 1 px à
  12 %, rayons 20 / 999, **aucune ombre portée**.
- **Palette intacte** : ajout de tokens dérivés dans `DashColors`
  (`glassTint`, `glassFill`, `glassFillSolid`, `glassBorder`, `glassField`) —
  uniquement des versions translucides des couleurs existantes.
- **Halos d'arrière-plan** branchés une fois dans `AppBackground` (violet / rose
  à 10–20 %) : sans eux, le flou serait invisible sur un fond uni.
- **Surfaces converties** : `AppCard` (rayon 20, sans ombre), barre de navigation
  flottante, barre d'onglets, en-tête de marque, dialogs et bottom sheets, cartes
  de section de la page boutique, carte boutique du tableau de bord, champs de
  saisie (`c.glassField`, rayon 20), boutons secondaires.
- **~40 écrans** : les cartes maison passent en verre statique
  (`color: c.card` → `c.glassFillSolid`) et les ombres lourdes sont supprimées.
- **Ancrages opaques conservés** : CTA primaires, bouton flottant, badges,
  icônes actives.
- **Performance** : `BackdropFilter` réservé aux parents / barres fixes /
  éléments clés ; `GlassContainer(blurred: false)` pour les listes ;
  interrupteur global `GlassConfig.blurEnabled`.
- Détail et recettes de migration : `GLASSMORPHISM.md`.

---

# 🔴 Passe 7 — Icône rouge/blanche + accueil en verre dépoli

- **Nouvelle icône 3D** : toiture **rouge vif** `#E8272C`, **murs blancs**, porte
  rouge, vitrine gris froid. Fond détouré (`floodfill` fin 1,2 % pour ne pas
  manger les murs blancs clairs), export 1 024 px (bundle) + 4 096 px.
- **Pastille de l'emblème** : `c.fill` au lieu de `c.card` — les murs blancs se
  détachent de la surface.
- **Accueil : effet de transparence** (`AuthHeroShell(frosted: true)`) — feuille
  de verre dépoli (`ClipRRect` + `BackdropFilter` flou 22 px + voile
  `Colors.white` 55 % / 6 % en sombre + liseré clair + ombre de feuille), coins
  supérieurs `AppRadius.xxl`.
- **Deux halos** violet / rose placés derrière la feuille pour rendre le flou
  lisible.
- **Pastilles d'informations en verre** : `AuthInfoBar(glass: true)`.
- **Emblème en verre** sur l'accueil : `AuthStoreEmblem(glass: true)`.
- Connexion et inscription inchangées (panneau `AppCard` opaque).
- Aperçu clair + sombre mis à jour, détail dans `AUTH_HERO_UI.md`.

---

# 🎨 Passe 6 — Écrans d'entrée réellement alignés sur la page boutique

- **Plus aucune palette parallèle** : `AuthPalette`, `authInputDecoration`,
  `AuthHeroBackdrop`, `kAuthFieldGap` et `kAuthScreenPadding` sont supprimés.
  Les trois écrans d'entrée utilisent les primitives de `store_detail_screen.dart`.
- **Fond** : `AppBackground` (dégradé lavande `#E8E4F3 → #F5F5F7 → #FAFAFA`,
  sombre `#1B1826 → #121214`) via `Scaffold` transparent.
- **Cartes** : `AppCard` (rayon 16, `c.softShadow`, bordure transparente) pour
  le panneau de connexion et le `Stepper` d'inscription.
- **CTA** : `AppButton.primary` (pilule encre `c.buttonPrimary`) et
  `AppButton.secondary` (bordure `c.border` 1.4 px) — fin des boutons bleus.
- **Champs** : `AppTextField` du socle (fond `c.fill`, rayon 16, focus violet).
- **Typographie** : `AppTextStyles.h1 / subtitle / caption / chip / brand`.
- **Couleurs** : `DashColors(context)` → **la bascule clair / sombre est de
  nouveau proposée** sur les trois écrans (`AuthHeroThemeToggle` sur
  `appDarkMode`) et fonctionne comme sur la page boutique.
- **Emblème 3D** conservé, désormais posé sur une pastille `c.card` (aucun halo).
- **Infos clés** : `SoftChip` (pastille `c.primarySoft` + bordure `c.primary`
  18 %) au lieu des chips maison.
- **Barre haute** : `AppIconButton` circulaire du design system.
- Détail : `AUTH_HERO_UI.md`.

---

# 🖤 Passe 5 — Écrans d'entrée « sombre professionnel »

- **Nouvelle palette dédiée** `AuthPalette` (hors `DashColors`) : fond graphite
  `#0F1115` → `#16181D`, surfaces `#15181E`, bordures `#262B33`, textes
  `#F4F6F9` / `#9AA1AC` / `#6B7280`, **un seul accent bleu** `#3B82F6`.
- **Fin des codes « grand public »** : plus de pilules (rayon 100), plus de
  verre dépoli (`BackdropFilter`), plus de halos ni de dégradés pastel. Rayons
  12 (boutons) / 16 (panneaux) / 10 (pastilles).
- **Emblème 3D conservé**, désormais posé à nu sur le graphite (sans halo) :
  132 px accueil, 96 connexion, 76 inscription.
- **CTA revus** : `AuthPrimaryButton` (aplat accent, texte blanc) et
  `AuthSecondaryButton` (surface + bordure 1 px) remplacent les pilules
  encre/verre.
- **Champs unifiés** : `authInputDecoration` (surface `#101317`, bordure 1 px,
  focus accent) remplace `AppTextField` et `_inputStyle` sur ces trois écrans ;
  le socle `AppTextField` n'est pas modifié.
- **Sous-arbre forcé en thème sombre** (`buildAppTheme(true)`) pour que champs,
  `Stepper` et snackbars restent lisibles sur le graphite.
- **Bascule de thème retirée** des écrans d'entrée (le graphite est
  indépendant du thème) ; elle reste disponible sur le tableau de bord (`appDarkMode`).
- Widgets ajoutés au socle : `AuthPanel`, `AuthPrimaryButton`,
  `AuthSecondaryButton`, `authInputDecoration`, `AuthProgressBar`,
  `AuthInfoBar`, `AuthPalette`. Retirés : `AuthGlassPanel`, `AuthGlassButton`,
  `AuthPillButton`, `AuthHeroThemeToggle`, `SignupProgressBar`,
  `WelcomeHighlightsBar`.
- Détail : `AUTH_HERO_UI.md`.

---

# 🖼️ Passe 4 — Écrans d'entrée « héro immersif » (palette boutique)

- **Nouveau socle** `lib/shared/widgets/layout/auth_hero_shell.dart` :
  `AuthHeroShell`, `AuthHeroBackdrop`, `AuthHeroBrandMark`,
  `AuthHeroIconButton` / `AuthHeroBackButton` / `AuthHeroThemeToggle`,
  `AuthPillButton`, `AuthGlassButton`, `AuthGlassPanel`, `AuthLegalText`.
- **Accueil, connexion et inscription** recomposés sur la maquette de référence
  (illustration plein cadre, titre centré, CTA pilule, second CTA en verre,
  mention légale) avec la **palette de la page boutique** (lavande / violet /
  encre) — le vert de la maquette est remplacé par les jetons `DashColors`.
- **Aucune image de fond** : l'illustration a été retirée. Le décor des trois
  écrans est désormais un **dégradé de marque** (lavande `#E8E4F3` → `#F5F5F7`
  en clair, `#1B1826` → `#121214` en sombre) avec deux halos radiaux diffus
  (violet en haut, rose en bas à gauche).
- **Emblème 3D « store icon »** : `AuthStoreEmblem` affiche une icône 3D de
  boutique **détourée** (`assets/images/store_icon_3d.png`, 1 024², alpha) sur un
  halo violet — 156 px accueil, 104 connexion, 84 inscription. Version **4K
  carré** fournie à part : `assets/images/store_icon_3d_4k.png` (4 096²,
  transparent), décodage à la taille affichée (`cacheWidth`).
- `assets/images/auth_hero.jpg` supprimé, retiré de `pubspec.yaml` :
  plus aucun bitmap chargé (`kAuthHeroAsset` et le `cacheWidth` disparaissent).
- **UI transparente** : panneaux, bandeaux, CTA secondaires, pastilles et
  champs passent en verre translucide (`BackdropFilter` σ = 22, blanc 42 % en
  clair / 10 % en sombre) ; seul le CTA principal reste opaque.
  `AppTextField` gagne un paramètre optionnel `fillColor` (aucun autre écran
  impacté) et le `Material` du `Stepper` d'inscription devient transparent.
- **CTA « Créer un compte »** ajouté sous le bouton de connexion (second bouton
  de la maquette) : même parcours que depuis l'accueil.
- **Suppressions** : `features/welcome/widgets/welcome_hero.dart`,
  `features/auth/widgets/login_header.dart`,
  `features/auth/widgets/signup_header.dart` (contenu repris par le socle).
- Aucun changement de logique (contrôleurs, messages, navigation identiques).
- Détail : `AUTH_HERO_UI.md`.

---

# 🎨 Passe 3 — Palette « Calm Premium » + correctifs pixel overflow

## 🏗️ Migration d'architecture (novembre 2026) — `core / shared / features`

- **14 modules** dans `lib/features/` (auth, welcome, stores, store_detail,
  dashboard, categories, products, stock, history, order_story, spending,
  withdrawals, reports, subscription), chacun découpé en
  `controllers/`, `widgets/` et écran.
- **Routeur SaaS** : `lib/core/router/app_router.dart` + `route_arguments.dart`
  remplacent la table de routes de `main.dart` ; garde `SaaSModuleManager`.
- **Modèles et services partagés** : `lib/shared/models/`, `lib/shared/services/`.
- **Shims purgés** : `lib/screens/`, `lib/widgets/`, `lib/utils/app_colors.dart`.
- Aucun changement de texte, de couleur, de géométrie ni de logique métier.

---

Objectif : **arrêter de fatiguer l'œil**. La couleur ne porte plus de grandes
surfaces ; elle devient une trace, comme dans les apps haut de gamme.

### Palette ré-agencée (`app_colors.dart`)
- Base **neutre chaude** : fond `#F7F6F3`, cartes blanc pur, remplissages
  `#F1F0EC`, hairlines `#F2F0EC`.
- **Encre** `#17171B` : tous les boutons sont des pilules noires douces
  (remplace les aplats navy/teal).
- **Corail** `#E0653F` : accent réservé aux pastilles, points et chiffres clés.
- **Teal profond désaturé** `#0F766E` : marque + états interactifs (focus).
- Sémantiques désaturées : succès `#33946A`, note `#E0A04A`, erreur `#CF5A55`.
- **Pastels d'icônes adoucis** (peach/bleu/violet/menthe/sable/ciel/rose/gris).
- Mode sombre entièrement re-décliné (neutres profonds, encre inversée).

### Dégradés → « washes »
- `accentGradient` = dégradé de **marque** (teal profond), réservé au logo/héro.
- Nouveau `c.wash(tint:)` : teinte pâle (~5 %) → blanc, **texte encre**.
- `c.inkWash` : surface encre, pour **un seul** élément fort par écran.

### Typographie
- Hiérarchie « petit label gris → grande valeur encre » ;
  nouveaux styles `eyebrow`, `metric`, `sectionTitle`, `brand`.
- Graisses bornées à **w700** (fin des w800/w900).
- `greeting` = alias de `eyebrow` (13/w500).

### Composants retravaillés
`AppGreetingHeader` (cloche cercle gris + point corail, avatar carré arrondi),
`FloatingBottomNavBar` + `AppBottomNav` (barre **claire**, icône active encre),
`GradientInfoCard` (wash pastel), `CategoryCard` (adaptatif), `ChatFab` (encre),
`FloatingPriceTag`, `FloatingRatingCard`, `ProfileHeaderCard`,
`CustomTabBar` (onglet actif encre), `AppointmentCard`, `ServiceListTile`,
`AppTextField` / `AppSearchField` / `FilterDateChip` (fond gris, sans bordure).

### Écrans
Hub boutique (header allégé, KPI en wash, tuiles équipe en pastel,
onglet « Plus » : bascule de thème + `ServiceListTile`), pré-login (héro pastel
au lieu du dégradé saturé), connexion, sélection de boutique, `StoreItem`.

### 🐞 Correctifs pixel overflow
- `CategoryCard` : hauteur fixe supprimée → `LayoutBuilder` adaptatif
  (icône 32→48 px, lignes de texte ajustées) : plus de débordement en grille.
- `FloatingRatingCard`, `FloatingPriceTag`, `ChatFab.labeled` : largeur bornée
  + textes `Flexible` + ellipsis (usage en `Stack`/`Align`).
- `AppointmentCard` : blocs Date/Heure `Flexible` dans une `Row` bornée.
- Pré-login : `SingleChildScrollView` + `minHeight` (débordement vertical).
- KPI : `IntrinsicHeight` + `stretch` (hauteurs alignées).
- 4 écrans : Rows « texte dynamique + pastille » passées en `Flexible` + ellipsis.
- 7 `withOpacity` dépréciés migrés en `withValues(alpha:)`.

---

# 🎨 Passe 2 — Design system « Teal / Navy » (13 composants + écrans cœur)

Refonte visuelle selon le design system fourni (style santé type « DocSpot »)
appliqué au métier de BouTiKa. **Aucune logique métier modifiée.**

### Tokens ré-écrits
- `lib/core/theme/app_colors.dart` — palette teal `#0D9488` / émeraude
  `#10B981`, navy `#0F172A` (bouton primaire), fond `#FAFAFA`, pastels
  d'icônes, note `#FBBF24`, + variantes sombres complètes.
- `lib/core/theme/app_text_styles.dart` — **Poppins** (`google_fonts`) +
  styles `greeting`, `name`, `subtitle`, `label`, `cardTitle`, `rating`,
  `statValue` et helper `AppTextTheme(context)`.
- `lib/core/theme/app_shadows.dart` — ombre « soft elevation »
  (noir 5 %, blur 20, y 8) + `floating` / `floatNav` / `glow`.
- `lib/core/theme/app_decorations.dart` — `softCard`, `floatingCard`,
  `softIconCircle`, `pastelTile`, `floatingNav`, `AppGradients.teal`.
- `lib/core/theme/app_theme.dart` — boutons navy en pilule (rayon 28),
  champs remplis gris clair sans bordure (rayon 16), FAB circulaire,
  chip/snackbar navy, `tertiary` = note.
- `lib/core/constants/app_spacing.dart` — `AppRadius.card/button/navPill/search`,
  `AppSizes.primaryButtonHeight(56)`, `searchBarHeight(52)`,
  `categoryIcon(48)`, `profileAvatar(100)`, `floatingNav*`.

### 13 composants créés (`lib/widgets/`, export `design_system.dart`)
`AppGreetingHeader`, `SearchBarWidget`, `CategoryCard`/`CategoryGrid`,
`GradientInfoCard`/`GradientCardChip`, `FloatingRatingCard`,
`AppointmentCard`, `FloatingBottomNavBar`/`FloatingNavItem`,
`ProfileHeaderCard`/`ProfileStat`, `FloatingPriceTag`,
`CustomTabBar`/`CustomTabItem`, `ServiceListTile`,
`PrimaryButton`/`RoundActionButton`, `ChatFab`.

### Écrans refondus
- `store_page.dart` (hub) : header → `AppGreetingHeader`, nav → barre navy
  flottante, FAB → `ChatFab.labeled` + `RoundActionButton`, KPI →
  `GradientInfoCard`, inventaire → `CustomTabBar` (grille `CategoryCard` /
  gestion), catégories et équipe en pastels, onglet « Plus » →
  `ServiceListTile`.
- `welcome_screen_before_login.dart`, `login_screen.dart`,
  `welcome_screen.dart` + `widgets/store_item.dart` : dégradés teal, cartes
  sans bordure, `PrimaryButton` navy, typographie Poppins.
- Composants core alignés : `AppButton.primary` (navy), `AppIconButton` et
  `AppBackButton` (cercles blancs + ombre), `AppBottomNav` (barre navy
  flottante).

### Corrections de compilation
Imports manquants ajoutés (pré-existants) : `app_button`, `app_card`,
`app_dialog`, `app_bottom_nav`, `store_page`, `category_detail_screen`,
`order_story_screen`, `store_item`.

---

# 📋 CHANGELOG — Refonte UI/UX Premium

Historique complet de la refonte, écran par écran, commit par commit.
**Périmètre : UI uniquement** — logique métier, appels API, modèles,
navigation (destinations), validation de formulaires et gestion d'erreurs
**strictement inchangés**.

Branche : `feature/ui-refonte-complete-premium`

---

## Phase 1 — Design system

### `39a6096` feat(ui): create complete premium design system
- `lib/core/constants/` : `Spacing` (base 4 px), `AppRadius` (8→pill), `AppSizes` (cibles tactiles 48 px, bouton 52, input 56, AppBar 64, bottom nav 68), `AppDurations` (100/150/200/300/400/350 ms) + `AppCurves`.
- `lib/core/theme/` : palette light/dark complète (aucun blanc/noir pur en surface/texte), `DashColors` (résolveur contextuel, garde tous les getters legacy), `AppTextStyles` (échelle Inter : Display 40/Bold → Caption 11/Medium, Button 15/SemiBold uppercase), `AppShadows`, `AppDecorations`, `buildAppTheme(dark)` (Material 3, transitions de page slide+fade `PremiumPageTransitionsBuilder`).
- `lib/core/widgets/` : AppButton (5 variantes, scale 0.98 + haptique, loading), AppIconButton/AppBackButton, AppTextField/AppSearchField/FilterDateChip (focus glow + états d'erreur), AppCard/StatCard/ActionTile/InfoTile, EmptyState/ErrorState/InfoCallout, ShimmerBox + skeletons, AppDialog.show (blur + scale) / AppSheet.show, AppScreenHeader/AppBrandMark, AppBottomNav (indicateur pilule + badges), primitives (PressableScale, SoftChip, StatusPill, AppBadge, SectionHeader, OverlineLabel).
- `lib/main.dart` : MaterialApp thématé (light + dark + `themeMode` piloté par `appDarkMode`), key `rootScaffoldMessengerKey`.
- `lib/utils/app_colors.dart` : shim de ré-export vers `core/theme/` (zéro import cassé).
- `lib/utils/message.dart` : snackbars premium (succès / erreur / exception / abonnement expiré).

## Phase 2 — Authentification & sélection de boutique

### `0d2c947` feat(ui): redesign auth flow and store list
- **welcome_screen_before_login** : hero premium, boutons pilule, entrées animées.
- **login_screen** : carte de formulaire centrée, champs premium avec icônes, œil mot de passe, bouton de chargement intégré (flux `LoginService` inchangé, redirection `WelcomeScreen(stores, userType: UserService.userType ?? '')` conservée).
- **welcome_screen** : en-tête avec avatar utilisateur, liste de boutiques en cartes (`store_item.dart` : icône.camel, badges localisation/employés, chevron animé).
- **store_item** : carte premium + bouton « Gérer ».

## Phase 3 — Cœur métier

### `34cf696` feat(ui): complete premium redesign of the main store screen
- Hub boutique entièrement refondu : `IndexedStack` Accueil / Ventes / Stock / Plus, gate `BouTikaLoader` pendant le chargement.
- `AppBottomNav` avec badge de stock bas, header boutique avec avatar cliquable.
- Dialogs vente/employé/catégorie/dépense/déconnexion redessinés (AppDialog/AppSheet), flux `createOrder → formulaire → confirmation → makeOrder` et annulation-de-suppression **inchangés**.

### `29130c3` feat(ui): premium redesign of category product management screen
- Header standardisé + badges d'alerte, 3 StatCards KPI, recherche avec effacement.
- Cartes produits extensibles : barre de stock animée, chips de détail, actions Restocker/Modifier/Supprimer/Infos douces.
- Tous les dialogs (ajout, édition, restock, suppression, infos) redessinés ; validators identiques.

### `639ec08` feat(ui): premium redesign of product statistics screen
- Hero card (nom, prix, pilule de statut, barre de progression, chips achat/vente — achat masqué aux `employee`).
- Grille de KPI (Vendus / Entrés / CA / Marge / Taux de vente), skeleton shimmer au chargement, historique de restockage en cartes avec badges ±.
- Calculs `_fetchProductStats` et formatage monétaire conservés à l'identique.

### `4da4abe` feat(ui): premium redesign of low stock alerts screen
- Stats KPI (total / critique / bas), cartes extensibles avec barre de progression.
- Dialog restock avec encart d'alerte ; validation, `updateStock` et retrait automatique si stock > 10 conservés.

### `93ee9aa` feat(ui): premium redesign of sales history screen
- Barre de filtres premium (chips de dates, dropdown de statut), raccourcis rapports général/par catégorie.
- Cartes commandes extensibles : statut coloré par état, lignes produits, vendeur, total encadré.
- Suppression employer (`deleteOrder`) vs demande d'annulation employee (`changeOrderStatus("DELETION_PENDING")`) inchangées ; bouton « Modifier » conservé (NO-OP d'origine).

## Phase 4 — Analyses & rapports

### `c9a97fc` feat(ui): premium redesign of expenses screen
- Résumé (total / nombre) + filtres de période en cartes premium, chips de dates standardisées.
- Liste des dépenses avec icônes camel et montants en badge rouge doux.
- Tri descendant, filtres par dates et appels `SpendingServcie` inchangés.

### `5ca5fe6` feat(ui): redesign stock movements screen + fix pre-existing syntax error
- ⚠️ **Correctif inclus** : l'ancien fichier contenait une expression invalide `?(…)` qui empêchait toute compilation — remplacée par une condition correcte (prix d'achat masqué aux employés).
- Filtre de période premium, cartes de mouvement extensibles avec badge de quantité.
- `initState` complété avec `super.initState()` (absent d'origine) ; FAB « Nouvel Arrivage » conservé (NO-OP d'origine).

### `d582486` feat(ui): redesign category and general report screens
- Rapport par catégorie : cartes colorées par catégorie (cycle conservé), CA/bénéfice, barre de rentabilité bénéfice/vente (employer uniquement).
- Rapport général : grille de KPI premium (ventes, commandes, panier moyen, bénéfice), placeholder graphique premium.
- Calculs `_getSalesInformationByCategory` / `_computeResult` inchangés.

## Phase 5 — Comptes, abonnement, dashboard

### `d0fb733` feat(ui): premium redesign of subscription screen (screen + 4 widgets)
- Carte plan avec bandeau dégradé, statut Actif/Expiré calculé, jours restants.
- Liste des fonctionnalités, dialog de contact (numéro `+228 99691176` conservé).
- Écran désormais 100 % theme-aware (l'original était codé en clair).

### `5d85ead` feat(ui): polish employer signup stepper with premium buttons
- Boutons du stepper remplacés par AppButton ; garde `mounted` sur le timer 7 s.
- Validators, séquence de création et message d'origine (« Compte creer avec success », typo conservée) inchangés ; redirection `pushNamed("/login")` conservée.

### `4562c70` feat(ui): align dashboard on global theme system
- Suppression du `Theme` local redondant : le dashboard multi-boutiques hérite du thème global.
- Ombre de carte dark-compatible, snackbar premium ; données fictives (mock) inchangées.

### `ec0561e` fix(ui): replace legacy AppColors refs in dashboard header with DashColors

## Phase 6 — Nettoyage

### `b361d79` + `73a3f35` chore(ui): clean unused imports + replace stale widget test
- Imports inutilisés supprimés (cupertino, low_stock_product dans main, etc.).
- `test/widget_test.dart` : le boilerplate Counter de `flutter create` (cassé) est remplacé par un smoke test aligné sur l'app réelle.

### `debf67b` chore(ui): remove dead legacy UI widgets
- Suppression de 13 fichiers orphelins de l'ancien design (dialogs helpers de store_page, anciens widgets subscription, `build_empty_state.dart`).
- Conservés : `get_low_stock_product.dart` (utilisé par le hub), les 4 nouveaux widgets subscription, `boutika_loader.dart`, `store_item.dart`.

---

## Invariants respectés (audit)

| Invariant | Statut |
|---|---|
| Modèles (`lib/models/`) | ✅ 0 modification (`order_content.dart` non modifié) |
| Services (`lib/service/`) | ✅ 0 modification (typo `SpendingServcie` conservée) |
| Destinations de navigation | ✅ identiques (routes `/`, `/login`, push existants) |
| Noms de variables/fonctions/classes | ✅ identiques |
| Validation de formulaires | ✅ mêmes règles et messages |
| Gestion d'erreurs | ✅ mêmes messages et flux |

## Limitations connues

1. **Captures before/after** : pas de SDK Flutter dans l'environnement (ni
   compilation, ni `flutter test`, ni émulateur). Les captures n'ont pas pu
   être produites ; validation par revue statique + `tools/dart_check.py`.
2. **Police Inter** : déclarée dans `AppTextStyles.fontFamily` mais les TTF ne
   sont pas embarqués (pas d'accès réseau pour les télécharger). Fallback
   automatique sur la police système. Voir README_DESIGN.md §5.
3. **Dashboard** : données 100 % fictives (mock) — était déjà le cas avant la
   refonte ; aucune donnée réelle n'a été branchée (hors périmètre UI).
