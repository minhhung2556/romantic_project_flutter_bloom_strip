import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloom_strip/flutter_bloom_strip.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _app({
  int count = 40,
  bool paused = false,
  bool autofocus = false,
  bool disableAnimations = false,
  ValueChanged<int>? onOpen,
  ValueChanged<int>? onFocusChanged,
  BloomStripController? controller,
  Widget? cursor,
  List<int>? built,
}) {
  return Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: MediaQueryData(disableAnimations: disableAnimations),
      child: Center(
        child: SizedBox(
          width: 600,
          height: 200,
          child: BloomStrip(
            itemCount: count,
            paused: paused,
            autofocus: autofocus,
            onOpen: onOpen,
            onFocusChanged: onFocusChanged,
            controller: controller,
            cursor: cursor,
            itemBuilder: (context, index) {
              built?.add(index);
              return ColoredBox(
                key: ValueKey<String>('photo$index'),
                color: const Color(0xFF336699),
              );
            },
          ),
        ),
      ),
    ),
  );
}

Future<void> _run(WidgetTester tester, Duration total) async {
  const step = Duration(milliseconds: 16);
  for (var t = Duration.zero; t < total; t += step) {
    await tester.pump(step);
  }
}

void main() {
  testWidgets('starts with the first photo in focus', (tester) async {
    final focus = <int>[];
    await tester.pumpWidget(_app(onFocusChanged: focus.add));
    await _run(tester, const Duration(milliseconds: 100));
    expect(focus.first, 0);
  });

  testWidgets('builds only the photos near the visible part', (tester) async {
    final built = <int>[];
    await tester.pumpWidget(_app(count: 5000, built: built));
    await _run(tester, const Duration(milliseconds: 100));
    expect(built.toSet().length, lessThan(100));
  });

  testWidgets('runs by itself and loops', (tester) async {
    final focus = <int>[];
    await tester.pumpWidget(_app(count: 4, onFocusChanged: focus.add));
    await _run(tester, const Duration(seconds: 6));
    // 32 px per second over 6 seconds is almost 7 photos, so with 4 photos it wraps.
    expect(focus.toSet().length, 4);
    expect(focus.every((i) => i >= 0 && i < 4), isTrue);
  });

  testWidgets('stands still when paused', (tester) async {
    final focus = <int>[];
    await tester.pumpWidget(_app(paused: true, onFocusChanged: focus.add));
    await _run(tester, const Duration(seconds: 4));
    expect(focus, [0]);
  });

  testWidgets('stands still when animations are disabled', (tester) async {
    final focus = <int>[];
    await tester.pumpWidget(
      _app(disableAnimations: true, onFocusChanged: focus.add),
    );
    await _run(tester, const Duration(seconds: 4));
    expect(focus, [0]);
  });

  testWidgets('stands still while a mouse is over it and the bloom follows it', (
    tester,
  ) async {
    final focus = <int>[];
    await tester.pumpWidget(_app(onFocusChanged: focus.add));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    final box = tester.getTopLeft(find.byType(BloomStrip));
    // The photo at index 0 is in the middle; 5 photos further right is index 5.
    await mouse.moveTo(box + const Offset(300 + 5 * 28, 100));
    await _run(tester, const Duration(seconds: 2));
    expect(focus.last, 5);
  });

  testWidgets('a mouse click opens the photo in focus', (tester) async {
    final opened = <int>[];
    await tester.pumpWidget(_app(onOpen: opened.add));
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    final box = tester.getTopLeft(find.byType(BloomStrip));
    await mouse.moveTo(box + const Offset(300, 100));
    await _run(tester, const Duration(seconds: 2));
    await mouse.down(box + const Offset(300, 100));
    await mouse.up();
    await tester.pump();
    expect(opened, [0]);
  });

  testWidgets(
    'touch: the first tap brings a photo to the middle, the second opens it',
    (tester) async {
      final opened = <int>[];
      final controller = BloomStripController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        _app(paused: true, onOpen: opened.add, controller: controller),
      );
      await _run(tester, const Duration(milliseconds: 100));
      final box = tester.getTopLeft(find.byType(BloomStrip));
      // Tap a photo outside the bloom, which is not the one in the middle.
      await tester.tapAt(box + const Offset(300 + 8 * 28, 100));
      await _run(tester, const Duration(seconds: 2));
      expect(opened, isEmpty);
      expect(controller.focusedIndex, 8);
      await tester.tapAt(box + const Offset(300, 100));
      await tester.pump();
      expect(opened, [8]);
    },
  );

  testWidgets('keyboard: arrows move, Enter opens', (tester) async {
    final opened = <int>[];
    final controller = BloomStripController();
    addTearDown(controller.dispose);
    FocusManager.instance.highlightStrategy =
        FocusHighlightStrategy.alwaysTraditional;
    addTearDown(
      () => FocusManager.instance.highlightStrategy =
          FocusHighlightStrategy.automatic,
    );
    await tester.pumpWidget(
      _app(autofocus: true, onOpen: opened.add, controller: controller),
    );
    await _run(tester, const Duration(milliseconds: 100));
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
    await _run(tester, const Duration(seconds: 2));
    expect(controller.focusedIndex, 2);
    await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
    await _run(tester, const Duration(seconds: 2));
    expect(controller.focusedIndex, 1);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    expect(opened, [1]);
  });

  testWidgets('the controller can bring a photo to the middle', (tester) async {
    final controller = BloomStripController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(_app(paused: true, controller: controller));
    await _run(tester, const Duration(milliseconds: 100));
    controller.goTo(7);
    await _run(tester, const Duration(seconds: 3));
    expect(controller.focusedIndex, 7);
  });

  testWidgets('shows the cursor widget only under a mouse', (tester) async {
    await tester.pumpWidget(_app(cursor: const Text('Open')));
    expect(find.text('Open'), findsNothing);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(find.byType(BloomStrip)));
    await tester.pump();
    expect(find.text('Open'), findsOneWidget);
    await mouse.moveTo(const Offset(-10, -10));
    await tester.pump();
    expect(find.text('Open'), findsNothing);
  });

  testWidgets('an empty strip builds nothing', (tester) async {
    await tester.pumpWidget(_app(count: 0));
    await _run(tester, const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
  });
}
