import 'dart:async';
import 'dart:typed_data';
import 'dart:ui';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../models/first_aid_data.dart';
import '../services/gemini_api_service.dart';
import '../services/gemini_config_service.dart';
import '../services/gemini_live_service.dart';
import '../services/live_audio_bridge.dart';
import '../services/platform_bridge.dart';
import '../theme/app_theme.dart';
import '../widgets/app_feedback.dart';
import '../widgets/gemini_settings_sheet.dart';
import '../widgets/live_camera_view.dart';
import '../widgets/organic_waves.dart';
import 'triage_result_screen.dart';

class LiveAiCallScreen extends StatefulWidget {
  const LiveAiCallScreen({super.key});

  @override
  State<LiveAiCallScreen> createState() => _LiveAiCallScreenState();
}

class _LiveAiCallScreenState extends State<LiveAiCallScreen> {
  final GlobalKey<LiveCameraViewState> _cameraKey =
      GlobalKey<LiveCameraViewState>();
  final TextEditingController _promptController = TextEditingController();
  final GeminiLiveService _liveService = GeminiLiveService();
  final LiveAudioBridge _audioBridge = LiveAudioBridge();

  StreamSubscription<GeminiLiveSnapshot>? _stateSub;
  StreamSubscription<Uint8List>? _audioOutSub;
  StreamSubscription<void>? _interruptSub;

  late GeminiLiveSnapshot _snapshot;
  bool _isMuted = false;
  bool _isFrontCamera = false;
  bool _isEndingCall = false;
  bool _isCapturingFrame = false;
  bool _isSheetExpanded = false;
  int _elapsedSeconds = 0;
  Timer? _timer;
  Timer? _frameTimer;
  Uint8List? _latestFrameBytes;
  String? _latestFramePath;

  @override
  void initState() {
    super.initState();
    _snapshot = _liveService.currentSnapshot;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _elapsedSeconds++;
      });
    });

    _initLiveSession();
  }

  Future<void> _initLiveSession() async {
    await _stateSub?.cancel();
    await _audioOutSub?.cancel();
    await _interruptSub?.cancel();

    _stateSub = _liveService.stateStream.listen((snap) {
      if (!mounted) return;
      final becameConnected =
          _snapshot.connectionState != GeminiLiveConnectionState.connected &&
          snap.connectionState == GeminiLiveConnectionState.connected;
      setState(() => _snapshot = snap);
      if (becameConnected) {
        _captureAndStreamFrame();
      }
    });

    _audioOutSub = _liveService.audioOutputStream.listen((pcm24kBytes) {
      _audioBridge.playPcmChunk(pcm24kBytes);
    });

    _interruptSub = _liveService.interruptionStream.listen((_) {
      _audioBridge.clearPlayback();
    });

    if (!GeminiConfigService.instance.hasApiKey) {
      await _liveService.connect();
      return;
    }

    await _audioBridge.start(
      muted: _isMuted,
      onMicData: _liveService.sendAudioChunk,
    );
    await _liveService.connect();

    _frameTimer?.cancel();
    _frameTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      _captureAndStreamFrame();
    });
  }

  Future<void> _captureAndStreamFrame() async {
    if (!mounted ||
        _isEndingCall ||
        _isCapturingFrame ||
        !_liveService.isConnected) {
      return;
    }
    _isCapturingFrame = true;
    try {
      final file = await _cameraKey.currentState?.takePicture();
      if (file != null) {
        final rawBytes = await file.readAsBytes();
        if (rawBytes.isNotEmpty) {
          final bytes = await LiveAudioBridge.compressFrame(
            rawBytes,
            maxDim: 768,
            quality: 70,
          );
          final mimeType = GeminiApiService.detectImageMimeType(
            bytes,
            fallback: file.mimeType,
          );
          final previousPath = _latestFramePath;
          _latestFrameBytes = bytes;
          _latestFramePath = file.path;
          if (previousPath != null && previousPath != file.path) {
            unawaited(deleteLocalFileIfExists(previousPath));
          }
          _liveService.sendVideoFrame(bytes, mimeType: mimeType);
        } else {
          unawaited(deleteLocalFileIfExists(file.path));
        }
      }
    } catch (_) {
    } finally {
      _isCapturingFrame = false;
    }
  }

  bool _handedFrameToResult = false;

  @override
  void dispose() {
    _timer?.cancel();
    _frameTimer?.cancel();
    _stateSub?.cancel();
    _audioOutSub?.cancel();
    _interruptSub?.cancel();
    _promptController.dispose();
    _audioBridge.stop();
    _liveService.dispose();
    if (!_handedFrameToResult) {
      unawaited(deleteLocalFileIfExists(_latestFramePath));
    }
    super.dispose();
  }

  String _formatDuration(int totalSeconds) {
    final m = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final s = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  void _toggleMute() {
    final nextMuted = !_isMuted;
    setState(() => _isMuted = nextMuted);
    _audioBridge.setMuted(nextMuted);
    if (nextMuted) {
      _liveService.sendAudioStreamEnd();
    }
  }

  Future<void> _requestNextGuidance() async {
    if (_liveService.isConnected) {
      await _captureAndStreamFrame();
      _liveService.sendText(
        'Berikan satu langkah lanjutan yang paling penting sesuai kondisi saat ini.',
      );
      return;
    }
    await _initLiveSession();
  }

  Future<void> _sendQuickText() async {
    final text = _promptController.text.trim();
    if (text.isEmpty) return;
    _promptController.clear();
    if (_liveService.isConnected) {
      await _captureAndStreamFrame();
      _liveService.sendText(text);
    } else {
      if (!mounted) return;
      showAppSnackBar(
        context,
        'Live belum terhubung. coba sambung ulang cek koneksi internet.',
        backgroundColor: AppColors.deepBlue,
      );
    }
  }

  Future<void> _endCallAndShowResult() async {
    if (_isEndingCall) return;
    setState(() => _isEndingCall = true);
    _timer?.cancel();
    _frameTimer?.cancel();

    final wasConnected =
        _snapshot.connectionState == GeminiLiveConnectionState.connected;
    final lastCaption = _snapshot.aiCaption.trim();

    if (_latestFrameBytes == null && !_isCapturingFrame) {
      try {
        final file = await _cameraKey.currentState?.takePicture();
        if (file != null) {
          final rawBytes = await file.readAsBytes();
          if (rawBytes.isNotEmpty) {
            _latestFrameBytes = await LiveAudioBridge.compressFrame(
              rawBytes,
              maxDim: 768,
              quality: 70,
            );
            _latestFramePath = file.path;
          } else {
            unawaited(deleteLocalFileIfExists(file.path));
          }
        }
      } catch (_) {}
    }

    final lastFrame = _latestFrameBytes;
    final lastFramePath = _latestFramePath;

    await _audioBridge.stop();
    await _liveService.disconnect();

    final history = List<String>.from(_liveService.transcriptHistory);
    if (wasConnected &&
        lastCaption.isNotEmpty &&
        !lastCaption.startsWith('Aku Bantu AI sudah terhubung') &&
        (history.isEmpty || !history.last.contains(lastCaption))) {
      history.add('AI: $lastCaption');
    }

    if (!GeminiApiService.instance.isConfigured ||
        (history.isEmpty && lastFrame == null)) {
      if (!mounted) return;
      Navigator.of(context).pop();
      showAppSnackBar(
        context,
        'Panggilan diakhiri. Belum ada percakapan AI untuk dirangkum.',
        backgroundColor: AppColors.deepBlue,
      );
      return;
    }

    try {
      final scenario = await GeminiApiService.instance.summarizeLiveCall(
        transcriptTurns: history,
        latestFrameBytes: lastFrame,
        capturedImagePath: lastFramePath,
      );
      if (!mounted) {
        await deleteLocalFileIfExists(lastFramePath);
        return;
      }
      _handedFrameToResult = true;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => TriageResultScreen(scenario: scenario),
        ),
      );
    } on GeminiApiException catch (e) {
      if (!mounted) return;
      setState(() => _isEndingCall = false);
      showAppSnackBar(
        context,
        'Gagal menyusun ringkasan: ${e.displayMessage}',
        backgroundColor: AppColors.emergencyRed,
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isEndingCall = false);
      showAppSnackBar(
        context,
        'Gagal menyusun ringkasan: $e',
        backgroundColor: AppColors.emergencyRed,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final topPadding = MediaQuery.of(context).padding.top;
    final bottomPadding = MediaQuery.of(context).padding.bottom;
    final isLiveConnected =
        _snapshot.connectionState == GeminiLiveConnectionState.connected;
    final isError =
        _snapshot.connectionState == GeminiLiveConnectionState.error;
    final detectedTriage = _snapshot.detectedTriage;
    final triageColor = detectedTriage?.accentColor ?? AppColors.cautionAmber;

    return Scaffold(
      backgroundColor: const Color(0xFF071929),
      body: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Kamera langsung full-screen (pandangan utama bebas halangan)
          LiveCameraView(
            key: _cameraKey,
            lensDirection: _isFrontCamera
                ? CameraLensDirection.front
                : CameraLensDirection.back,
            enableAudio: false,
            fallbackLabel: 'Menyalakan kamera panggilan AI...',
          ),

          // 2. Top Bar Ringkas
          Positioned(
            top: topPadding + 10,
            left: 16,
            right: 16,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    InkWell(
                      onTap: () => Navigator.of(context).pop(),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.44),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.28),
                          ),
                        ),
                        child: const Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white,
                          size: 18,
                        ),
                      ),
                    ),
                    Flexible(
                      child: Container(
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.46),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.30),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            SoundwaveVisualizer(
                              color: _isMuted
                                  ? Colors.white54
                                  : const Color(0xFF5EEAD4),
                              height: 16,
                              isActive: !_isMuted || _snapshot.isAiSpeaking,
                            ),
                            const SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                _isMuted
                                    ? 'MIKROFON BISU'
                                    : (_snapshot.connectionState ==
                                              GeminiLiveConnectionState
                                                  .reconnecting
                                          ? 'MENYAMBUNG ULANG...'
                                          : (isLiveConnected
                                                ? 'AI MENDENGARKAN...'
                                                : 'MENGHUBUNGKAN...')),
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.44),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        _formatDuration(_elapsedSeconds),
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    if (detectedTriage != null || isLiveConnected)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.44),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: triageColor.withValues(alpha: 0.75),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            PulsingDot(color: triageColor, size: 5.5),
                            const SizedBox(width: 6),
                            Text(
                              detectedTriage != null
                                  ? 'Kondisi: ${detectedTriage.shortLabel}'
                                  : 'Gemini Live Aktif',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (!GeminiConfigService.instance.hasApiKey || isError)
                      GestureDetector(
                        onTap: () => showGeminiSettingsSheet(context).then((_) {
                          if (mounted &&
                              GeminiConfigService.instance.hasApiKey) {
                            _initLiveSession();
                          }
                        }),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.deepBlue.withValues(alpha: 0.85),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: AppColors.softBlue),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.vpn_key_rounded,
                                size: 12.5,
                                color: Colors.white,
                              ),
                              SizedBox(width: 5),
                              Text(
                                'Atur API Key',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),

          // 3. Bottom Sheet Transparan & Collapsible (tidak menghalangi pandangan kamera)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                      bottom: Radius.circular(18),
                    ),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 240),
                        curve: Curves.easeOutCubic,
                        padding: EdgeInsets.fromLTRB(
                          14,
                          10,
                          14,
                          _isSheetExpanded ? 14 : 10,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF061E31)
                              .withValues(alpha: 0.62),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(24),
                            bottom: Radius.circular(18),
                          ),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.22),
                            width: 1.2,
                          ),
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header bar yang bisa diketuk untuk expand/collapse
                            InkWell(
                              onTap: () => setState(
                                () => _isSheetExpanded = !_isSheetExpanded,
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(5),
                                    decoration: BoxDecoration(
                                      color: AppColors.cyanBlue.withValues(
                                        alpha: 0.35,
                                      ),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.volume_up_rounded,
                                      color: AppColors.iceBlue,
                                      size: 14,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  const Expanded(
                                    child: Text(
                                      'Arahan Aku Bantu AI',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w800,
                                        color: AppColors.iceBlue,
                                      ),
                                    ),
                                  ),
                                  if (isError)
                                    TextButton(
                                      onPressed: _initLiveSession,
                                      style: TextButton.styleFrom(
                                        foregroundColor: AppColors.softBlue,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                        ),
                                        minimumSize: Size.zero,
                                        tapTargetSize:
                                            MaterialTapTargetSize.shrinkWrap,
                                      ),
                                      child: const Text(
                                        'Sambung Ulang',
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  Icon(
                                    _isSheetExpanded
                                        ? Icons.keyboard_arrow_down_rounded
                                        : Icons.keyboard_arrow_up_rounded,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              _snapshot.aiCaption,
                              maxLines: _isSheetExpanded ? 6 : 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 13.8,
                                fontWeight: FontWeight.w600,
                                color: AppColors.pureWhite,
                                height: 1.38,
                              ),
                            ),
                            if (_isSheetExpanded) ...[
                              if (_snapshot.userTranscript.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Text(
                                  'Anda: "${_snapshot.userTranscript}"',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontStyle: FontStyle.italic,
                                    color: AppColors.softBlue,
                                  ),
                                ),
                              ],
                              if (isLiveConnected) ...[
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: TextField(
                                        controller: _promptController,
                                        textInputAction: TextInputAction.send,
                                        onSubmitted: (_) => _sendQuickText(),
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Colors.white,
                                        ),
                                        decoration: InputDecoration(
                                          hintText:
                                              'Ketik pesan cepat ke AI...',
                                          hintStyle: TextStyle(
                                            fontSize: 12.5,
                                            color: Colors.white.withValues(
                                              alpha: 0.60,
                                            ),
                                          ),
                                          isDense: true,
                                          filled: true,
                                          fillColor: Colors.white.withValues(
                                            alpha: 0.14,
                                          ),
                                          contentPadding:
                                              const EdgeInsets.symmetric(
                                                horizontal: 12,
                                                vertical: 9,
                                              ),
                                          border: OutlineInputBorder(
                                            borderRadius: BorderRadius.circular(
                                              999,
                                            ),
                                            borderSide: BorderSide.none,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      onTap: _sendQuickText,
                                      borderRadius: BorderRadius.circular(999),
                                      child: Container(
                                        width: 34,
                                        height: 34,
                                        decoration: const BoxDecoration(
                                          color: AppColors.cyanBlue,
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.send_rounded,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    InkWell(
                                      onTap: _requestNextGuidance,
                                      borderRadius: BorderRadius.circular(999),
                                      child: Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(
                                            alpha: 0.18,
                                          ),
                                          shape: BoxShape.circle,
                                        ),
                                        child: const Icon(
                                          Icons.camera_enhance_rounded,
                                          color: Colors.white,
                                          size: 16,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                // Bottom Control Dock Ringkas
                Container(
                  width: double.infinity,
                  padding: EdgeInsets.fromLTRB(
                    16,
                    12,
                    16,
                    bottomPadding > 0 ? bottomPadding + 10 : 16,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        const Color(0xFF062C49).withValues(alpha: 0.88),
                        const Color(0xFF021A2D).withValues(alpha: 0.96),
                      ],
                    ),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(24),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      _CallControlButton(
                        icon: _isMuted
                            ? Icons.mic_off_rounded
                            : Icons.mic_rounded,
                        label: _isMuted ? 'Bisu' : 'Mute',
                        backgroundColor: _isMuted
                            ? Colors.white
                            : Colors.white.withValues(alpha: 0.16),
                        iconColor: _isMuted
                            ? AppColors.primaryText
                            : AppColors.pureWhite,
                        onTap: _toggleMute,
                      ),
                      _CallControlButton(
                        icon: Icons.flip_camera_ios_rounded,
                        label: 'Kamera',
                        backgroundColor: Colors.white.withValues(alpha: 0.16),
                        iconColor: AppColors.pureWhite,
                        onTap: () =>
                            setState(() => _isFrontCamera = !_isFrontCamera),
                      ),
                      _CallControlButton(
                        icon: _isEndingCall
                            ? Icons.hourglass_top_rounded
                            : Icons.close_rounded,
                        label: _isEndingCall ? 'Merangkum' : 'Akhiri',
                        size: 62,
                        iconSize: 28,
                        backgroundColor: AppColors.emergencyRed,
                        iconColor: AppColors.pureWhite,
                        glowColor: AppColors.emergencyRed,
                        onTap: _endCallAndShowResult,
                      ),
                      _CallControlButton(
                        icon: Icons.phone_in_talk_rounded,
                        label: '112',
                        backgroundColor: AppColors.emergencyRed.withValues(
                          alpha: 0.24,
                        ),
                        iconColor: const Color(0xFFFCA5A5),
                        borderColor: AppColors.emergencyRed.withValues(
                          alpha: 0.65,
                        ),
                        onTap: () => showEmergencyCallSheet(
                          context,
                          onBeforeDial: () async {
                            if (!_isMuted) {
                              _toggleMute();
                            }
                            await _audioBridge.clearPlayback();
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CallControlButton extends StatelessWidget {
  const _CallControlButton({
    required this.icon,
    required this.label,
    required this.backgroundColor,
    required this.iconColor,
    required this.onTap,
    this.size = 52,
    this.iconSize = 23,
    this.borderColor,
    this.glowColor,
  });

  final IconData icon;
  final String label;
  final Color backgroundColor;
  final Color iconColor;
  final VoidCallback onTap;
  final double size;
  final double iconSize;
  final Color? borderColor;
  final Color? glowColor;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: backgroundColor,
              shape: BoxShape.circle,
              border: borderColor != null
                  ? Border.all(color: borderColor!, width: 1.5)
                  : Border.all(
                      color: Colors.white.withValues(alpha: 0.22),
                      width: 1,
                    ),
              boxShadow: glowColor != null
                  ? [
                      BoxShadow(
                        color: glowColor!.withValues(alpha: 0.45),
                        blurRadius: 18,
                        offset: const Offset(0, 6),
                      ),
                    ]
                  : null,
            ),
            child: Icon(icon, color: iconColor, size: iconSize),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: Colors.white,
          ),
        ),
      ],
    );
  }
}
