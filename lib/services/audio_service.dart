import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';
import 'package:path/path.dart' as p;

class AudioService {
  static final AudioService _instance = AudioService._internal();
  factory AudioService() => _instance;
  AudioService._internal();

  final AudioRecorder _recorder = AudioRecorder();
  bool _isRecording = false;
  DateTime? _recordingStart;
  String? _currentPath;

  bool get isRecording => _isRecording;

  int get elapsedSeconds {
    if (_recordingStart == null) return 0;
    return DateTime.now().difference(_recordingStart!).inSeconds;
  }

  /// record ^6.0.0 API — hasPermission() with no args checks + requests.
  Future<bool> hasPermission() async {
    return await _recorder.hasPermission();
  }

  Future<String> startRecording() async {
    if (_isRecording) await stopRecording();

    final dir = await getApplicationDocumentsDirectory();
    final audioDir = p.join(dir.path, 'recordings');

    // Create recordings directory if it doesn't exist
    final recDir = Directory(audioDir);
    if (!recDir.existsSync()) {
      await recDir.create(recursive: true);
    }

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    _currentPath = p.join(audioDir, 'recording_$timestamp.wav');

    await _recorder.start(
      const RecordConfig(
        encoder: AudioEncoder.wav,
        sampleRate: 16000, // Whisper expects 16kHz mono
        numChannels: 1,
        bitRate: 256000,
      ),
      path: _currentPath!,
    );

    _isRecording = true;
    _recordingStart = DateTime.now();
    debugPrint('[Audio] Started: $_currentPath');
    return _currentPath!;
  }

  /// Stops recording and returns (filePath, durationSeconds).
  Future<(String, int)> stopRecording() async {
    if (!_isRecording) {
      throw Exception('Not currently recording');
    }

    final path = await _recorder.stop();
    final duration = elapsedSeconds;

    _isRecording = false;
    _recordingStart = null;

    final finalPath = path ?? _currentPath ?? '';
    debugPrint('[Audio] Stopped: $finalPath (${duration}s)');
    return (finalPath, duration);
  }

  Future<void> cancelRecording() async {
    if (_isRecording) {
      await _recorder.cancel();
      _isRecording = false;
      _recordingStart = null;
    }
  }

  Stream<RecordState> get stateStream => _recorder.onStateChanged();

  void dispose() {
    _recorder.dispose();
  }
}
