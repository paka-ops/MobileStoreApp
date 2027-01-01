import 'dart:convert';

/// ============================================================================
/// SESSION — identité authentifiée persistée sur l'appareil.
///
/// Correctif du blocage n°1 de l'audit : le jeton vivait dans un
/// `static String?` en mémoire (`UserService.token`), donc un redémarrage
/// déconnectait l'utilisateur — y compris hors-ligne, avec un cache valide.
///
/// La session est délibérément **minimale** et sérialisée en un seul bloc JSON
/// (une seule écriture atomique dans le stockage sécurisé) :
///   • `token`          : JWT d'accès ;
///   • `refreshToken`   : jeton de rafraîchissement (si le backend l'expose — B5) ;
///   • `username`, `userType`, `userRemoteId` : profil minimal pour afficher
///     l'application et router (`employer` / `employee`) sans réseau.
///
/// ⚠️ Aucun mot de passe n'est jamais persisté : la reprise hors-ligne se fait
/// **avec une session déjà ouverte**, jamais par une re-authentification
/// hors-ligne (qui serait une faute de sécurité).
/// ============================================================================
class Session {
  const Session({
    required this.token,
    required this.username,
    required this.userType,
    required this.savedAtMs,
    this.refreshToken,
    this.userRemoteId,
  });

  /// JWT d'accès.
  final String token;

  /// Jeton de rafraîchissement, si le backend en fournit un.
  final String? refreshToken;

  /// Identifiant de connexion.
  final String username;

  /// Type d'utilisateur (`employer`, `employee`, `admin`).
  final String userType;

  /// Identifiant serveur de l'utilisateur, si connu.
  final String? userRemoteId;

  /// Instant d'enregistrement (ms UTC) : sert au diagnostic et à une éventuelle
  /// politique d'expiration locale.
  final int savedAtMs;

  /// `true` si la session porte un jeton exploitable.
  bool get isValid => token.isNotEmpty;

  /// `true` si le backend a fourni un moyen de rafraîchir le jeton.
  bool get canRefresh => refreshToken != null && refreshToken!.isNotEmpty;

  /// Copie avec de nouveaux jetons (après rafraîchissement), sans toucher au
  /// profil.
  Session withTokens({
    required String token,
    String? refreshToken,
    required int savedAtMs,
  }) =>
      Session(
        token: token,
        refreshToken: refreshToken ?? this.refreshToken,
        username: username,
        userType: userType,
        userRemoteId: userRemoteId,
        savedAtMs: savedAtMs,
      );

  /// Sérialisation destinée au stockage sécurisé.
  Map<String, dynamic> toJson() => <String, dynamic>{
        'token': token,
        if (refreshToken != null) 'refreshToken': refreshToken,
        'username': username,
        'userType': userType,
        if (userRemoteId != null) 'userRemoteId': userRemoteId,
        'savedAtMs': savedAtMs,
      };

  /// Désérialisation tolérante : une session corrompue est traitée comme
  /// absente par [SessionStore], jamais comme un plantage au démarrage.
  static Session? fromJson(Map<String, dynamic> json) {
    final Object? token = json['token'];
    if (token is! String || token.isEmpty) return null;

    return Session(
      token: token,
      refreshToken: json['refreshToken'] as String?,
      username: json['username'] as String? ?? '',
      userType: json['userType'] as String? ?? '',
      userRemoteId: json['userRemoteId'] as String?,
      savedAtMs: (json['savedAtMs'] as num?)?.toInt() ?? 0,
    );
  }

  /// Encodage utilisé par [SessionStore] (une seule valeur écrite).
  String encode() => jsonEncode(toJson());

  /// Décodage d'un bloc écrit par [encode] ; `null` si illisible.
  static Session? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final Object? decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return fromJson(decoded);
    } on FormatException {
      return null;
    }
  }

  @override
  String toString() =>
      'Session(username: $username, userType: $userType, token: <masqué>)';
}
