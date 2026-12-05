/// A small action layer that lets AI or other surfaces request an app action
/// without knowing how the UI/store implements it.
enum LumaActionKind {
  openFocus,
  startFocus,
  createNote,
  openLearning,
  createReminder,
  playSoundscape,
  openWorld,
}

class LumaAction {
  const LumaAction({
    required this.id,
    required this.kind,
    this.parameters = const <String, dynamic>{},
  });

  final String id;
  final LumaActionKind kind;
  final Map<String, dynamic> parameters;

  Map<String, dynamic> toJson() => {
        'id': id,
        'kind': kind.name,
        'parameters': parameters,
      };

  factory LumaAction.fromJson(Map<String, dynamic> json) => LumaAction(
        id: json['id'] ?? '',
        kind: LumaActionKind.values.byName(json['kind'] ?? 'openWorld'),
        parameters:
            Map<String, dynamic>.from(json['parameters'] ?? <String, dynamic>{}),
      );
}

/// Registry of actions exposed to AI/tool callers.
/// This is intentionally metadata-only for now; execution stays in the app
/// layer so AI cannot directly mutate persistence or security-sensitive state.
class LumaToolRegistry {
  const LumaToolRegistry();

  List<LumaActionDescriptor> get available => const [
        LumaActionDescriptor(
          kind: LumaActionKind.openFocus,
          name: 'Focus/Time',
          description: 'Open the focus and timer hub.',
        ),
        LumaActionDescriptor(
          kind: LumaActionKind.startFocus,
          name: 'Start focus',
          description: 'Start a configured focus technique.',
        ),
        LumaActionDescriptor(
          kind: LumaActionKind.createNote,
          name: 'Create note',
          description: 'Create a quick text note.',
        ),
        LumaActionDescriptor(
          kind: LumaActionKind.openLearning,
          name: 'Learning',
          description: 'Open learning tools.',
        ),
        LumaActionDescriptor(
          kind: LumaActionKind.createReminder,
          name: 'Create reminder',
          description: 'Create a reminder through the app permission layer.',
        ),
        LumaActionDescriptor(
          kind: LumaActionKind.playSoundscape,
          name: 'Soundscape',
          description: 'Start an available focus soundscape.',
        ),
        LumaActionDescriptor(
          kind: LumaActionKind.openWorld,
          name: 'My World',
          description: 'Open the user world.',
        ),
      ];
}

class LumaActionDescriptor {
  const LumaActionDescriptor({
    required this.kind,
    required this.name,
    required this.description,
  });

  final LumaActionKind kind;
  final String name;
  final String description;
}
