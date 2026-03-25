import 'package:flutter/material.dart';
import '../models/note_model.dart';
import '../utils/theme.dart';

class CategoryFilter extends StatelessWidget {
  final NoteCategory? selected;
  final ValueChanged<NoteCategory?> onSelected;

  const CategoryFilter({
    super.key,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 24),
        children: [
          _FilterChip(
            label: 'All',
            emoji: '📋',
            isSelected: selected == null,
            onTap: () => onSelected(null),
          ),
          ...NoteCategory.values.map((cat) => _FilterChip(
                label: cat.label,
                emoji: cat.emoji,
                isSelected: selected == cat,
                onTap: () => onSelected(selected == cat ? null : cat),
                color: AppTheme.categoryColor(cat.name),
              )),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final String emoji;
  final bool isSelected;
  final VoidCallback onTap;
  final Color? color;

  const _FilterChip({
    required this.label,
    required this.emoji,
    required this.isSelected,
    required this.onTap,
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? AppTheme.accent;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? c.withOpacity(0.12) : AppTheme.surfaceElevated,
          borderRadius: BorderRadius.circular(6),
          border: Border.all(
            color: isSelected ? c.withOpacity(0.5) : AppTheme.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Text(
          '$emoji $label',
          style: TextStyle(
            fontFamily: 'IBM Plex Mono',
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            color: isSelected ? c : AppTheme.textSecondary,
          ),
        ),
      ),
    );
  }
}
