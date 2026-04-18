import 'dart:async';

import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

void main() {
  runApp(const SongifyApp());
}

class SongifyApp extends StatelessWidget {
  const SongifyApp({super.key, this.controller});

  final PlaybackController? controller;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Songify',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF07111F),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF7A18),
          brightness: Brightness.dark,
          primary: const Color(0xFFFF8C42),
          secondary: const Color(0xFF32C5FF),
          surface: const Color(0xFF132238),
        ),
        textTheme: Typography.whiteMountainView.apply(
          bodyColor: Colors.white,
          displayColor: Colors.white,
        ),
      ),
      home: MusicPlayerPage(controller: controller),
    );
  }
}

class Track {
  const Track({
    required this.title,
    required this.artist,
    required this.album,
    required this.assetPath,
    required this.fallbackDuration,
    required this.artColor,
  });

  final String title;
  final String artist;
  final String album;
  final String assetPath;
  final Duration fallbackDuration;
  final Color artColor;
}

const List<Track> demoTracks = <Track>[
  Track(
    title: 'Neon Skyline',
    artist: 'Luna Harbor',
    album: 'City Afterglow',
    assetPath: 'assets/audio/neon_skyline.wav',
    fallbackDuration: Duration(seconds: 10),
    artColor: Color(0xFFFF8C42),
  ),
  Track(
    title: 'Golden Hour Drive',
    artist: 'Cassette Coast',
    album: 'Sunset Signals',
    assetPath: 'assets/audio/golden_hour_drive.wav',
    fallbackDuration: Duration(seconds: 10),
    artColor: Color(0xFF32C5FF),
  ),
  Track(
    title: 'Midnight Static',
    artist: 'Nova Echo',
    album: 'After Hours FM',
    assetPath: 'assets/audio/midnight_static.wav',
    fallbackDuration: Duration(seconds: 10),
    artColor: Color(0xFF8D6BFF),
  ),
  Track(
    title: 'Velvet Run',
    artist: 'Atlas Bloom',
    album: 'Night Patterns',
    assetPath: 'assets/audio/velvet_run.wav',
    fallbackDuration: Duration(seconds: 10),
    artColor: Color(0xFF18D2A6),
  ),
];

class PlayerSnapshot {
  const PlayerSnapshot({
    required this.currentIndex,
    required this.position,
    required this.duration,
    required this.isPlaying,
    required this.isShuffleEnabled,
    required this.isRepeatEnabled,
    required this.isReady,
    this.errorMessage,
  });

  factory PlayerSnapshot.initial(List<Track> tracks) {
    return PlayerSnapshot(
      currentIndex: 0,
      position: Duration.zero,
      duration: tracks.first.fallbackDuration,
      isPlaying: false,
      isShuffleEnabled: false,
      isRepeatEnabled: true,
      isReady: false,
    );
  }

  final int currentIndex;
  final Duration position;
  final Duration duration;
  final bool isPlaying;
  final bool isShuffleEnabled;
  final bool isRepeatEnabled;
  final bool isReady;
  final String? errorMessage;

  PlayerSnapshot copyWith({
    int? currentIndex,
    Duration? position,
    Duration? duration,
    bool? isPlaying,
    bool? isShuffleEnabled,
    bool? isRepeatEnabled,
    bool? isReady,
    String? errorMessage,
    bool clearError = false,
  }) {
    return PlayerSnapshot(
      currentIndex: currentIndex ?? this.currentIndex,
      position: position ?? this.position,
      duration: duration ?? this.duration,
      isPlaying: isPlaying ?? this.isPlaying,
      isShuffleEnabled: isShuffleEnabled ?? this.isShuffleEnabled,
      isRepeatEnabled: isRepeatEnabled ?? this.isRepeatEnabled,
      isReady: isReady ?? this.isReady,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
    );
  }
}

abstract class PlaybackController extends ChangeNotifier {
  PlaybackController(this.tracks);

  final List<Track> tracks;

  PlayerSnapshot get snapshot;

  Future<void> initialize();

  Future<void> togglePlayback();

  Future<void> seek(Duration position);

  Future<void> selectTrack(int index);

  Future<void> playPrevious();

  Future<void> playNext();

  Future<void> toggleShuffle();

  Future<void> toggleRepeat();

  Future<void> close();
}

class JustAudioPlaybackController extends PlaybackController {
  JustAudioPlaybackController() : super(demoTracks) {
    _player = AudioPlayer();
    _snapshot = PlayerSnapshot.initial(tracks);
    _attachListeners();
  }

  late final AudioPlayer _player;
  late PlayerSnapshot _snapshot;
  final List<StreamSubscription<dynamic>> _subscriptions =
      <StreamSubscription<dynamic>>[];
  bool _didInitialize = false;

  @override
  PlayerSnapshot get snapshot => _snapshot;

  void _attachListeners() {
    _subscriptions.addAll(<StreamSubscription<dynamic>>[
      _player.positionStream.listen((_) => _syncFromPlayer()),
      _player.durationStream.listen((_) => _syncFromPlayer()),
      _player.playerStateStream.listen((_) => _syncFromPlayer()),
      _player.currentIndexStream.listen((_) => _syncFromPlayer()),
      _player.shuffleModeEnabledStream.listen((_) => _syncFromPlayer()),
      _player.loopModeStream.listen((_) => _syncFromPlayer()),
    ]);
  }

  void _syncFromPlayer({String? errorMessage, bool clearError = false}) {
    final int currentIndex = _player.currentIndex ?? _snapshot.currentIndex;
    final Duration duration =
        _player.duration ?? tracks[currentIndex].fallbackDuration;
    final Duration boundedPosition = _player.position > duration
        ? duration
        : _player.position;

    _snapshot = _snapshot.copyWith(
      currentIndex: currentIndex,
      position: boundedPosition,
      duration: duration,
      isPlaying: _player.playing,
      isShuffleEnabled: _player.shuffleModeEnabled,
      isRepeatEnabled: _player.loopMode != LoopMode.off,
      isReady: _didInitialize,
      errorMessage: errorMessage,
      clearError: clearError,
    );
    notifyListeners();
  }

  @override
  Future<void> initialize() async {
    if (_didInitialize) {
      return;
    }

    try {
      await _player.setLoopMode(LoopMode.all);
      await _player.setAudioSources(
        tracks
            .map(
              (Track track) => AudioSource.asset(track.assetPath, tag: track),
            )
            .toList(),
        initialIndex: 0,
      );
      _didInitialize = true;
      _syncFromPlayer(clearError: true);
      await _player.play();
    } catch (error) {
      _didInitialize = true;
      _syncFromPlayer(errorMessage: 'Audio failed to load: $error');
    }
  }

  @override
  Future<void> togglePlayback() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      await _player.play();
    }
    _syncFromPlayer();
  }

  @override
  Future<void> seek(Duration position) async {
    await _player.seek(position);
    _syncFromPlayer();
  }

  @override
  Future<void> selectTrack(int index) async {
    await _player.seek(Duration.zero, index: index);
    if (!_player.playing) {
      await _player.play();
    }
    _syncFromPlayer();
  }

  @override
  Future<void> playPrevious() async {
    if (_player.hasPrevious) {
      await _player.seekToPrevious();
    } else {
      await _player.seek(Duration.zero, index: tracks.length - 1);
    }
    if (!_player.playing) {
      await _player.play();
    }
    _syncFromPlayer();
  }

  @override
  Future<void> playNext() async {
    if (_player.hasNext) {
      await _player.seekToNext();
    } else {
      await _player.seek(Duration.zero, index: 0);
    }
    if (!_player.playing) {
      await _player.play();
    }
    _syncFromPlayer();
  }

  @override
  Future<void> toggleShuffle() async {
    final bool nextValue = !_player.shuffleModeEnabled;
    if (nextValue) {
      await _player.shuffle();
    }
    await _player.setShuffleModeEnabled(nextValue);
    _syncFromPlayer();
  }

  @override
  Future<void> toggleRepeat() async {
    final LoopMode loopMode = _player.loopMode == LoopMode.off
        ? LoopMode.all
        : LoopMode.off;
    await _player.setLoopMode(loopMode);
    _syncFromPlayer();
  }

  @override
  Future<void> close() async {
    for (final StreamSubscription<dynamic> subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _player.dispose();
  }
}

class MusicPlayerPage extends StatefulWidget {
  const MusicPlayerPage({super.key, this.controller});

  final PlaybackController? controller;

  @override
  State<MusicPlayerPage> createState() => _MusicPlayerPageState();
}

class _MusicPlayerPageState extends State<MusicPlayerPage> {
  late final PlaybackController _controller;
  late final bool _ownsController;

  @override
  void initState() {
    super.initState();
    _controller = widget.controller ?? JustAudioPlaybackController();
    _ownsController = widget.controller == null;
    unawaited(_controller.initialize());
  }

  @override
  void dispose() {
    if (_ownsController) {
      unawaited(_controller.close());
      _controller.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (BuildContext context, Widget? child) {
        final ThemeData theme = Theme.of(context);
        final PlayerSnapshot snapshot = _controller.snapshot;
        final Track track = _controller.tracks[snapshot.currentIndex];
        final double progressMax = snapshot.duration.inMilliseconds <= 0
            ? 1
            : snapshot.duration.inMilliseconds.toDouble();
        final double progressValue = snapshot.position.inMilliseconds
            .clamp(0, progressMax.toInt())
            .toDouble();

        return Scaffold(
          body: Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: <Color>[
                  Color(0xFF10233D),
                  Color(0xFF07111F),
                  Color(0xFF03070D),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: SafeArea(
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  final bool isWide = constraints.maxWidth >= 900;
                  final Widget playerPanel = _NowPlayingCard(
                    track: track,
                    theme: theme,
                    snapshot: snapshot,
                    onPlayPause: _controller.togglePlayback,
                    onPrevious: _controller.playPrevious,
                    onNext: _controller.playNext,
                    onShuffle: _controller.toggleShuffle,
                    onRepeat: _controller.toggleRepeat,
                    progressValue: progressValue,
                    progressMax: progressMax,
                    onSeek: (double value) =>
                        _controller.seek(Duration(milliseconds: value.round())),
                  );
                  final Widget queuePanel = _QueueCard(
                    tracks: _controller.tracks,
                    currentIndex: snapshot.currentIndex,
                    onSelectTrack: _controller.selectTrack,
                  );

                  return Padding(
                    padding: const EdgeInsets.all(24),
                    child: isWide
                        ? Row(
                            children: <Widget>[
                              Expanded(flex: 5, child: playerPanel),
                              const SizedBox(width: 24),
                              Expanded(flex: 4, child: queuePanel),
                            ],
                          )
                        : ListView(
                            children: <Widget>[
                              playerPanel,
                              const SizedBox(height: 24),
                              queuePanel,
                            ],
                          ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _NowPlayingCard extends StatelessWidget {
  const _NowPlayingCard({
    required this.track,
    required this.theme,
    required this.snapshot,
    required this.onPlayPause,
    required this.onPrevious,
    required this.onNext,
    required this.onShuffle,
    required this.onRepeat,
    required this.progressValue,
    required this.progressMax,
    required this.onSeek,
  });

  final Track track;
  final ThemeData theme;
  final PlayerSnapshot snapshot;
  final Future<void> Function() onPlayPause;
  final Future<void> Function() onPrevious;
  final Future<void> Function() onNext;
  final Future<void> Function() onShuffle;
  final Future<void> Function() onRepeat;
  final double progressValue;
  final double progressMax;
  final ValueChanged<double> onSeek;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        color: const Color(0x221B3257),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Songify',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Bundled demo tracks with real audio playback',
            style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 24),
          _AlbumArt(color: track.artColor),
          const SizedBox(height: 24),
          Text(
            track.title,
            style: theme.textTheme.headlineMedium?.copyWith(
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${track.artist}  |  ${track.album}',
            style: theme.textTheme.titleMedium?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 12),
          if (!snapshot.isReady)
            Text(
              'Preparing audio engine...',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white60,
              ),
            )
          else
            Text(
              snapshot.isPlaying
                  ? 'Now playing sample audio'
                  : 'Playback paused',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white60,
              ),
            ),
          if (snapshot.errorMessage case final String message) ...<Widget>[
            const SizedBox(height: 12),
            Text(
              message,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: const Color(0xFFFFB7B7),
              ),
            ),
          ],
          const SizedBox(height: 24),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 6,
              overlayShape: SliderComponentShape.noOverlay,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
            ),
            child: Slider(
              value: progressValue,
              max: progressMax,
              onChanged: snapshot.isReady ? onSeek : null,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                _formatDuration(snapshot.position),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white60,
                ),
              ),
              Text(
                _formatDuration(snapshot.duration),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white60,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: <Widget>[
              _ControlChip(
                icon: Icons.shuffle_rounded,
                isActive: snapshot.isShuffleEnabled,
                onTap: snapshot.isReady ? onShuffle : null,
                tooltip: 'Shuffle',
              ),
              const Spacer(),
              _RoundButton(
                icon: Icons.skip_previous_rounded,
                onPressed: snapshot.isReady ? onPrevious : null,
                tooltip: 'Previous',
              ),
              const SizedBox(width: 16),
              _RoundButton(
                icon: snapshot.isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                onPressed: snapshot.isReady ? onPlayPause : null,
                tooltip: snapshot.isPlaying ? 'Pause' : 'Play',
                isPrimary: true,
              ),
              const SizedBox(width: 16),
              _RoundButton(
                icon: Icons.skip_next_rounded,
                onPressed: snapshot.isReady ? onNext : null,
                tooltip: 'Next',
              ),
              const Spacer(),
              _ControlChip(
                icon: Icons.repeat_rounded,
                isActive: snapshot.isRepeatEnabled,
                onTap: snapshot.isReady ? onRepeat : null,
                tooltip: 'Repeat',
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _QueueCard extends StatelessWidget {
  const _QueueCard({
    required this.tracks,
    required this.currentIndex,
    required this.onSelectTrack,
  });

  final List<Track> tracks;
  final int currentIndex;
  final Future<void> Function(int index) onSelectTrack;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(32),
        color: const Color(0x161E2E45),
        border: Border.all(color: Colors.white12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            'Up Next',
            style: theme.textTheme.headlineSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap a bundled sample track to hear a different tone.',
            style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 20),
          for (int index = 0; index < tracks.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _TrackTile(
                track: tracks[index],
                index: index,
                isActive: index == currentIndex,
                onTap: () => unawaited(onSelectTrack(index)),
              ),
            ),
        ],
      ),
    );
  }
}

class _TrackTile extends StatelessWidget {
  const _TrackTile({
    required this.track,
    required this.index,
    required this.isActive,
    required this.onTap,
  });

  final Track track;
  final int index;
  final bool isActive;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(24),
      child: Ink(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: isActive ? const Color(0xFF1A3558) : const Color(0xFF0D192A),
          border: Border.all(color: isActive ? track.artColor : Colors.white10),
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  colors: <Color>[
                    track.artColor,
                    track.artColor.withValues(alpha: 0.4),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Center(
                child: Text(
                  '${index + 1}',
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    track.title,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    track.artist,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              _formatDuration(track.fallbackDuration),
              style: theme.textTheme.bodyMedium?.copyWith(
                color: Colors.white60,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AlbumArt extends StatelessWidget {
  const _AlbumArt({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(32),
          gradient: LinearGradient(
            colors: <Color>[
              color,
              color.withValues(alpha: 0.75),
              const Color(0xFF09111C),
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: color.withValues(alpha: 0.35),
              blurRadius: 40,
              spreadRadius: 4,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: Stack(
          children: <Widget>[
            Positioned(
              top: 24,
              right: 24,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withValues(alpha: 0.08),
                ),
              ),
            ),
            Center(
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF08111C),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.1),
                    width: 16,
                  ),
                ),
                child: Center(
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: color,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({
    required this.icon,
    required this.onPressed,
    required this.tooltip,
    this.isPrimary = false,
  });

  final IconData icon;
  final Future<void> Function()? onPressed;
  final String tooltip;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: onPressed == null
            ? const Color(0xFF243444)
            : isPrimary
            ? const Color(0xFFFF8C42)
            : const Color(0xFF112238),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed == null ? null : () => unawaited(onPressed!()),
          child: SizedBox(
            width: isPrimary ? 72 : 56,
            height: isPrimary ? 72 : 56,
            child: Icon(icon, color: Colors.white),
          ),
        ),
      ),
    );
  }
}

class _ControlChip extends StatelessWidget {
  const _ControlChip({
    required this.icon,
    required this.isActive,
    required this.onTap,
    required this.tooltip,
  });

  final IconData icon;
  final bool isActive;
  final Future<void> Function()? onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: isActive
            ? Colors.white.withValues(alpha: 0.15)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap == null ? null : () => unawaited(onTap!()),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Icon(icon, color: isActive ? Colors.white : Colors.white54),
          ),
        ),
      ),
    );
  }
}

String _formatDuration(Duration duration) {
  final int minutes = duration.inMinutes;
  final int seconds = duration.inSeconds % 60;
  return '$minutes:${seconds.toString().padLeft(2, '0')}';
}
