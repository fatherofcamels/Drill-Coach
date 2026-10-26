import 'dart:math';

import 'package:drill_coach/drill_controller.dart';
import 'package:flutter_test/flutter_test.dart';

class FakeSpeaker implements Speaker {
  final List<String> spoken = [];
  @override
  Future<void> speak(String text) async => spoken.add(text);
  @override
  Future<void> beep() async => spoken.add('beep');
  @override
  Future<void> stop() async {}
}

void main() {
  test('colour drill beeps each second, then speaks 4,3,2,1 and Go', () {
    final speaker = FakeSpeaker();
    final c = DrillController(
      DrillSettings(countdownSeconds: 7, rounds: 2),
      speaker,
      random: Random(1),
      autoTick: false,
    )..start();
    expect(drillColours.keys, contains(speaker.spoken.first));
    for (var i = 0; i < 7; i++) {
      c.tick();
    }
    expect(speaker.spoken.sublist(1, 8), [
      'beep',
      '5',
      '4',
      '3',
      '2',
      '1',
      'Go',
    ]);
    expect(c.round, 2);
    for (var i = 0; i < 7; i++) {
      c.tick();
    }
    expect(c.finished, isTrue);
  });

  test('beep countdown beeps each second instead of speaking numbers', () {
    final speaker = FakeSpeaker();
    final c = DrillController(
      DrillSettings(countdownSeconds: 3, beepCountdown: true, rounds: 1),
      speaker,
      random: Random(1),
      autoTick: false,
    )..start();

    for (var i = 0; i < 3; i++) {
      c.tick();
    }

    expect(drillColours.keys, contains(speaker.spoken.first));
    expect(speaker.spoken.sublist(1), ['beep', 'beep', 'Go']);
  });

  test('beep test shortens the countdown every level down to the floor', () {
    final s = DrillSettings(
      countdownSeconds: 6,
      beepTest: true,
      shrinkSeconds: 1,
      roundsPerLevel: 2,
    );
    expect(
      [for (var r = 1; r <= 9; r++) s.countdownForRound(r)],
      [6, 6, 5, 5, 4, 4, 3, 3, 3],
    );
    expect(DrillSettings(countdownSeconds: 6).countdownForRound(9), 6);
  });

  test('direction drill counts up and calls direction within range', () {
    for (var seed = 0; seed < 20; seed++) {
      final speaker = FakeSpeaker();
      final c = DrillController(
        DrillSettings(
          type: DrillType.direction,
          minSeconds: 2,
          maxSeconds: 6,
          rounds: 1,
        ),
        speaker,
        random: Random(seed),
        autoTick: false,
      )..start();
      final target = c.targetSeconds;
      expect(target, inInclusiveRange(2, 6));
      var ticks = 0;
      while (c.running) {
        c.tick();
        ticks++;
      }
      expect(ticks, target);
      expect(speaker.spoken, hasLength(1));
      expect(drillDirections, contains(speaker.spoken.single));
    }
  });
}
