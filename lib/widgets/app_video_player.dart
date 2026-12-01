import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../config/theme.dart';

/// مشغل فيديو مخصص متكامل واحترافي داخل التطبيق
/// يحتوي على جميع الأدوات: تشغيل/إيقاف، تقديم/تأخير 10 ثوانٍ، شريط تقدم قابل للسحب،
/// مؤقت رقمي، كتم الصوت، التحكم في السرعة، وضع ملء الشاشة، وإعادة التشغيل.
class AppVideoPlayer extends StatefulWidget {
  final String videoUrl;
  final String? title;
  final String? chefName;
  final bool autoPlay;
  final VoidCallback? onClose;

  const AppVideoPlayer({
    super.key,
    required this.videoUrl,
    this.title,
    this.chefName,
    this.autoPlay = true,
    this.onClose,
  });

  @override
  State<AppVideoPlayer> createState() => _AppVideoPlayerState();
}

class _AppVideoPlayerState extends State<AppVideoPlayer> {
  VideoPlayerController? _controller;
  bool _isInitialized = false;
  bool _hasError = false;
  String _errorMessage = '';
  bool _showControls = true;
  Timer? _hideControlsTimer;
  double _playbackSpeed = 1.0;
  bool _isMuted = false;
  double _volumeBeforeMute = 1.0;
  bool _isFullscreen = false;

  static const List<double> _availableSpeeds = [0.5, 0.75, 1.0, 1.25, 1.5, 2.0];

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    setState(() {
      _hasError = false;
      _isInitialized = false;
      _errorMessage = '';
    });

    try {
      final url = widget.videoUrl.trim();
      final uri = Uri.tryParse(url);

      if (kIsWeb || (uri != null && uri.hasScheme && uri.scheme != 'file')) {
        _controller = VideoPlayerController.networkUrl(uri ?? Uri.parse(url));
      } else {
        _controller = VideoPlayerController.file(File(url));
      }

      await _controller!.initialize();

      if (!mounted) return;

      _controller!.addListener(_playerListener);

      if (widget.autoPlay) {
        await _controller!.play();
      }

      setState(() {
        _isInitialized = true;
      });

      _startHideControlsTimer();
    } catch (e) {
      if (mounted) {
        setState(() {
          _hasError = true;
          _errorMessage = 'تعذر تحميل الفيديو: $e';
        });
      }
    }
  }

  void _playerListener() {
    if (mounted) setState(() {});
  }

  void _startHideControlsTimer() {
    _hideControlsTimer?.cancel();
    _hideControlsTimer = Timer(const Duration(seconds: 4), () {
      if (mounted && (_controller?.value.isPlaying ?? false)) {
        setState(() => _showControls = false);
      }
    });
  }

  void _toggleControls() {
    setState(() {
      _showControls = !_showControls;
    });
    if (_showControls) {
      _startHideControlsTimer();
    } else {
      _hideControlsTimer?.cancel();
    }
  }

  void _togglePlayPause() {
    if (_controller == null) return;
    if (_controller!.value.isPlaying) {
      _controller!.pause();
      _hideControlsTimer?.cancel();
      setState(() => _showControls = true);
    } else {
      if (_controller!.value.position >= _controller!.value.duration) {
        _controller!.seekTo(Duration.zero);
      }
      _controller!.play();
      _startHideControlsTimer();
    }
  }

  void _seekRelative(int seconds) {
    if (_controller == null || !_isInitialized) return;
    final current = _controller!.value.position;
    final target = current + Duration(seconds: seconds);
    final clamped = target < Duration.zero
        ? Duration.zero
        : (target > _controller!.value.duration
            ? _controller!.value.duration
            : target);
    _controller!.seekTo(clamped);
    _startHideControlsTimer();
  }

  void _toggleMute() {
    if (_controller == null) return;
    if (_isMuted) {
      _controller!.setVolume(_volumeBeforeMute > 0 ? _volumeBeforeMute : 1.0);
      setState(() => _isMuted = false);
    } else {
      _volumeBeforeMute = _controller!.value.volume;
      _controller!.setVolume(0.0);
      setState(() => _isMuted = true);
    }
  }

  void _changeSpeed(double speed) {
    if (_controller == null) return;
    _controller!.setPlaybackSpeed(speed);
    setState(() => _playbackSpeed = speed);
  }

  void _toggleFullscreen() {
    setState(() => _isFullscreen = !_isFullscreen);
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final seconds = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    if (d.inHours > 0) {
      return '${d.inHours}:$minutes:$seconds';
    }
    return '$minutes:$seconds';
  }

  @override
  void dispose() {
    _hideControlsTimer?.cancel();
    _controller?.removeListener(_playerListener);
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final videoAspect = (_controller != null && _controller!.value.isInitialized)
        ? _controller!.value.aspectRatio
        : (16 / 9);

    final content = AspectRatio(
      aspectRatio: videoAspect > 0 ? videoAspect : (16 / 9),
      child: Container(
        color: Colors.black,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Video Layer
            if (_isInitialized && _controller != null)
              GestureDetector(
                onTap: _toggleControls,
                child: VideoPlayer(_controller!),
              ),

            // Loading state
            if (!_isInitialized && !_hasError)
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(
                      color: AppTheme.primaryOrange,
                      strokeWidth: 3,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'جاري تهيئة مشغل الفيديو...',
                      style: AppTheme.cairo(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),

            // Error state
            if (_hasError)
              Center(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.error_outline_rounded,
                          color: AppTheme.error, size: 48),
                      const SizedBox(height: 10),
                      Text(
                        'تعذر تشغيل الفيديو',
                        style: AppTheme.cairo(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _errorMessage,
                        maxLines: 2,
                        textAlign: TextAlign.center,
                        style: AppTheme.cairo(
                          color: Colors.white60,
                          fontSize: 11.5,
                        ),
                      ),
                      const SizedBox(height: 14),
                      ElevatedButton.icon(
                        onPressed: _initializePlayer,
                        icon: const Icon(Icons.refresh_rounded, size: 18),
                        label: Text('إعادة المحاولة',
                            style: AppTheme.cairo(fontWeight: FontWeight.w700)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppTheme.primaryOrange,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

            // Controls Overlay
            if (_isInitialized && _showControls)
              _buildControlsOverlay(),
          ],
        ),
      ),
    );

    if (_isFullscreen) {
      return Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(
          children: [
            Center(child: content),
            Positioned(
              top: 16,
              left: 16,
              child: IconButton(
                icon: const Icon(Icons.fullscreen_exit_rounded,
                    color: Colors.white, size: 28),
                onPressed: _toggleFullscreen,
              ),
            ),
          ],
        ),
      );
    }

    return content;
  }

  Widget _buildControlsOverlay() {
    final value = _controller!.value;
    final isEnded = value.position >= value.duration && value.duration > Duration.zero;

    return GestureDetector(
      onTap: _startHideControlsTimer,
      behavior: HitTestBehavior.opaque,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withValues(alpha: 0.7),
              Colors.transparent,
              Colors.black.withValues(alpha: 0.8),
            ],
            stops: const [0.0, 0.5, 1.0],
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            // Top Bar: Title & Close
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              child: Row(
                children: [
                  if (widget.title != null)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            widget.title!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTheme.cairo(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (widget.chefName != null)
                            Text(
                              widget.chefName!,
                              style: AppTheme.cairo(
                                color: Colors.white70,
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),
                  const Spacer(),
                  _buildSpeedMenu(),
                  IconButton(
                    icon: Icon(
                      _isMuted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                    onPressed: _toggleMute,
                  ),
                  if (widget.onClose != null)
                    IconButton(
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                      onPressed: widget.onClose,
                    ),
                ],
              ),
            ),

            // Center Play / Rewind / Fast Forward
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(Icons.replay_10_rounded,
                      color: Colors.white, size: 34),
                  tooltip: 'تأخير 10 ثوانٍ',
                  onPressed: () => _seekRelative(-10),
                ),
                const SizedBox(width: 24),
                GestureDetector(
                  onTap: _togglePlayPause,
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryOrange.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppTheme.primaryOrange.withValues(alpha: 0.4),
                          blurRadius: 16,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Icon(
                      isEnded
                          ? Icons.replay_rounded
                          : (value.isPlaying
                              ? Icons.pause_rounded
                              : Icons.play_arrow_rounded),
                      color: Colors.white,
                      size: 38,
                    ),
                  ),
                ),
                const SizedBox(width: 24),
                IconButton(
                  icon: const Icon(Icons.forward_10_rounded,
                      color: Colors.white, size: 34),
                  tooltip: 'تقديم 10 ثوانٍ',
                  onPressed: () => _seekRelative(10),
                ),
              ],
            ),

            // Bottom Bar: Progress bar + timestamps + fullscreen
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Progress Bar
                  SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3.5,
                      thumbShape: const RoundSliderThumbShape(
                          enabledThumbRadius: 6.5),
                      overlayShape:
                          const RoundSliderOverlayShape(overlayRadius: 14),
                      activeTrackColor: AppTheme.primaryOrange,
                      inactiveTrackColor: Colors.white24,
                      thumbColor: AppTheme.primaryOrange,
                    ),
                    child: Slider(
                      value: value.position.inMilliseconds
                          .clamp(0, value.duration.inMilliseconds)
                          .toDouble(),
                      max: value.duration.inMilliseconds.toDouble() > 0
                          ? value.duration.inMilliseconds.toDouble()
                          : 1.0,
                      onChanged: (pos) {
                        _controller!.seekTo(Duration(milliseconds: pos.toInt()));
                      },
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${_formatDuration(value.position)} / ${_formatDuration(value.duration)}',
                        style: AppTheme.cairo(
                          color: Colors.white70,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(),
                        icon: Icon(
                          _isFullscreen
                              ? Icons.fullscreen_exit_rounded
                              : Icons.fullscreen_rounded,
                          color: Colors.white,
                          size: 22,
                        ),
                        onPressed: _toggleFullscreen,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSpeedMenu() {
    return PopupMenuButton<double>(
      tooltip: 'سرعة التشغيل',
      color: const Color(0xFF231A16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      initialValue: _playbackSpeed,
      onSelected: _changeSpeed,
      itemBuilder: (context) => _availableSpeeds
          .map(
            (s) => PopupMenuItem<double>(
              value: s,
              child: Row(
                children: [
                  if (_playbackSpeed == s)
                    const Icon(Icons.check_rounded,
                        color: AppTheme.primaryOrange, size: 16)
                  else
                    const SizedBox(width: 16),
                  const SizedBox(width: 8),
                  Text(
                    '${s}x',
                    style: AppTheme.cairo(
                      color: _playbackSpeed == s
                          ? AppTheme.primaryOrange
                          : Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '${_playbackSpeed}x',
          style: AppTheme.cairo(
            color: Colors.white,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}
