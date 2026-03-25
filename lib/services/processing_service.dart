import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Sends recorded audio to the local Mac server for processing.
/// Server runs Whisper (STT) + Ollama (LLM) and returns structured JSON.
///
/// On Android emulator:  use 10.0.2.2 (routes to host Mac's localhost)
/// On physical device:   use your Mac's LAN IP (e.g. 192.168.1.x)
///                       Run `ipconfig getifaddr en0` on your Mac to find it.
class ProcessingService {
  static final ProcessingService _instance = ProcessingService._internal();
  factory ProcessingService() => _instance;
  ProcessingService._internal();

  // ── Server config ──────────────────────────────────────────────────────────
  // 10.0.2.2 is the Android emulator's alias for the host machine's localhost.
  // Change to your Mac's LAN IP when testing on a physical device.
  static const String _emulatorHost = '10.0.2.2';
  static const String _port = '8000';

  // Override this at runtime for physical device testing
  static String? customHost;

  String get _baseUrl {
    final host = customHost ?? _emulatorHost;
    return 'http://$host:$_port';
  }

  // ── Health check ───────────────────────────────────────────────────────────

  Future<bool> isServerReachable() async {
    try {
      final resp = await http
          .get(Uri.parse('$_baseUrl/health'))
          .timeout(const Duration(seconds: 5));
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ── Main processing call ───────────────────────────────────────────────────

  /// Sends the WAV file to the server.
  /// Returns structured note map: title, category, body, action_items, tags, raw_transcript.
  Future<Map<String, dynamic>> processAudio(String audioPath) async {
    final file = File(audioPath);
    if (!file.existsSync()) {
      throw Exception('Audio file not found: $audioPath');
    }

    debugPrint(
        '[Processing] Sending ${file.lengthSync()} bytes to $_baseUrl/process');

    try {
      final request = http.MultipartRequest(
        'POST',
        Uri.parse('$_baseUrl/process'),
      );

      request.files.add(
        await http.MultipartFile.fromPath(
          'audio',
          audioPath,
          filename: 'recording.wav',
        ),
      );

      final streamed = await request.send().timeout(
            const Duration(seconds: 120), // allow up to 2 min for large files
          );
      final response = await http.Response.fromStream(streamed);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        debugPrint('[Processing] Success: ${data['title']}');
        return data;
      } else {
        throw Exception(
            'Server error ${response.statusCode}: ${response.body}');
      }
    } on SocketException {
      throw Exception(
        'Cannot reach server at $_baseUrl.\n'
        'Make sure the server is running on your Mac:\n'
        '  python server.py',
      );
    } on HttpException catch (e) {
      throw Exception('HTTP error: $e');
    }
  }

  // ── Transcribe only (optional) ─────────────────────────────────────────────

  Future<String> transcribeOnly(String audioPath) async {
    final request = http.MultipartRequest(
      'POST',
      Uri.parse('$_baseUrl/transcribe'),
    );
    request.files.add(
      await http.MultipartFile.fromPath('audio', audioPath),
    );
    final streamed = await request.send().timeout(const Duration(seconds: 60));
    final response = await http.Response.fromStream(streamed);
    if (response.statusCode == 200) {
      return jsonDecode(response.body)['transcript'] as String? ?? '';
    }
    throw Exception('Transcribe failed: ${response.statusCode}');
  }
}
