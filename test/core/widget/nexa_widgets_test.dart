import 'dart:ui' show Tristate, SemanticsAction;

import 'package:flutter_test/flutter_test.dart';
import 'package:hiddify/core/theme/app_theme.dart';
import 'package:hiddify/core/theme/app_theme_mode.dart';
import 'package:hiddify/core/widget/nexa/nexa_power_orb.dart';
import 'package:hiddify/core/widget/nexa/nexa_widgets.dart';
import 'package:material_ui/material_ui.dart';

Widget _host(Widget child, {TextDirection direction = TextDirection.ltr}) {
  final theme = AppTheme(AppThemeMode.dark, null).darkTheme(null);
  return MaterialApp(
    theme: theme,
    home: Directionality(
      textDirection: direction,
      child: Scaffold(body: Center(child: child)),
    ),
  );
}

void main() {
  testWidgets('segmented control changes selection and slides in RTL', (tester) async {
    var selected = 'a';
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => NexaSegmented<String>(
            selected: selected,
            onChanged: (value) => setState(() => selected = value),
            segments: const [NexaSegment('a', 'All'), NexaSegment('b', 'Fastest'), NexaSegment('c', 'Favorites')],
          ),
        ),
        direction: TextDirection.rtl,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Favorites'));
    await tester.pumpAndSettle();
    expect(selected, 'c');

    final align = tester.widget<AnimatedAlign>(find.byType(AnimatedAlign));
    expect(align.alignment, const AlignmentDirectional(1, 0));
  });

  testWidgets('segmented control exposes selected state to screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      _host(
        NexaSegmented<String>(
          selected: 'a',
          onChanged: (_) {},
          segments: const [NexaSegment('a', 'All'), NexaSegment('b', 'Fast')],
          semanticLabel: 'Server lists',
        ),
      ),
    );
    await tester.pumpAndSettle();
    final fast = tester.getSemantics(find.bySemanticsLabel('Fast'));
    expect(fast.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    final all = tester.getSemantics(find.bySemanticsLabel('All'));
    expect(all.getSemanticsData().flagsCollection.isSelected, Tristate.isTrue);
    handle.dispose();
  });

  testWidgets('switch toggles on tap and reports its state', (tester) async {
    var value = false;
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) =>
              NexaSwitch(value: value, semanticLabel: 'Kill switch', onChanged: (next) => setState(() => value = next)),
        ),
      ),
    );
    expect(find.bySemanticsLabel('Kill switch'), findsOneWidget);
    await tester.tap(find.byType(NexaSwitch));
    await tester.pumpAndSettle();
    expect(value, isTrue);
  });

  testWidgets('disabled switch ignores taps', (tester) async {
    await tester.pumpWidget(_host(const NexaSwitch(value: false, onChanged: null, semanticLabel: 'Optional')));
    await tester.tap(find.byType(NexaSwitch));
    await tester.pump();
    final node = tester.getSemantics(find.bySemanticsLabel('Optional'));
    expect(node.getSemanticsData().flagsCollection.isEnabled, Tristate.isFalse);
  });

  testWidgets('section expands and collapses from its header', (tester) async {
    await tester.pumpWidget(
      _host(const NexaSection(title: 'Connection details', subtitle: 'Traffic', children: [Text('Body content')])),
    );
    expect(find.text('Body content'), findsNothing);
    await tester.tap(find.text('Connection details'));
    await tester.pumpAndSettle();
    expect(find.text('Body content'), findsOneWidget);
    await tester.tap(find.text('Connection details'));
    await tester.pumpAndSettle();
    expect(find.text('Body content'), findsNothing);
  });

  testWidgets('button is inert when disabled', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      _host(
        Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            NexaButton(label: 'Enabled', onPressed: () => taps++),
            const NexaButton(label: 'Disabled', onPressed: null),
          ],
        ),
      ),
    );
    await tester.tap(find.text('Disabled'));
    await tester.pump();
    expect(taps, 0);
    await tester.tap(find.text('Enabled'));
    await tester.pump();
    expect(taps, 1);
  });

  testWidgets('power orb reports tap and hold', (tester) async {
    var taps = 0;
    var holds = 0;
    await tester.pumpWidget(
      _host(
        NexaPowerOrb(
          state: NexaOrbState.connected,
          label: 'Disconnect',
          semanticLabel: 'Disconnect',
          onTap: () => taps++,
          onLongPress: () => holds++,
        ),
      ),
    );
    expect(find.text('Disconnect'), findsOneWidget);
    await tester.tap(find.byType(NexaPowerOrb));
    await tester.pump(const Duration(milliseconds: 300));
    expect(taps, 1);
    await tester.longPress(find.byType(NexaPowerOrb));
    await tester.pump(const Duration(milliseconds: 300));
    expect(holds, 1);
  });

  testWidgets('idle orb schedules no endless animation', (tester) async {
    await tester.pumpWidget(
      _host(NexaPowerOrb(state: NexaOrbState.idle, label: 'Connect', semanticLabel: 'Connect', onTap: () {})),
    );
    await tester.pump(const Duration(milliseconds: 200));
    expect(tester.binding.hasScheduledFrame, isFalse);
  });
}
