/// ============================================================================
/// API RESULT — issue typée d'un appel réseau.
///
/// Remplace le contrat implicite historique (« inspecte statusCode et
/// débrouille-toi », avec des `catch` qui tantôt avalent l'erreur, tantôt la
/// relancent). Le moteur de synchronisation a besoin de la seule information
/// qui compte : **cette erreur est-elle rejouable ?**
///
///   • [ApiErrorKind.transient]        → timeout, socket, 5xx, 408, 429 → backoff
///   • [ApiErrorKind.definitive]       → 4xx métier → opération `dead`
///   • [ApiErrorKind.unauthorized]     → 401 → rafraîchir le jeton puis rejouer **une** fois
///   • [ApiErrorKind.subscriptionExpired] → 402 → file en pause, données conservées
///   • [ApiErrorKind.conflict]         → 409 → le serveur arbitre
///
/// Ce typage est ce qui permet d'appliquer la règle de conflits validée :
/// « le serveur arbitre et tranche lors de la remontée selon la nature de
/// l'échec ».
/// ============================================================================
library;

/// Nature d'un échec réseau, du point de vue de la reprise automatique.
enum ApiErrorKind {
  /// Échec temporaire : rejouable tel quel après un délai.
  transient,

  /// Échec définitif : rejouer à l'identique ne peut pas réussir.
  definitive,

  /// Authentification invalide ou expirée (401).
  unauthorized,

  /// Abonnement expiré (402) : l'écriture est interdite tant que l'abonnement
  /// n'est pas renouvelé, mais la file doit être **conservée**.
  subscriptionExpired,

  /// Conflit métier (409) : le serveur a tranché, la version locale est rejetée.
  conflict,
}

/// Résultat d'un appel : succès porteur de données, ou échec catégorisé.
sealed class ApiResult<T> {
  const ApiResult();

  /// `true` si l'appel a abouti.
  bool get isSuccess => this is ApiSuccess<T>;

  /// Données en cas de succès, `null` sinon.
  T? get dataOrNull => switch (this) {
        ApiSuccess<T>(data: final T data) => data,
        ApiFailure<T>() => null,
      };

  /// Échec en cas d'erreur, `null` en cas de succès.
  ApiFailure<T>? get failureOrNull => switch (this) {
        ApiSuccess<T>() => null,
        ApiFailure<T> failure => failure,
      };
}

/// Appel réussi.
final class ApiSuccess<T> extends ApiResult<T> {
  const ApiSuccess({required this.data, required this.statusCode});

  /// Charge utile décodée.
  final T data;

  /// Code HTTP observé (200, 201, 204…).
  final int statusCode;

  @override
  String toString() => 'ApiSuccess<$T>(status: $statusCode)';
}

/// Appel échoué, catégorisé.
final class ApiFailure<T> extends ApiResult<T> {
  const ApiFailure({
    required this.kind,
    required this.message,
    this.statusCode,
    this.cause,
    this.retryAfter,
  });

  /// Catégorie de reprise (cf. [ApiErrorKind]).
  final ApiErrorKind kind;

  /// Message lisible, destiné aux logs / au diagnostic.
  ///
  /// ⚠️ Ne contient **jamais** le jeton d'authentification ni un en-tête
  /// sensible : les erreurs remontent jusqu'à l'UI.
  final String message;

  /// Code HTTP, `null` si l'échec est survenu avant la réponse (timeout, DNS).
  final int? statusCode;

  /// Exception d'origine, conservée pour le diagnostic.
  final Object? cause;

  /// Délai minimal imposé par le serveur (`Retry-After`, en secondes).
  ///
  /// Renseigné sur les échecs transitoires 429/503. Le backoff du moteur
  /// (lot L1) prend `max(backoffCalculé, retryAfter)` : ignorer cet en-tête
  /// ferait insister un client déjà explicitement throttlé.
  final Duration? retryAfter;

  /// `true` si le moteur de synchronisation doit réessayer (avec backoff).
  bool get isRetryable => kind == ApiErrorKind.transient;

  @override
  String toString() =>
      'ApiFailure<$T>(kind: ${kind.name}, status: $statusCode, message: $message)';
}
