import 'package:flutter/material.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import 'drill_controller.dart';

void main() => runApp(const DrillCoachApp());

class DrillCoachApp extends StatelessWidget {
  const DrillCoachApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Drill Coach',
      theme: ThemeData(colorSchemeSeed: Colors.teal, useMaterial3: true),
      home: const SettingsScreen(),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final settings = DrillSettings();

  Widget _stepper(String label, int value, int minValue, int maxValue, ValueChanged<int> onChanged) {
    return ListTile(
      title: Text(label),
      trailing: Row(mainAxisSize: MainAxisSize.min, children: [
        IconButton(
          icon: const Icon(Icons.remove),
          onPressed: value > minValue ? () => setState(() => onChanged(value - 1)) : null,
        ),
        Text('$value', style: Theme.of(context).textTheme.titleLarge),
        IconButton(
          icon: const Icon(Icons.add),
          onPressed: value < maxValue ? () => setState(() => onChanged(value + 1)) : null,
        ),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isColour = settings.type == DrillType.colour;
    return Scaffold(
      appBar: AppBar(title: const Text('Drill Coach')),
      body: ListView(children: [
        Padding(
          padding: const EdgeInsets.all(16),
          child: SegmentedButton<DrillType>(
            segments: const [
              ButtonSegment(value: DrillType.colour, label: Text('Colour countdown')),
              ButtonSegment(value: DrillType.direction, label: Text('Direction count-up')),
            ],
            selected: {settings.type},
            onSelectionChanged: (s) => setState(() => settings.type = s.first),
          ),
        ),
        if (isColour) ...[
          _stepper('Countdown (seconds)', settings.countdownSeconds, 3, 60,
              (v) => settings.countdownSeconds = v),
          SwitchListTile(
            title: const Text('Beep countdown'),
            subtitle: const Text('Beep each second instead of speaking the numbers'),
            value: settings.beepCountdown,
            onChanged: (v) => setState(() => settings.beepCountdown = v),
          ),
          SwitchListTile(
            title: const Text('Beep test (gets faster)'),
            subtitle: const Text('Countdown shrinks as rounds go on, down to 3s'),
            value: settings.beepTest,
            onChanged: (v) => setState(() => settings.beepTest = v),
          ),
          if (settings.beepTest) ...[
            _stepper('Shorten by (seconds)', settings.shrinkSeconds, 1, 5,
                (v) => settings.shrinkSeconds = v),
            _stepper('Every N rounds', settings.roundsPerLevel, 1, 10,
                (v) => settings.roundsPerLevel = v),
          ],
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 8, 16, 0),
            child: Text('Colours'),
          ),
          Wrap(spacing: 8, children: [
            for (final name in drillColours.keys)
              FilterChip(
                label: Text(name),
                avatar: CircleAvatar(backgroundColor: drillColours[name]),
                selected: settings.colours.contains(name),
                onSelected: (on) => setState(() {
                  if (on) {
                    settings.colours.add(name);
                  } else if (settings.colours.length > 2) {
                    settings.colours.remove(name);
                  }
                }),
              ),
          ]),
        ] else ...[
          _stepper('Shortest time (seconds)', settings.minSeconds, 1, 120, (v) {
            settings.minSeconds = v;
            if (settings.maxSeconds < v) settings.maxSeconds = v;
          }),
          _stepper('Longest time (seconds)', settings.maxSeconds, 1, 120, (v) {
            settings.maxSeconds = v;
            if (settings.minSeconds > v) settings.minSeconds = v;
          }),
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text('Counts up from 0 and calls Left, Right, Spin right or '
                'Spin left at a random time between the two limits.'),
          ),
        ],
        _stepper('Rounds (0 = endless)', settings.rounds, 0, 99, (v) => settings.rounds = v),
        Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            icon: const Icon(Icons.play_arrow),
            label: const Text('Start drill'),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => DrillScreen(settings: settings)),
            ),
          ),
        ),
      ]),
    );
  }
}

class DrillScreen extends StatefulWidget {
  const DrillScreen({super.key, required this.settings});

  final DrillSettings settings;

  @override
  State<DrillScreen> createState() => _DrillScreenState();
}

class _DrillScreenState extends State<DrillScreen> {
  late final DrillController controller;

  @override
  void initState() {
    super.initState();
    WakelockPlus.enable();
    controller = DrillController(widget.settings, TtsSpeaker())..start();
  }

  @override
  void dispose() {
    controller.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final isColour = widget.settings.type == DrillType.colour;
        final bg = isColour ? (controller.callColour ?? Colors.black) : Colors.black;
        final fg = ThemeData.estimateBrightnessForColor(bg) == Brightness.dark
            ? Colors.white
            : Colors.black;
        final rounds = widget.settings.rounds;
        final roundText = rounds > 0 ? 'Round ${controller.round}/$rounds' : 'Round ${controller.round}';
        final String main;
        final String sub;
        if (controller.finished) {
          main = 'Done!';
          sub = '';
        } else if (isColour) {
          main = '${controller.seconds}';
          sub = controller.call ?? '';
        } else {
          main = controller.call ?? '${controller.seconds}';
          sub = controller.call == null
              ? 'Counting up…'
              : 'Next call in ${controller.targetSeconds}s or less';
        }
        return Scaffold(
          backgroundColor: bg,
          body: SafeArea(
            child: Center(
              child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                Text(roundText, style: TextStyle(color: fg, fontSize: 24)),
                if (!isColour && !controller.finished && directionIcons[controller.call] != null) ...[
                  Icon(directionIcons[controller.call], size: 220, color: fg),
                  Text(controller.call!,
                      style: TextStyle(color: fg, fontSize: 40, fontWeight: FontWeight.w600)),
                ] else
                  Text(main,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: fg, fontSize: 120, fontWeight: FontWeight.bold)),
                Text(isColour ? sub : '',
                    style: TextStyle(color: fg, fontSize: 48, fontWeight: FontWeight.w600)),
                const SizedBox(height: 40),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                  if (!controller.finished)
                    IconButton.filled(
                      iconSize: 48,
                      icon: Icon(controller.paused ? Icons.play_arrow : Icons.pause),
                      onPressed: controller.togglePause,
                    ),
                  const SizedBox(width: 24),
                  IconButton.filled(
                    iconSize: 48,
                    icon: const Icon(Icons.stop),
                    onPressed: () => Navigator.pop(context),
                  ),
                ]),
              ]),
            ),
          ),
        );
      },
    );
  }
}
