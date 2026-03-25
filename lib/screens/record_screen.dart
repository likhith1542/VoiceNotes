import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:uuid/uuid.dart';
import '../models/note_model.dart';
import '../services/audio_service.dart';
import '../services/processing_service.dart';
import '../services/database_service.dart';
import '../utils/theme.dart';
import 'note_detail_screen.dart';

enum RecordState { idle, recording, processing, done, error }

class RecordScreen extends StatefulWidget {
  const RecordScreen({super.key});

  @override
  State<RecordScreen> createState() => _RecordScreenState();
}

class _RecordScreenState extends State<RecordScreen>
    with TickerProviderStateMixin {
  final _audio = AudioService();
  final _processor = ProcessingService();
  final _db = DatabaseService();

  RecordState _state = RecordState.idle;
  String _statusMessage = '';
  String? _errorMessage;
  int _duration = 0;
  Timer? _timer;
  bool _serverReachable = false;

  late AnimationController _pulseController;
  late AnimationController _waveController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..repeat(reverse: true);
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat(reverse: true);
    _checkServer();
  }

  Future<void> _checkServer() async {
    final ok = await _processor.isServerReachable();
    if (mounted) setState(() => _serverReachable = ok);
  }

  Future<void> _startRecording() async {
    if (!_serverReachable) {
      setState(() {
        _state = RecordState.error;
        _errorMessage =
            'Server not reachable.\nMake sure server.py is running on your Mac.';
      });
      return;
    }

    final hasPermission = await _audio.hasPermission();
    if (!hasPermission) {
      setState(() {
        _state = RecordState.error;
        _errorMessage = 'Microphone permission denied';
      });
      return;
    }

    try {
      await _audio.startRecording();
      setState(() {
        _state = RecordState.recording;
        _duration = 0;
      });
      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => setState(() => _duration++),
      );
    } catch (e) {
      setState(() {
        _state = RecordState.error;
        _errorMessage = 'Failed to start recording: $e';
      });
    }
  }

  Future<void> _stopAndProcess() async {
    _timer?.cancel();

    try {
      final (audioPath, durationSeconds) = await _audio.stopRecording();

      setState(() {
        _state = RecordState.processing;
        _statusMessage = 'Sending to server...';
      });

      final structured = await _processor.processAudio(audioPath);

      setState(() => _statusMessage = 'Saving note...');

      final note = NoteModel(
        id: const Uuid().v4(),
        createdAt: DateTime.now(),
        durationSeconds: durationSeconds,
        rawTranscript: structured['raw_transcript'] as String? ?? '',
        title: structured['title'] as String? ?? 'Voice Note',
        category: NoteCategoryExtension.fromString(
          structured['category'] as String? ?? 'general',
        ),
        body: structured['body'] as String? ?? '',
        actionItems: List<String>.from(structured['action_items'] ?? []),
        tags: List<String>.from(structured['tags'] ?? []),
        audioPath: audioPath,
      );

      await _db.insertNote(note);
      setState(() => _state = RecordState.done);
      await Future.delayed(const Duration(milliseconds: 400));

      if (mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => NoteDetailScreen(note: note)),
        );
      }
    } catch (e) {
      setState(() {
        _state = RecordState.error;
        _errorMessage = e.toString().replaceAll('Exception: ', '');
      });
    }
  }

  void _cancel() {
    _timer?.cancel();
    _audio.cancelRecording();
    Navigator.pop(context);
  }

  String _formatDuration(int s) =>
      '${(s ~/ 60).toString().padLeft(2, '0')}:${(s % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.bg,
      body: SafeArea(
        child: Column(
          children: [_buildTopBar(), Expanded(child: _buildContent())],
        ),
      ),
    );
  }

  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Row(
        children: [
          GestureDetector(
            onTap: _cancel,
            child: const Icon(Icons.close, color: AppTheme.textSecondary),
          ),
          const Spacer(),
          _buildStateLabel(),
          const Spacer(),
          // Server status dot
          Row(
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: _serverReachable
                      ? const Color(0xFF47E8A0)
                      : AppTheme.recording,
                ),
              ),
              const SizedBox(width: 5),
              Text(
                _serverReachable ? 'SERVER' : 'OFFLINE',
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      fontSize: 10,
                      color: _serverReachable
                          ? const Color(0xFF47E8A0)
                          : AppTheme.recording,
                    ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStateLabel() {
    final labels = {
      RecordState.idle: 'NEW NOTE',
      RecordState.recording: 'RECORDING',
      RecordState.processing: 'PROCESSING',
      RecordState.done: 'DONE',
      RecordState.error: 'ERROR',
    };
    return Text(
      labels[_state] ?? '',
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: _state == RecordState.recording
                ? AppTheme.recording
                : AppTheme.textMuted,
            letterSpacing: 2,
          ),
    );
  }

  Widget _buildContent() {
    switch (_state) {
      case RecordState.idle:
        return _buildIdle();
      case RecordState.recording:
        return _buildRecording();
      case RecordState.processing:
        return _buildProcessing();
      case RecordState.error:
        return _buildError();
      case RecordState.done:
        return _buildDone();
    }
  }

  Widget _buildIdle() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          GestureDetector(
            onTap: _startRecording,
            child: Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: AppTheme.accent.withOpacity(0.1),
                shape: BoxShape.circle,
                border: Border.all(
                    color: AppTheme.accent.withOpacity(0.4), width: 2),
              ),
              child: const Icon(Icons.mic, color: AppTheme.accent, size: 52),
            ),
          ).animate().scale(
                begin: const Offset(0.9, 0.9),
                curve: Curves.elasticOut,
                duration: 600.ms,
              ),
          const SizedBox(height: 32),
          Text(
            'Tap to start recording',
            style: Theme.of(context)
                .textTheme
                .bodyLarge
                ?.copyWith(color: AppTheme.textSecondary),
          ).animate().fadeIn(delay: 200.ms),
          const SizedBox(height: 8),
          Text(
            _serverReachable
                ? 'Server ready — audio processed on your Mac'
                : 'Start server.py on your Mac first',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: _serverReachable
                      ? AppTheme.textMuted
                      : AppTheme.recording,
                ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 300.ms),
          const SizedBox(height: 16),
          TextButton.icon(
            onPressed: _checkServer,
            icon:
                const Icon(Icons.refresh, size: 14, color: AppTheme.textMuted),
            label: Text(
              'Check server',
              style: Theme.of(context)
                  .textTheme
                  .bodyMedium
                  ?.copyWith(color: AppTheme.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecording() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          _formatDuration(_duration),
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
                color: AppTheme.recording,
                fontSize: 52,
                fontWeight: FontWeight.w700,
              ),
        ).animate().fadeIn(),
        const SizedBox(height: 12),
        AnimatedBuilder(
          animation: _pulseController,
          builder: (_, __) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppTheme.recording.withOpacity(
                    0.4 + 0.6 * _pulseController.value,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'Listening...',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppTheme.recording,
                    ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 64),
        AnimatedBuilder(
          animation: _waveController,
          builder: (_, __) => _buildWaveform(),
        ),
        const SizedBox(height: 64),
        GestureDetector(
          onTap: _stopAndProcess,
          child: Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppTheme.recording,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: AppTheme.recording.withOpacity(0.4),
                  blurRadius: 24,
                  spreadRadius: 4,
                ),
              ],
            ),
            child:
                const Icon(Icons.stop_rounded, color: Colors.white, size: 34),
          ),
        ).animate().scale(curve: Curves.elasticOut, duration: 500.ms),
        const SizedBox(height: 16),
        Text(
          'Tap to stop',
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(color: AppTheme.textMuted),
        ),
      ],
    );
  }

  Widget _buildWaveform() {
    return SizedBox(
      height: 60,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(24, (i) {
          final t = _waveController.value;
          final h = 8.0 +
              32.0 *
                  (0.5 +
                      0.5 *
                          (i % 3 == 0
                              ? t
                              : i % 3 == 1
                                  ? 1 - t
                                  : (t * 2) % 1));
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Container(
              width: 3,
              height: h,
              decoration: BoxDecoration(
                color: AppTheme.recording.withOpacity(0.3 + 0.7 * (h / 40)),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildProcessing() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 48,
            height: 48,
            child: CircularProgressIndicator(
              color: AppTheme.accent,
              strokeWidth: 2,
            ),
          ),
          const SizedBox(height: 32),
          Text(
            _statusMessage,
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: AppTheme.textSecondary),
          ).animate().fadeIn(),
          const SizedBox(height: 8),
          Text(
            'Whisper + LLM running on your Mac',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }

  Widget _buildDone() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppTheme.accent.withOpacity(0.1),
              shape: BoxShape.circle,
              border: Border.all(color: AppTheme.accent.withOpacity(0.4)),
            ),
            child: const Icon(Icons.check, color: AppTheme.accent, size: 36),
          ).animate().scale(curve: Curves.elasticOut),
          const SizedBox(height: 16),
          Text('Note saved!', style: Theme.of(context).textTheme.titleLarge)
              .animate()
              .fadeIn(delay: 100.ms),
        ],
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline,
                color: AppTheme.recording, size: 48),
            const SizedBox(height: 16),
            Text(
              _errorMessage ?? 'Something went wrong',
              textAlign: TextAlign.center,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: AppTheme.textSecondary),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: () => setState(() {
                _state = RecordState.idle;
                _errorMessage = null;
                _checkServer();
              }),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppTheme.accent,
                foregroundColor: AppTheme.bg,
              ),
              child: const Text('Try Again'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    _waveController.dispose();
    super.dispose();
  }
}
