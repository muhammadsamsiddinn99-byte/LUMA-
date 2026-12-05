enum LearningMethod { activeRecall, spacedRepetition, feynman, quiz, flashcards }

class LearningItem {
  LearningItem({
    required this.id,
    required this.title,
    required this.createdAt,
    this.method = LearningMethod.activeRecall,
    this.sourceNoteId,
    this.goalId,
    this.reviewAt,
    this.reviewCount = 0,
  });

  final String id;
  String title;
  final DateTime createdAt;
  LearningMethod method;
  String? sourceNoteId;
  String? goalId;
  DateTime? reviewAt;
  int reviewCount;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'createdAt': createdAt.toIso8601String(),
        'method': method.name,
        'sourceNoteId': sourceNoteId,
        'goalId': goalId,
        'reviewAt': reviewAt?.toIso8601String(),
        'reviewCount': reviewCount,
      };

  factory LearningItem.fromJson(Map<String, dynamic> json) => LearningItem(
        id: json['id'],
        title: json['title'] ?? '',
        createdAt: DateTime.parse(json['createdAt']),
        method: LearningMethod.values.byName(
          json['method'] ?? 'activeRecall',
        ),
        sourceNoteId: json['sourceNoteId'],
        goalId: json['goalId'],
        reviewAt:
            json['reviewAt'] == null ? null : DateTime.tryParse(json['reviewAt']),
        reviewCount: json['reviewCount'] ?? 0,
      );
}
