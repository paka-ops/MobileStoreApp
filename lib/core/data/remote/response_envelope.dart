/// ============================================================================
/// RESPONSE ENVELOPE — normalisation des enveloppes de réponse de l'API.
///
/// L'audit a relevé que l'API courante utilise **cinq formes différentes** pour
/// la même information, et que les services historiques les dépiègent au cas
/// par cas via `map.values.first` — ce qui fonctionne tant que la map ne
/// contient qu'une seule clé, et casse silencieusement le jour où le backend
/// ajoute un champ de métadonnée.
///
/// Formes observées dans le dépôt :
///   • `{ "Stores":  [ … ] }`                      → `values.first`
///   • `{ "ArrayList": [ … ] }`                    → `['ArrayList']`
///   • `{ "withdrawals": [ … ] }`                  → `['withdrawals']`
///   • `{ "Order": { … } }` / `{ "Product": { … } }` → `['Order']`
///   • `[ { … }, { … } ]`                          → brute
///
/// Ce normalisateur est **pur** (aucune I/O, aucun état) : il est couvert par
/// des tests unitaires exhaustifs, ce qui permet de migrer les services sur
/// l'`ApiClient` sans changer un octet du contrat serveur.
///
/// Convention retenue pour la suite : si le backend expose un jour
/// `{ "data": … }` (évolution B7 du blueprint), il sera prioritaire
/// automatiquement, sans retoucher les appelants.
/// ============================================================================
class ResponseEnvelope {
  ResponseEnvelope._();

  /// Clés d'objet reconnues, dans l'ordre de priorité.
  static const List<String> objectKeys = <String>[
    'data',
    'Order',
    'order',
    'Product',
    'product',
    'Store',
    'store',
    'Category',
    'category',
    'Employee',
    'employee',
    'Employer',
    'Spending',
    'spending',
    'Withdrawal',
    'withdrawal',
    'user',
  ];

  /// Clés de liste reconnues, dans l'ordre de priorité.
  static const List<String> listKeys = <String>[
    'data',
    'ArrayList',
    'withdrawals',
    'Withdrawals',
    'Stores',
    'stores',
    'Products',
    'products',
    'Categories',
    'categories',
    'Employees',
    'employees',
    'Orders',
    'orders',
    'Spendings',
    'spendings',
    'content',
    'items',
  ];

  /// Extrait un objet JSON de [decoded], quelle que soit l'enveloppe.
  ///
  /// Ordre de résolution :
  ///   1. les clés de [preferredKeys] (spécifiques à l'appelant) ;
  ///   2. les clés connues de [objectKeys] ;
  ///   3. l'unique valeur d'une map à une seule entrée (forme historique) ;
  ///   4. [decoded] lui-même s'il ressemble à une entité (`id` présent).
  ///
  /// Retourne `null` si aucune forme exploitable n'est trouvée ; l'appelant
  /// décide alors s'il s'agit d'une erreur de contrat.
  static Map<String, dynamic>? object(
    dynamic decoded, {
    List<String> preferredKeys = const <String>[],
  }) {
    if (decoded is Map<String, dynamic>) {
      final Map<String, dynamic>? preferred =
          _firstMap(decoded, preferredKeys);
      if (preferred != null) return preferred;

      final Map<String, dynamic>? known = _firstMap(decoded, objectKeys);
      if (known != null) return known;

      // Forme historique : `{ "NimporteQuoi": { … } }`.
      if (decoded.length == 1) {
        final dynamic only = decoded.values.first;
        if (only is Map<String, dynamic>) return only;
      }

      // La map est elle-même l'entité.
      if (decoded.containsKey('id') || decoded.containsKey('orderId')) {
        return decoded;
      }
      return null;
    }

    if (decoded is List<dynamic> && decoded.isNotEmpty) {
      final dynamic first = decoded.first;
      if (first is Map<String, dynamic>) return first;
    }
    return null;
  }

  /// Extrait une liste JSON de [decoded], quelle que soit l'enveloppe.
  ///
  /// Retourne toujours une liste (éventuellement vide) : un appelant qui attend
  /// une collection n'a jamais à traiter un `null`, ce qui simplifie les
  /// contrôleurs existants.
  static List<dynamic> list(
    dynamic decoded, {
    List<String> preferredKeys = const <String>[],
  }) {
    if (decoded == null) return const <dynamic>[];

    if (decoded is List<dynamic>) return decoded;

    if (decoded is Map<String, dynamic>) {
      final List<dynamic>? preferred = _firstList(decoded, preferredKeys);
      if (preferred != null) return preferred;

      final List<dynamic>? known = _firstList(decoded, listKeys);
      if (known != null) return known;

      // Forme historique à clé unique : `{ "Xxx": [ … ] }`.
      if (decoded.length == 1) {
        final dynamic only = decoded.values.first;
        if (only is List<dynamic>) return only;
      }
    }

    return const <dynamic>[];
  }

  /// Variante typée : ne conserve que les éléments qui sont des maps JSON.
  ///
  /// Utile pour les endpoints qui renvoient des listes hétérogènes (l'ancien
  /// code appelait `fromJson(e)` sans vérification et levait un
  /// `TypeError` obscur en cas d'élément inattendu).
  static List<Map<String, dynamic>> listOfObjects(
    dynamic decoded, {
    List<String> preferredKeys = const <String>[],
  }) {
    return list(decoded, preferredKeys: preferredKeys)
        .whereType<Map<String, dynamic>>()
        .toList(growable: false);
  }

  // ---------------------------------------------------------------------------
  // Helpers privés
  // ---------------------------------------------------------------------------

  static Map<String, dynamic>? _firstMap(
    Map<String, dynamic> source,
    List<String> keys,
  ) {
    for (final String key in keys) {
      final dynamic value = source[key];
      if (value is Map<String, dynamic>) return value;
    }
    return null;
  }

  static List<dynamic>? _firstList(
    Map<String, dynamic> source,
    List<String> keys,
  ) {
    for (final String key in keys) {
      final dynamic value = source[key];
      if (value is List<dynamic>) return value;
    }
    return null;
  }
}
