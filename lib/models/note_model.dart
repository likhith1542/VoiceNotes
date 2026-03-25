import 'dart:convert';

enum NoteCategory { meeting, idea, todo, journal, learning, general }

extension NoteCategoryExtension on NoteCategory {
  String get label {
    switch (this) {
      case NoteCategory.meeting:
        return 'Meeting';
      case NoteCategory.idea:
        return 'Idea';
      case NoteCategory.todo:
        return 'To-Do';
      case NoteCategory.journal:
        return 'Journal';
      case NoteCategory.learning:
        return 'Learning';
      case NoteCategory.general:
        return 'General';
    }
  }

  String get emoji {
    switch (this) {
      case NoteCategory.meeting:
        return '🤝';
      case NoteCategory.idea:
        return '💡';
      case NoteCategory.todo:
        return '✅';
      case NoteCategory.journal:
        return '📓';
      case NoteCategory.learning:
        return '🧠';
      case NoteCategory.general:
        return '📝';
    }
  }

  static NoteCategory fromString(String value) {
    switch (value.toLowerCase()) {
      case 'meeting':
        return NoteCategory.meeting;
      case 'idea':
        return NoteCategory.idea;
      case 'todo':
      case 'to-do':
        return NoteCategory.todo;
      case 'journal':
        return NoteCategory.journal;
      case 'learning':
        return NoteCategory.learning;
      default:
        return NoteCategory.general;
    }
  }
}

class NoteModel {
  final String id;
  final DateTime createdAt;
  final int durationSeconds;
  final String rawTranscript;
  final String title;
  final NoteCategory category;
  final String body;
  final List<String> actionItems;
  final List<String> tags;
  final String? audioPath;

  NoteModel({
    required this.id,
    required this.createdAt,
    required this.durationSeconds,
    required this.rawTranscript,
    required this.title,
    required this.category,
    required this.body,
    required this.actionItems,
    required this.tags,
    this.audioPath,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'created_at': createdAt.toIso8601String(),
      'duration_seconds': durationSeconds,
      'raw_transcript': rawTranscript,
      'title': title,
      'category': category.name,
      'body': body,
      'action_items': jsonEncode(actionItems),
      'tags': jsonEncode(tags),
      'audio_path': audioPath,
    };
  }

  factory NoteModel.fromMap(Map<String, dynamic> map) {
    return NoteModel(
      id: map['id'],
      createdAt: DateTime.parse(map['created_at']),
      durationSeconds: map['duration_seconds'] ?? 0,
      rawTranscript: map['raw_transcript'] ?? '',
      title: map['title'] ?? 'Untitled Note',
      category: NoteCategoryExtension.fromString(map['category'] ?? 'general'),
      body: map['body'] ?? '',
      actionItems: List<String>.from(
          jsonDecode(map['action_items'] ?? '[]')),
      tags: List<String>.from(jsonDecode(map['tags'] ?? '[]')),
      audioPath: map['audio_path'],
    );
  }

  NoteModel copyWith({
    String? title,
    NoteCategory? category,
    String? body,
    List<String>? actionItems,
    List<String>? tags,
  }) {
    return NoteModel(
      id: id,
      createdAt: createdAt,
      durationSeconds: durationSeconds,
      rawTranscript: rawTranscript,
      title: title ?? this.title,
      category: category ?? this.category,
      body: body ?? this.body,
      actionItems: actionItems ?? this.actionItems,
      tags: tags ?? this.tags,
      audioPath: audioPath,
    );
  }
}
