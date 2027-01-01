/// ============================================================================
/// EPOCH TIME — horodatage canonique de la couche de persistance.
///
/// Décision de conception (correctif du risque « timezone » de l'audit) :
/// **toute date stockée en base est un entier UTC en millisecondes**. Aucune
/// colonne `DateTime` n'existe dans le schéma local, ce qui élimine d'un coup :
///   • l'ambiguïté de la représentation choisie par l'ORM (texte ISO vs epoch) ;
///   • les comparaisons faussées entre dates locales et dates serveur ;
///   • les rapports par période qui glissent d'un jour au changement de fuseau.
///
/// La conversion vers l'heure locale est réservée à l'affichage
/// ([EpochTime.toLocalDateTime]) et n'a jamais lieu au stockage ni au filtrage.
/// ============================================================================
class EpochTime {
  EpochTime._();

  /// Instant courant, en millisecondes UTC depuis l'époque Unix.
  static int nowMs() => DateTime.now().toUtc().millisecondsSinceEpoch;

  /// Convertit [dateTime] en millisecondes UTC (l'heure locale est convertie).
  static int toMs(DateTime dateTime) =>
      dateTime.toUtc().millisecondsSinceEpoch;

  /// Reconstruit un [DateTime] **UTC** depuis [ms].
  static DateTime fromMs(int ms) =>
      DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true);

  /// Reconstruit un [DateTime] **local** depuis [ms], pour l'affichage.
  static DateTime toLocalDateTime(int ms) => fromMs(ms).toLocal();

  /// Représentation ISO-8601 UTC (`2027-01-01T09:30:00.000Z`) : sert aux
  /// paramètres d'URL (`startDate`, `endDate`, `since`) et aux logs de synchro.
  static String toIsoUtc(int ms) => fromMs(ms).toIso8601String();

  /// Premier instant (inclus) du jour civil **local** de [localDate], en ms UTC.
  ///
  /// C'est la borne correcte pour une requête « dépenses du 3 janvier » : le
  /// jour civil est celui de l'utilisateur, l'instant stocké reste universel.
  static int startOfLocalDayMs(DateTime localDate) => toMs(
        DateTime(localDate.year, localDate.month, localDate.day),
      );

  /// Dernier instant (inclus) du jour civil local de [localDate], en ms UTC.
  ///
  /// Calculé comme « une milliseconde avant le lendemain » : l'intervalle
  /// `[startOfLocalDayMs, endOfLocalDayMs]` est fermé des deux côtés, ce qui
  /// évite les fameux « éléments manquants à 23:59:59 ».
  static int endOfLocalDayMs(DateTime localDate) =>
      toMs(DateTime(localDate.year, localDate.month, localDate.day + 1)) - 1;

  /// `true` si [ms] tombe dans le jour civil local de [localDate].
  static bool isInLocalDay(int ms, DateTime localDate) {
    final int start = startOfLocalDayMs(localDate);
    final int end = endOfLocalDayMs(localDate);
    return ms >= start && ms <= end;
  }
}
