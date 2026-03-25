import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';
import '../models/note_model.dart';
import '../services/database_service.dart';
import '../utils/theme.dart';

class NoteDetailScreen extends StatefulWidget {
  final NoteModel note;
  const NoteDetailScreen({super.key, required this.note});

  @override
  State<NoteDetailScreen> createState() => _NoteDetailScreenState();
}

class _NoteDetailScreenState extends State<NoteDetailScreen> {
  final _db = DatabaseService();
  late NoteModel _note;
  bool _showRaw = false;

  @override
  void initState() {
    super.initState();
    _note = widget.note;
  }

  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: AppTheme.surfaceElevated,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Text('Delete note?',
            style: Theme.of(context).textTheme.titleMedium),
        content: Text('This cannot be undone.',
            style: Theme.of(context).textTheme.bodyMedium),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel',
                style: TextStyle(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete',
                style: TextStyle(color: AppTheme.recording)),
          ),
        ],
      ),
    );
    if (confirm == true && mounted) {
      await _db.deleteNote(_note.id);
      Navigator.pop(context);
    }
  }

  void _share() {
    final text = '${_note.title}\n\n${_note.body}';
    Share.share(text, subject: _note.title);
  }

  void _copyToClipboard() {
    Clipboard.setData(ClipboardData(text: _note.body));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Copied to clipboard'),
        backgroundColor: AppTheme.surfaceElevated,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final color = AppTheme.categoryColor(_note.category.name);
    final date = DateFormat('MMM d, yyyy · h:mm a').format(_note.createdAt);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(color),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildMeta(date, color),
                    const SizedBox(height: 24),
                    _buildTitle(),
                    const SizedBox(height: 20),
                    if (_note.actionItems.isNotEmpty) ...[
                      _buildActionItems(),
                      const SizedBox(height: 20),
                    ],
                    _buildBody(),
                    const SizedBox(height: 20),
                    if (_note.tags.isNotEmpty) _buildTags(color),
                    const SizedBox(height: 24),
                    _buildToggleRaw(),
                    if (_showRaw) ...[
                      const SizedBox(height: 12),
                      _buildRawTranscript(),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(Color color) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          IconButton(
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_ios_new,
                color: AppTheme.textSecondary, size: 18),
          ),
          const Spacer(),
          IconButton(
            onPressed: _copyToClipboard,
            icon: const Icon(Icons.copy_outlined,
                color: AppTheme.textSecondary, size: 18),
          ),
          IconButton(
            onPressed: _share,
            icon: const Icon(Icons.ios_share_outlined,
                color: AppTheme.textSecondary, size: 18),
          ),
          IconButton(
            onPressed: _delete,
            icon: const Icon(Icons.delete_outline,
                color: AppTheme.recording, size: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildMeta(String date, Color color) {
    final duration = _note.durationSeconds > 0
        ? ' · ${_note.durationSeconds}s recorded'
        : '';
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Text(
            '${_note.category.emoji} ${_note.category.label}',
            style: TextStyle(
              fontFamily: 'IBM Plex Mono',
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          '$date$duration',
          style: Theme.of(context)
              .textTheme
              .bodyMedium
              ?.copyWith(fontSize: 11),
        ),
      ],
    );
  }

  Widget _buildTitle() {
    return Text(
      _note.title,
      style: Theme.of(context).textTheme.displayMedium?.copyWith(
            fontSize: 26,
            height: 1.2,
          ),
    );
  }

  Widget _buildActionItems() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.accent.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppTheme.accent.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'ACTION ITEMS',
            style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: AppTheme.accent,
                ),
          ),
          const SizedBox(height: 10),
          ..._note.actionItems.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 3),
                      child: Icon(Icons.check_box_outline_blank,
                          size: 14, color: AppTheme.accent),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        item,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                              color: AppTheme.textPrimary,
                            ),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildBody() {
    return MarkdownBody(
      data: _note.body,
      styleSheet: MarkdownStyleSheet(
        h1: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: AppTheme.textPrimary,
              fontSize: 20,
            ),
        h2: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: AppTheme.textSecondary,
              fontSize: 16,
            ),
        p: Theme.of(context).textTheme.bodyLarge,
        listBullet: Theme.of(context)
            .textTheme
            .bodyLarge
            ?.copyWith(color: AppTheme.accent),
        blockquote: Theme.of(context)
            .textTheme
            .bodyMedium
            ?.copyWith(fontStyle: FontStyle.italic),
        blockquoteDecoration: const BoxDecoration(
          border: Border(
            left: BorderSide(color: AppTheme.accent, width: 3),
          ),
        ),
        code: TextStyle(
          fontFamily: 'IBM Plex Mono',
          fontSize: 13,
          color: AppTheme.accent,
          backgroundColor: AppTheme.surfaceElevated,
        ),
        codeblockDecoration: BoxDecoration(
          color: AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(color: AppTheme.border),
        ),
      ),
    );
  }

  Widget _buildTags(Color categoryColor) {
    return Wrap(
      spacing: 8,
      runSpacing: 6,
      children: _note.tags.map((tag) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppTheme.surfaceElevated,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: AppTheme.border),
          ),
          child: Text(
            '#$tag',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  fontSize: 11,
                  color: AppTheme.textMuted,
                ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildToggleRaw() {
    return GestureDetector(
      onTap: () => setState(() => _showRaw = !_showRaw),
      child: Row(
        children: [
          Text(
            _showRaw ? 'Hide raw transcript' : 'Show raw transcript',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textMuted,
                  fontSize: 12,
                ),
          ),
          const SizedBox(width: 4),
          Icon(
            _showRaw ? Icons.expand_less : Icons.expand_more,
            size: 16,
            color: AppTheme.textMuted,
          ),
        ],
      ),
    );
  }

  Widget _buildRawTranscript() {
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
          Text(
            'RAW TRANSCRIPT',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          Text(
            _note.rawTranscript.isEmpty
                ? 'No transcript available'
                : _note.rawTranscript,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppTheme.textMuted,
                  fontStyle: FontStyle.italic,
                ),
          ),
        ],
      ),
    );
  }
}
