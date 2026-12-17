import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// ============================================================================
/// SOUND SERVICE — sons d'interface (assets/sounds/).
///
///   • [playPress]   → `press.mp3`     : tap sur un bouton (feedback tactile).
///   • [playPayment] → `payement.mp3`  : vente validée.
///
/// Les sons sont PRÉCHARGÉS au démarrage via [init] : sur Android, un son
/// joué avant d'être chargé est ignoré (SoundPool : "play soundID not READY").
///
/// Toutes les erreurs sont journalisées sans jamais être propagées.
///
/// Usage :
///   main() → await SoundService.init();
///   onTap: SoundService.press(() => doSomething()),
/// ============================================================================
class SoundService {
  SoundService._();

  static const String _pressAsset = 'sounds/press.wav';
  static const String _paymentAsset = 'sounds/payement.mp3';

  static AudioPlayer? _pressPlayer;
  static AudioPlayer? _paymentPlayer;
  static Future<void>? _initFuture;

  /// Joue le son « press » — appelé à chaque tap de bouton.
  static void playPress() => _play(isPress: true);

  /// Joue le son « payement » — après une vente validée.
  static void playPayment() => _play(isPress: false);

  /// Enveloppe [onTap] pour jouer le son « press » avant l'action.
  /// Retourne `null` si [onTap] est `null` (bouton désactivé → pas de son).
  static VoidCallback? press(VoidCallback? onTap) {
    if (onTap == null) return null;
    return () {
      playPress();
      onTap();
    };
  }

  /// Vrai quand on tourne sous `flutter test` : aucun son, aucun canal plate-forme.
  static bool get _underTest {
    try {
      return WidgetsBinding.instance.runtimeType.toString().contains('Test');
    } catch (_) {
      return false;
    }
  }

  /// À appeler une fois au démarrage, après `WidgetsFlutterBinding.ensureInitialized()`.
  /// Plusieurs appels successifs ne rechargent rien.
  static Future<void> init() {
    if (_underTest) return Future.value();
    return _initFuture ??= _preloadAll();
  }

  static Future<void> _preloadAll() async {
    try {
      _pressPlayer ??= await _createPlayer(_pressAsset);
      _paymentPlayer ??= await _createPlayer(_paymentAsset);
    } catch (e, st) {
      debugPrint('SoundService: échec du préchargement : $e\n$st');
      _initFuture = null; // on réessaiera au prochain son
    }
  }

  /// Crée un lecteur et charge le fichier AVANT toute lecture.
  static Future<AudioPlayer> _createPlayer(String asset) async {
    final player = AudioPlayer();
    await player.setReleaseMode(ReleaseMode.stop);
    await player.setSource(AssetSource(asset));
    return player;
  }

  static Future<void> _play({required bool isPress}) async {
    if (_underTest) return;
    try {
      await init(); // attend la fin du préchargement si nécessaire

      final player = isPress ? _pressPlayer : _paymentPlayer;
      if (player == null) return;

      await player.stop();   // remet la lecture à zéro (clics rapides)
      await player.resume(); // le son est déjà chargé → lecture immédiate
    } catch (e) {
      debugPrint('SoundService: erreur de lecture : $e');
    }
  }
}