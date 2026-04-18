import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:songify/main.dart';

void main() {
  setUp(() {
    final TestWidgetsFlutterBinding binding =
        TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first
      ..physicalSize = const Size(1440, 1600)
      ..devicePixelRatio = 1;
  });

  tearDown(() {
    final TestWidgetsFlutterBinding binding =
        TestWidgetsFlutterBinding.ensureInitialized();
    binding.platformDispatcher.views.first.resetPhysicalSize();
    binding.platformDispatcher.views.first.resetDevicePixelRatio();
  });

  testWidgets('renders music player shell and switches tracks', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SongifyApp());

    expect(find.text('Songify'), findsOneWidget);
    expect(find.text('Up Next'), findsOneWidget);
    expect(find.text('Neon Skyline'), findsWidgets);
    expect(find.text('Golden Hour Drive'), findsOneWidget);

    await tester.tap(find.text('Golden Hour Drive'));
    await tester.pump();

    expect(find.textContaining('Sunset Signals'), findsOneWidget);
  });

  testWidgets('playback button toggles between pause and play', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const SongifyApp());

    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();

    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
  });
}
