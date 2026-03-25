import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../models/note_model.dart';
import '../services/database_service.dart';
import '../utils/theme.dart';
import '../widgets/note_card.dart';
import '../widgets/category_filter.dart';
import 'record_screen.dart';
import 'note_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _db = DatabaseService();
  List<NoteModel> _notes = [];
  List<NoteModel> _filtered = [];
  NoteCategory? _selectedCategory;
  String _searchQuery = '';
  bool _isLoading = true;
  final _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadNotes();
  }

  Future<void> _loadNotes() async {
    setState(() => _isLoading = true);
    final notes = await _db.getAllNotes();
    setState(() {
      _notes = notes;
      _applyFilters();
      _isLoading = false;
    });
  }

  void _applyFilters() {
    var result = _notes;
    if (_selectedCategory != null) {
      result = result.where((n) => n.category == _selectedCategory).toList();
    }
    if (_searchQuery.isNotEmpty) {
      final q = _searchQuery.toLowerCase();
      result = result
          .where((n) =>
              n.title.toLowerCase().contains(q) ||
              n.body.toLowerCase().contains(q))
          .toList();
    }
    setState(() => _filtered = result);
  }

  void _onSearch(String q) {
    setState(() => _searchQuery = q);
    _applyFilters();
  }

  void _onCategorySelected(NoteCategory? cat) {
    setState(() => _selectedCategory = cat);
    _applyFilters();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            _buildSearch(),
            CategoryFilter(
              selected: _selectedCategory,
              onSelected: _onCategorySelected,
            ),
            Expanded(child: _buildNoteList()),
          ],
        ),
      ),
      floatingActionButton: _buildRecordButton(),
    );
  }

  Widget _buildHeader() {
    final stats = _notes.isEmpty
        ? ''
        : '${_notes.length} note${_notes.length == 1 ? '' : 's'}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'VoiceNotes',
                style: Theme.of(context).textTheme.displayMedium,
              ),
              if (stats.isNotEmpty)
                Text(
                  stats,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: AppTheme.accent.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppTheme.accent.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                const Icon(Icons.lock_outline,
                    size: 11, color: AppTheme.accent),
                const SizedBox(width: 4),
                Text(
                  'ON-DEVICE',
                  style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: AppTheme.accent,
                        fontSize: 10,
                      ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  Widget _buildSearch() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearch,
        style: Theme.of(context).textTheme.bodyLarge?.copyWith(fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Search notes...',
          prefixIcon:
              const Icon(Icons.search, color: AppTheme.textMuted, size: 18),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.close,
                      color: AppTheme.textMuted, size: 16),
                  onPressed: () {
                    _searchController.clear();
                    _onSearch('');
                  },
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildNoteList() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(
          color: AppTheme.accent,
          strokeWidth: 2,
        ),
      );
    }

    if (_filtered.isEmpty) {
      return _buildEmptyState();
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(24, 8, 24, 120),
      itemCount: _filtered.length,
      itemBuilder: (context, i) {
        final note = _filtered[i];
        return NoteCard(
          note: note,
          onTap: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => NoteDetailScreen(note: note),
              ),
            );
            _loadNotes();
          },
          onDelete: () async {
            await _db.deleteNote(note.id);
            _loadNotes();
          },
        ).animate().fadeIn(
              delay: Duration(milliseconds: i * 40),
              duration: 300.ms,
            );
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.mic_none, color: AppTheme.textMuted, size: 48),
          const SizedBox(height: 16),
          Text(
            _searchQuery.isNotEmpty || _selectedCategory != null
                ? 'No notes found'
                : 'No notes yet',
            style: Theme.of(context)
                .textTheme
                .titleMedium
                ?.copyWith(color: AppTheme.textSecondary),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty || _selectedCategory != null
                ? 'Try a different search or filter'
                : 'Tap the mic button to start recording',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    ).animate().fadeIn(delay: 200.ms);
  }

  Widget _buildRecordButton() {
    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const RecordScreen()),
        );
        _loadNotes();
      },
      child: Container(
        width: 72,
        height: 72,
        decoration: BoxDecoration(
          color: AppTheme.accent,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: AppTheme.accent.withOpacity(0.4),
              blurRadius: 24,
              spreadRadius: 2,
            ),
          ],
        ),
        child: const Icon(
          Icons.mic,
          color: AppTheme.bg,
          size: 30,
        ),
      ),
    ).animate().scale(
          begin: const Offset(0.8, 0.8),
          end: const Offset(1, 1),
          duration: 400.ms,
          curve: Curves.elasticOut,
        );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}
