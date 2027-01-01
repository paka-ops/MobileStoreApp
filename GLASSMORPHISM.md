# 🧊 Glassmorphism — verre dépoli sur toute l'interface

Le verre n'ajoute **aucune couleur** : chaque surface est une version translucide
d'une couleur déjà présente dans le thème. `AppColors`, `ThemeData` et
`ColorScheme` gardent exactement les mêmes teintes.

## 1. Le widget unique — `GlassContainer`

`lib/core/widgets/glass/glass_container.dart`

```dart
GlassContainer(
  child: Text('Bonjour'),
  radius: AppRadius.xl,        // 20 (cartes) — GlassContainer.pill → 999
  sigma: 15,                   // flou (px) — GlassConfig.sigma
  tint: c.card,                // couleur d'origine (jamais inventée)
  tintOpacity: 0.18,           // 0.10 → 0.25 pour le verre flouté
  blurred: true,               // false → verre statique (aucun BackdropFilter)
  highlight: true,             // liseré lumineux en haut
)
```

| Paramètre | Rôle |
|---|---|
| `sigma` | rayon du `ImageFilter.blur` (15 par défaut) |
| `radius` / `borderRadius` | 20 cartes, 999 pilules, coins mixtes via `BorderRadius` |
| `tint` / `tintOpacity` | teinte du thème + opacité (défaut **0.94**) |
| `borderColor` / `borderOpacity` | bordure 1 px, 12 % par défaut |
| `blurred` | `false` = verre statique (0.55 d'opacité, **zéro** coût GPU) |
| `shadow` | aucune par défaut (ombres lourdes supprimées) |

### Variante `GlassContainer.strong`

Sur le dégradé + les halos, un verre flouté à 0.18 peut devenir **quasi
invisible** (constaté sur la section « Équipe de vente » de la page boutique).
`GlassContainer.strong` fournit une surface **nettement lisible** tout en restant
translucide :

| Paramètre | Valeur |
|---|---|
| opacité du voile | `GlassConfig.strongOpacity` = **0.96** |
| flou | aucun (`sigma: 0`, pas de `BackdropFilter` → gratuit) |
| teinte | `c.cardElevated` — blanc en clair, `#2C2C2E` en sombre |
| bordure | `borderColor: c.border`, 1 px (contraste net) |
| ombre | `c.softShadow` quand une séparation supplémentaire est utile |

> Historique : 0.18 (invisible sur le dégradé) → 0.68 (encore trop discret,
> surtout en mode sombre où `#1C1C1E` sur `#121214` se confond) → **0.94 +
> `cardElevated`**, la carte se lit immédiatement dans les deux thèmes.

Usage : blocs denses qui doivent rester clairement identifiables (sections de la
page boutique, cartes empilées, listes de cartes).

`GlassConfig` (même fichier) centralise les réglages : `sigma`, bornes d'opacité,
et `GlassConfig.blurEnabled` qui **coupe le flou partout** (batterie faible,
appareil lent, tests widget).

## 2. Tokens de verre (`DashColors`)

| Token | Valeur | Usage |
|---|---|---|
| `c.glassTint` | `card` du thème | couleur d'origine du verre |
| `c.glassFill` | `cardElevated` à **94 %** | verre flouté |
| `c.glassFillSolid` | `cardElevated` à **94 %** | verre statique, listes longues |
| `c.glassBorder` | bordure du thème / blanc à **85 %** | liseré 1 px, net |
| `c.glassField` | `fill` à 90 % (sombre 85 %) | champs de saisie |

> ⚠️ **Réglage corrigé (passe 11)** : les opacités d'origine (0.18 / 0.62 / 12 %)
> rendaient les surfaces **transparentes au point d'être invisibles** sur le
> dégradé — surtout en mode sombre. Tout le verre de l'application travaille
> maintenant à **0.94** avec la teinte `cardElevated` (blanc / `#2C2C2E`) et une
> bordure visible. La transparence reste perceptible (6 %), la lisibilité passe
> d'abord.

## 3. Halos d'arrière-plan

`GlassHaloBackground` (dans `glass_container.dart`) est branché **une seule fois**
dans `AppBackground` : trois halos radiaux (violet, rose, violet) construits avec
`c.primary` / `c.accent` à 10–20 %. Un `BackdropFilter` sur un fond uni ne se
voit pas : ces halos sont ce que le flou « travaille ».

## 4. Surfaces converties

| Surface | Fichier | Traitement |
|---|---|---|
| Toutes les cartes `AppCard` | `core/widgets/cards/app_card.dart` | verre flouté, rayon 20, sans ombre (`glass: false` pour revenir au verre statique) |
| Panneau des écrans d'entrée | `shared/widgets/layout/auth_hero_shell.dart` | verre flouté |
| Feuille de l'accueil pré-login | `auth_hero_shell.dart` | `BackdropFilter` 22 px + voile 55 % |
| Barre de navigation flottante | `shared/widgets/navigation/floating_bottom_nav_bar.dart` | `GlassContainer.pill` |
| Barre d'onglets | `shared/widgets/navigation/custom_tab_bar.dart` | piste en verre pilule |
| Barre de marque (en-tête) | `shared/widgets/layout/app_brand_header.dart` | verre pilule |
| Dialog | `core/widgets/dialogs/app_dialog.dart` | `GlassContainer` (rayon 20) |
| Bottom sheet (`AppSheet`) | `app_dialog.dart` | `GlassContainer` coins haut 26 |
| Cartes de section boutique | `features/store_detail/store_detail_screen.dart` | **verre renforcé** (`GlassContainer.strong`, 0.94 + `cardElevated` + bordure `c.border` + ombre douce) — sections franchement visibles, clair et sombre |
| Carte boutique du tableau de bord | `features/dashboard/widgets/store_card.dart` | verre + en-tête `primarySoft` translucide |
| Champs de saisie | `core/widgets/inputs/app_text_field.dart` | fond `c.glassField`, rayon 20 (pas de flou par champ) |
| Boutons secondaires | `core/widgets/buttons/app_button.dart` | voile `c.glassFill` + bordure 1 px |
| ~40 écrans (cartes maison) | sweep `color: c.card` → `c.glassFillSolid` | verre **statique** + suppression des ombres |

## 5. Ce qui reste 100 % opaque (points d'ancrage)

- `AppButton.primary`, `ElevatedButton`, `ChatFab` (dégradé de marque),
  boutons `danger` / `soft`.
- Icônes actives de la navigation (`c.navActive` sur pastille `c.navPill`).
- Badges (`c.badgeRed`) et compteurs.
- Textes : toujours sur `c.textPrimary` / `c.textSecondary`, jamais sur une
  teinte translucide seule.

## 6. Performance — règles appliquées

1. `BackdropFilter` **jamais** sur des dizaines de cellules : les listes longues
   utilisent `GlassContainer(blurred: false)` ou les tokens `glassFillSolid`.
2. Le flou est posé sur les **parents** (carte entière, barres fixes, dialogs),
   pas sur chaque champ ni chaque badge.
3. `sigma ≤ 20` et surfaces de taille raisonnable.
4. Interrupteur global : `GlassConfig.blurEnabled = false` → verre statique
   partout, coût GPU nul, si un appareil rame.

## 7. Migrer une carte maison

```dart
// avant
Container(
  decoration: BoxDecoration(
    color: c.card,
    borderRadius: BorderRadius.circular(16),
    boxShadow: c.cardShadow,
  ),
  child: child,
)

// après (verre flouté)
GlassContainer(radius: AppRadius.xl, child: child)

// après (dans une longue liste — verre statique, gratuit)
GlassContainer(radius: AppRadius.xl, blurred: false, child: child)
```
