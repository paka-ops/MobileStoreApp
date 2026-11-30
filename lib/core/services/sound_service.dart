import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// ============================================================================
/// SOUND SERVICE — sons d'interface (assets/sounds/).
///
///   • [playPress]   → `press.mp3`    : tap sur un bouton (feedback tactile).
///   • [playPayment] → `payement.mp3` : vente validée.
///   • [playAsset]   → n'importe quel son du dossier `assets/sounds/`.
///
/// Personnaliser le son d'UN bouton particulier :
///
///   // Bouton du design system :
///   AppButton.primary(
///     label: 'Valider',
///     onPressed: save,
///     soundAsset: 'sounds/ding.mp3',   // ← son dédié à ce bouton
///   )
///
///   // Widget brut (GestureDetector, InkWell, IconButton…) :
///   onTap: SoundService.press(action, asset: 'sounds/ding.mp3')
///
/// Chaque asset a son propre AudioPlayer mis en cache (créé au premier tap,
/// réutilisé ensuite) : pas de rechargement ni de latence au démarrage. Le
/// mode de lecture est fixé au premier tap de l'asset.
///
/// Toutes les erreurs sont avalées (try/catch) : les widget tests Flutter
/// n'ont pas de canaux plate-forme audioplayers — un `MissingPluginException`
/// ne doit jamais faire échouer un test ni casser l'UI.
/// ============================================================================
class SoundService {
  SoundService._();

  /// Assets par défaut (chemins relatifs au dossier `assets/`).
  static const String pressAsset = 'sounds/press.mp3';
  static const String paymentAsset = 'sounds/payement.mp3';

  /// Cache : un AudioPlayer par asset — réutilisé à chaque tap.
  static final Map<String, AudioPlayer> _players = {};

  /// Joue le son « press » — appelé à chaque tap de bouton.
  /// Fire-and-forget : ne lance jamais d'erreur (voir [_playAsset]).
  static void playPress() => playAsset(pressAsset);

  /// Joue le son « payement » — après une vente validée.
  /// Fire-and-forget : ne lance jamais d'erreur (voir [_playAsset]).
  static void playPayment() => playAsset(paymentAsset, lowLatency: false);

  /// Joue n'importe quel son déclaré dans `assets/` (ex. `'sounds/ding.mp3'`).
  ///
  /// [lowLatency] (true par défaut) → SoundPool côté Android : idéal pour un
  /// son d'interface court. Mettre `false` pour un jingle plus long
  /// (MediaPlayer gère les fichiers longs et la position de lecture).
  static void playAsset(String asset, {bool lowLatency = true}) {
    _playAsset(asset, lowLatency: lowLatency);
  }

  /// Enveloppe [onTap] pour jouer le son « press » avant l'action — ou le son
  /// [asset] s'il est fourni (personnalisation d'un bouton particulier).
  /// Retourne `null` si [onTap] est `null` (bouton désactivé → pas de son).
  static VoidCallback? press(VoidCallback? onTap, {String? asset}) {
    if (onTap == null) return null;
    return () {
      playAsset(asset ?? pressAsset);
      onTap();
    };
  }

  /// Vrai quand on tourne sous `flutter test` (binding de test) : aucun son,
  /// aucun canal plate-forme — garantit que les widget tests restent verts.
  static bool get _underTest {
    try {
      return WidgetsBinding.instance.runtimeType.toString().contains('Test');
    } catch (_) {
      return false;
    }
  }

  static Future<void> _playAsset(String asset, {bool lowLatency = true}) async {
    if (_underTest) return;
    try {
      var player = _players[asset];
      if (player == null) {
        player = AudioPlayer();
        if (lowLatency) {
          // PlayerMode.lowLatency → SoundPool côté Android : latence quasi
          // nulle pour un son d'interface très court (press.mp3 ≈ 1,5 Ko).
          // En mode par défaut (MediaPlayer), le démarrage peut être assez
          // lent pour donner l'impression que le son ne joue pas.
          // (audioplayers 6.8.1 : le mode se règle via setPlayerMode.)
          await player.setPlayerMode(PlayerMode.lowLatency);
        }
        await player.setReleaseMode(ReleaseMode.stop);
        _players[asset] = player;
      }
      await player.stop();
      await player.play(AssetSource(asset));
    } catch (_) {
      // Jamais de propagation : tests widget sans canaux plate-forme,
      // plate-forme sans support audio, etc.
    }
  }
}
