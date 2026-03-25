import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../services/processing_service.dart';
import '../utils/theme.dart';
import 'home_screen.dart';

class SetupScreen extends StatefulWidget {
  const SetupScreen({super.key});

  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final _ipController = TextEditingController();
  bool _checking = false;
  bool? _reachable;
  String _hint = '';

  @override
  void initState() {
    super.initState();
    // Default to emulator host
    _ipController.text = '10.0.2.2';
    _checkDefault();
  }

  Future<void> _checkDefault() async {
    final ok = await ProcessingService().isServerReachable();
    if (mounted) setState(() => _reachable = ok);
  }

  Future<void> _checkServer() async {
    setState(() {
      _checking = true;
      _reachable = null;
      _hint = '';
    });

    final ip = _ipController.text.trim();
    if (ip.isNotEmpty) {
      ProcessingService.customHost = ip == '10.0.2.2' ? null : ip;
    }

    final ok = await ProcessingService().isServerReachable();
    setState(() {
      _checking = false;
      _reachable = ok;
      _hint = ok
          ? 'Connected! Server is running.'
          : 'Could not reach server. Check IP and make sure server.py is running.';
    });
  }

  void _proceed() {
    final ip = _ipController.text.trim();
    if (ip.isNotEmpty && ip != '10.0.2.2') {
      ProcessingService.customHost = ip;
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const HomeScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 24),
              _buildHeader(),
              const SizedBox(height: 40),
              _buildServerSection(),
              const SizedBox(height: 32),
              _buildInstructions(),
              const SizedBox(height: 40),
              _buildButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: AppTheme.accent.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppTheme.accent.withOpacity(0.3)),
          ),
          child: const Icon(Icons.mic, color: AppTheme.accent, size: 24),
        ).animate().fadeIn(duration: 600.ms),
        const SizedBox(height: 20),
        Text('VoiceNotes', style: Theme.of(context).textTheme.displayLarge)
            .animate()
            .fadeIn(delay: 100.ms),
        const SizedBox(height: 8),
        Text(
          'Whisper STT + LLM structuring\nrunning on your Mac.',
          style: Theme.of(context).textTheme.bodyMedium,
        ).animate().fadeIn(delay: 200.ms),
      ],
    );
  }

  Widget _buildServerSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('SERVER ADDRESS', style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _ipController,
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(fontSize: 14),
                decoration: InputDecoration(
                  hintText: '10.0.2.2  or  192.168.x.x',
                  suffixText: ':8000',
                  suffixStyle: TextStyle(
                      color: AppTheme.textMuted, fontFamily: 'IBM Plex Mono'),
                ),
                keyboardType: TextInputType.url,
              ),
            ),
            const SizedBox(width: 12),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _checking ? null : _checkServer,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.surfaceElevated,
                  foregroundColor: AppTheme.textPrimary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8)),
                ),
                child: _checking
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: AppTheme.accent),
                      )
                    : const Text('Test'),
              ),
            ),
          ],
        ),
        if (_hint.isNotEmpty) ...[
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(
                _reachable == true ? Icons.check_circle : Icons.error_outline,
                size: 14,
                color: _reachable == true
                    ? const Color(0xFF47E8A0)
                    : AppTheme.recording,
              ),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  _hint,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: _reachable == true
                            ? const Color(0xFF47E8A0)
                            : AppTheme.recording,
                        fontSize: 12,
                      ),
                ),
              ),
            ],
          ),
        ],
      ],
    ).animate().fadeIn(delay: 300.ms);
  }

  Widget _buildInstructions() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('HOW TO START THE SERVER',
              style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 12),
          _step('1', 'cd voicenotes_server'),
          _step('2', 'pip install -r requirements.txt'),
          _step('3', 'ollama pull gemma3:4b'),
          _step('4', 'python server.py'),
          const SizedBox(height: 12),
          Text(
            'Android emulator → use 10.0.2.2\n'
            'Physical device → run: ipconfig getifaddr en0',
            style: Theme.of(context)
                .textTheme
                .bodyMedium
                ?.copyWith(color: AppTheme.textMuted, fontSize: 11),
          ),
        ],
      ),
    ).animate().fadeIn(delay: 400.ms);
  }

  Widget _step(String n, String cmd) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: AppTheme.accent.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                n,
                style: const TextStyle(
                  fontFamily: 'IBM Plex Mono',
                  fontSize: 10,
                  color: AppTheme.accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              cmd,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontFamily: 'monospace',
                    color: AppTheme.textPrimary,
                    fontSize: 12,
                  ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildButton() {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: _proceed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppTheme.accent,
          foregroundColor: AppTheme.bg,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        ),
        child: const Text(
          'Open App →',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
    ).animate().fadeIn(delay: 500.ms);
  }

  @override
  void dispose() {
    _ipController.dispose();
    super.dispose();
  }
}
