import 'dart:async';

import 'package:flutter/material.dart';

void main() {
  runApp(const SongifyApp());
}

class SongifyApp extends StatelessWidget {
  const SongifyApp({super.key});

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
      home: const MusicPlayerPage(),
    );
  }
}

class Track {
  const Track({
    required this.title,
    required this.artist,
    required this.album,
    required this.duration,
    required this.artColor,
  });

  final String title;
  final String artist;
  final String album;
  final Duration duration;
  final Color artColor;
}

const List<Track> demoTracks = <Track>[
  Track(
    title: 'Neon Skyline',
    artist: 'Luna Harbor',
    album: 'City Afterglow',
    duration: Duration(minutes: 3, seconds: 24),
    artColor: Color(0xFFFF8C42),
  ),
  Track(
    title: 'Golden Hour Drive',
    artist: 'Cassette Coast',
    album: 'Sunset Signals',
    duration: Duration(minutes: 4, seconds: 7),
    artColor: Color(0xFF32C5FF),
  ),
  Track(
    title: 'Midnight Static',
    artist: 'Nova Echo',
    album: 'After Hours FM',
    duration: Duration(minutes: 2, seconds: 58),
    artColor: Color(0xFF8D6BFF),
  ),
  Track(
    title: 'Velvet Run',
    artist: 'Atlas Bloom',
    album: 'Night Patterns',
    duration: Duration(minutes: 5, seconds: 12),
    artColor: Color(0xFF18D2A6),
  ),
];

class MusicPlayerPage extends StatefulWidget {
  const MusicPlayerPage({super.key});

  @override
  State<MusicPlayerPage> createState() => _MusicPlayerPageState();
}

class _MusicPlayerPageState extends State<MusicPlayerPage> {
  static const Duration _tick = Duration(seconds: 1);

  int _currentIndex = 0;
  Duration _position = Duration.zero;
  bool _isPlaying = true;
  bool _isShuffleEnabled = false;
  bool _isRepeatEnabled = true;
  Timer? _timer;

  Track get _currentTrack => demoTracks[_currentIndex];

  @override
  void initState() {
    super.initState();
    _syncPlaybackTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _syncPlaybackTimer() {
    _timer?.cancel();
    if (!_isPlaying) {
      return;
    }

    _timer = Timer.periodic(_tick, (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        final Duration nextPosition = _position + _tick;
        if (nextPosition >= _currentTrack.duration) {
          if (_isRepeatEnabled) {
            _position = Duration.zero;
          } else {
            _advanceTrack();
          }
          return;
        }

        _position = nextPosition;
      });
    });
  }

  void _togglePlayback() {
    setState(() {
      _isPlaying = !_isPlaying;
    });
    _syncPlaybackTimer();
  }

  void _seekTo(double seconds) {
    setState(() {
      _position = Duration(seconds: seconds.round());
    });
  }

  void _selectTrack(int index) {
    setState(() {
      _currentIndex = index;
      _position = Duration.zero;
      _isPlaying = true;
    });
    _syncPlaybackTimer();
  }

  void _playPrevious() {
    setState(() {
      _currentIndex =
          (_currentIndex - 1 + demoTracks.length) % demoTracks.length;
      _position = Duration.zero;
      _isPlaying = true;
    });
    _syncPlaybackTimer();
  }

  void _playNext() {
    setState(() {
      _advanceTrack();
      _isPlaying = true;
    });
    _syncPlaybackTimer();
  }

  void _advanceTrack() {
    if (_isShuffleEnabled) {
      _currentIndex = (_currentIndex + 2) % demoTracks.length;
    } else {
      _currentIndex = (_currentIndex + 1) % demoTracks.length;
    }
    _position = Duration.zero;
  }

  void _toggleShuffle() {
    setState(() {
      _isShuffleEnabled = !_isShuffleEnabled;
    });
  }

  void _toggleRepeat() {
    setState(() {
      _isRepeatEnabled = !_isRepeatEnabled;
    });
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final Track track = _currentTrack;
    final double progressMax = track.duration.inSeconds.toDouble();
    final double progressValue = _position.inSeconds
        .clamp(0, track.duration.inSeconds)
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
                isPlaying: _isPlaying,
                isShuffleEnabled: _isShuffleEnabled,
                isRepeatEnabled: _isRepeatEnabled,
                position: _position,
                onPlayPause: _togglePlayback,
                onPrevious: _playPrevious,
                onNext: _playNext,
                onShuffle: _toggleShuffle,
                onRepeat: _toggleRepeat,
                progressValue: progressValue,
                progressMax: progressMax,
                onSeek: _seekTo,
              );
              final Widget queuePanel = _QueueCard(
                currentIndex: _currentIndex,
                onSelectTrack: _selectTrack,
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
  }
}

class _NowPlayingCard extends StatelessWidget {
  const _NowPlayingCard({
    required this.track,
    required this.theme,
    required this.isPlaying,
    required this.isShuffleEnabled,
    required this.isRepeatEnabled,
    required this.position,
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
  final bool isPlaying;
  final bool isShuffleEnabled;
  final bool isRepeatEnabled;
  final Duration position;
  final VoidCallback onPlayPause;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onShuffle;
  final VoidCallback onRepeat;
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
            'A local Flutter music player starter',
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
              onChanged: onSeek,
            ),
          ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Text(
                _formatDuration(position),
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: Colors.white60,
                ),
              ),
              Text(
                _formatDuration(track.duration),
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
                isActive: isShuffleEnabled,
                onTap: onShuffle,
                tooltip: 'Shuffle',
              ),
              const Spacer(),
              _RoundButton(
                icon: Icons.skip_previous_rounded,
                onPressed: onPrevious,
                tooltip: 'Previous',
              ),
              const SizedBox(width: 16),
              _RoundButton(
                icon: isPlaying
                    ? Icons.pause_rounded
                    : Icons.play_arrow_rounded,
                onPressed: onPlayPause,
                tooltip: isPlaying ? 'Pause' : 'Play',
                isPrimary: true,
              ),
              const SizedBox(width: 16),
              _RoundButton(
                icon: Icons.skip_next_rounded,
                onPressed: onNext,
                tooltip: 'Next',
              ),
              const Spacer(),
              _ControlChip(
                icon: Icons.repeat_rounded,
                isActive: isRepeatEnabled,
                onTap: onRepeat,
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
  const _QueueCard({required this.currentIndex, required this.onSelectTrack});

  final int currentIndex;
  final ValueChanged<int> onSelectTrack;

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
            'Sample track data you can swap for real files later.',
            style: theme.textTheme.bodyLarge?.copyWith(color: Colors.white70),
          ),
          const SizedBox(height: 20),
          for (int index = 0; index < demoTracks.length; index++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _TrackTile(
                track: demoTracks[index],
                index: index,
                isActive: index == currentIndex,
                onTap: () => onSelectTrack(index),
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
              _formatDuration(track.duration),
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
  final VoidCallback onPressed;
  final String tooltip;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: isPrimary ? const Color(0xFFFF8C42) : const Color(0xFF112238),
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onPressed,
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
  final VoidCallback onTap;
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
          onTap: onTap,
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
