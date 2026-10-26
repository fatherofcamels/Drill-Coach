import 'dart:async';
import 'dart:math';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

abstract class Speaker {
  Future<void> speak(String text);
  Future<void> beep();
  Future<void> stop();
}

class TtsSpeaker implements Speaker {
  final FlutterTts _tts = FlutterTts();
  final AudioPlayer _player = AudioPlayer();

  TtsSpeaker() {
    _tts.setSpeechRate(0.8);
    _player.setReleaseMode(ReleaseMode.stop);
  }

  @override
  Future<void> beep() async {
    await _player.stop();
    await _player.play(AssetSource('beep.wav'));
  }

  @override
  Future<void> speak(String text) async {
    await _tts.stop();
    await _tts.speak(text);
  }

  @override
  Future<void> stop() async {
    await _tts.stop();
  }
}

enum DrillType { colour, direction }

const Map<String, Color> drillColours = {
  'Red': Colors.red,
  'Blue': Colors.blue,
  'Green': Colors.green,
  'Yellow': Colors.yellow,
  'Orange': Colors.orange,
  'Purple': Colors.purple,
};

const List<String> drillDirections = [
  'Left',
  'Right',
  'Spin right',
  'Spin left',
];

const Map<String, IconData> directionIcons = {
  'Left': Icons.arrow_back,
  'Right': Icons.arrow_forward,
  'Spin right': Icons.rotate_right,
  'Spin left': Icons.rotate_left,
};

class DrillSettings {
  DrillType type;
  // Colour drill: countdown length in seconds.
  int countdownSeconds;
  // Direction drill: the call happens at a random time in [min, max] seconds.
  int minSeconds;
  int maxSeconds;
  // 0 means endless.
  int rounds;
  // Beep test: shorten the colour countdown as rounds go on.
  bool beepTest;
  // Play a beep instead of speaking each colour countdown number.
  bool beepCountdown;
  int shrinkSeconds;
  int roundsPerLevel;
  Set<String> colours;

  static const int minCountdown = 3;

  DrillSettings({
    this.type = DrillType.colour,
    this.countdownSeconds = 5,
    this.minSeconds = 3,
    this.maxSeconds = 8,
    this.rounds = 0,
    this.beepTest = false,
    this.beepCountdown = false,
    this.shrinkSeconds = 1,
    this.roundsPerLevel = 2,
    Set<String>? colours,
  }) : colours = colours ?? drillColours.keys.toSet();

  /// Countdown length for a 1-based round number.
  int countdownForRound(int round) {
    if (!beepTest) return countdownSeconds;
    final level = (round - 1) ~/ roundsPerLevel;
    final target = countdownSeconds - shrinkSeconds * level;
    return max(min(countdownSeconds, minCountdown), target);
  }
}

class DrillController extends ChangeNotifier {
  DrillController(
    this.settings,
    this.speaker, {
    Random? random,
    this.autoTick = true,
  }) : _random = random ?? Random();

  final DrillSettings settings;
  final Speaker speaker;
  final Random _random;
  final bool autoTick;

  Timer? _timer;
  bool running = false;
  bool paused = false;
  bool finished = false;
  int round = 0;
  // Colour drill: seconds remaining. Direction drill: seconds elapsed.
  int seconds = 0;
  int _targetSeconds = 0;
  String? call;
  Color? callColour;

  int get targetSeconds => _targetSeconds;

  void start() {
    stop(silent: true);
    running = true;
    paused = false;
    finished = false;
    round = 0;
    call = null;
    _nextRound();
    _startTimer();
    notifyListeners();
  }

  void togglePause() {
    if (!running) return;
    paused = !paused;
    notifyListeners();
  }

  void stop({bool silent = false}) {
    _timer?.cancel();
    _timer = null;
    running = false;
    paused = false;
    speaker.stop();
    if (!silent) notifyListeners();
  }

  void _startTimer() {
    if (!autoTick) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => tick());
  }

  /// Advances the drill by one second.
  void tick() {
    if (!running || paused) return;
    if (settings.type == DrillType.colour) {
      _tickColour();
    } else {
      _tickDirection();
    }
    notifyListeners();
  }

  void _tickColour() {
    seconds--;
    if (seconds <= 0) {
      speaker.speak('Go');
      _afterRound();
    } else if (settings.beepCountdown) {
      speaker.beep();
    } else if (seconds <= 5) {
      speaker.speak('$seconds');
    } else {
      speaker.beep();
    }
  }

  void _tickDirection() {
    seconds++;
    if (seconds >= _targetSeconds) {
      call = drillDirections[_random.nextInt(drillDirections.length)];
      speaker.speak(call!);
      _afterRound();
    }
  }

  void _afterRound() {
    if (settings.rounds > 0 && round >= settings.rounds) {
      _timer?.cancel();
      _timer = null;
      running = false;
      finished = true;
      return;
    }
    _nextRound();
  }

  void _nextRound() {
    round++;
    if (settings.type == DrillType.colour) {
      final options = settings.colours.isEmpty
          ? drillColours.keys.toList()
          : settings.colours.toList();
      final choices = options.length > 1
          ? options.where((c) => c != call).toList()
          : options;
      call = choices[_random.nextInt(choices.length)];
      callColour = drillColours[call];
      seconds = settings.countdownForRound(round);
      speaker.speak(call!);
    } else {
      final lo = min(settings.minSeconds, settings.maxSeconds);
      final hi = max(settings.minSeconds, settings.maxSeconds);
      _targetSeconds = lo + _random.nextInt(hi - lo + 1);
      seconds = 0;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    speaker.stop();
    super.dispose();
  }
}
