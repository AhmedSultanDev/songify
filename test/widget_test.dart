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

  testWidgets('renders player shell and switches tracks', (
    WidgetTester tester,
  ) async {
    final FakePlaybackController controller = FakePlaybackController();

    await tester.pumpWidget(SongifyApp(controller: controller));

    expect(find.text('Songify'), findsOneWidget);
    expect(find.text('Up Next'), findsOneWidget);
    expect(find.text('Neon Skyline'), findsWidgets);

    await tester.tap(find.text('Golden Hour Drive'));
    await tester.pump();

    expect(find.textContaining('Sunset Signals'), findsOneWidget);
  });

  testWidgets('playback button toggles between pause and play', (
    WidgetTester tester,
  ) async {
    final FakePlaybackController controller = FakePlaybackController();

    await tester.pumpWidget(SongifyApp(controller: controller));

    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pump();

    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
  });
}

class FakePlaybackController extends PlaybackController {
  FakePlaybackController()
    : _snapshot = PlayerSnapshot(
        currentIndex: 0,
        position: Duration.zero,
        duration: demoTracks.first.fallbackDuration,
        isPlaying: true,
        isShuffleEnabled: false,
        isRepeatEnabled: true,
        isReady: true,
      ),
      super(demoTracks);

  PlayerSnapshot _snapshot;

  @override
  PlayerSnapshot get snapshot => _snapshot;

  @override
  Future<void> initialize() async {}

  @override
  Future<void> close() async {}

  @override
  Future<void> playNext() async {
    final int nextIndex = (_snapshot.currentIndex + 1) % tracks.length;
    await selectTrack(nextIndex);
  }

  @override
  Future<void> playPrevious() async {
    final int nextIndex =
        (_snapshot.currentIndex - 1 + tracks.length) % tracks.length;
    await selectTrack(nextIndex);
  }

  @override
  Future<void> seek(Duration position) async {
    _snapshot = _snapshot.copyWith(position: position);
    notifyListeners();
  }

  @override
  Future<void> selectTrack(int index) async {
    _snapshot = _snapshot.copyWith(
      currentIndex: index,
      position: Duration.zero,
      duration: tracks[index].fallbackDuration,
    );
    notifyListeners();
  }

  @override
  Future<void> togglePlayback() async {
    _snapshot = _snapshot.copyWith(isPlaying: !_snapshot.isPlaying);
    notifyListeners();
  }

  @override
  Future<void> toggleRepeat() async {
    _snapshot = _snapshot.copyWith(isRepeatEnabled: !_snapshot.isRepeatEnabled);
    notifyListeners();
  }

  @override
  Future<void> toggleShuffle() async {
    _snapshot = _snapshot.copyWith(
      isShuffleEnabled: !_snapshot.isShuffleEnabled,
    );
    notifyListeners();
  }
}
