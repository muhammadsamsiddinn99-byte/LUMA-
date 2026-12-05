enum NoteType { text, voice, brainDump, quick }

class LumaNote {
  LumaNote({
    required this.id,
    required this.title,
    required this.content,
    required this.createdAt,
    this.type = NoteType.text,
    this.taskId,
    this.goalId,
  });

  final String id;
  String title;
  String content;
  final DateTime createdAt;
  NoteType type;
  String? taskId;
  String? goalId;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'content': content,
        'createdAt': createdAt.toIso8601String(),
        'type': type.name,
        'taskId': taskId,
        'goalId': goalId,
      };

  factory LumaNote.fromJson(Map<String, dynamic> json) => LumaNote(
        id: json['id'],
        title: json['title'] ?? '',
        content: json['content'] ?? '',
        createdAt: DateTime.parse(json['createdAt']),
        type: NoteType.values.byName(json['type'] ?? 'text'),
        taskId: json['taskId'],
        goalId: json['goalId'],
      );
}
