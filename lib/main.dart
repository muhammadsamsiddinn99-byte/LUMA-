import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'domain/models.dart';
import 'domain/progress_engine.dart';
import 'domain/reward_engine.dart';
import 'domain/world_engine.dart';
import 'domain/asset_catalog.dart';
import 'core/luma_config.dart';
import 'core/tool_action.dart';
import 'domain/focus.dart';
import 'domain/notes.dart';
import 'domain/learning.dart';
import 'domain/notifications.dart';
import 'domain/soundscape.dart';
import 'domain/world_state.dart';

void main() => runApp(const LumaApp());

class LumaStore extends ChangeNotifier {
  static const _key = 'luma_state_v010';
  static const _legacyKey = 'luma_state_v090';
  final ProgressEngine progressEngine = const ProgressEngine();
  final WorldEngine worldEngine = const WorldEngine();
  final RewardEngine rewardEngine = const RewardEngine();
  late SharedPreferences _prefs;
  bool ready = false;
  String goalTitle = '1 yılda Arapça öğren';
  Rhythm rhythm = Rhythm(id: 'r1', type: RhythmType.weekly, expected: 4);
  List<LumaTask> tasks = [];
  List<Map<String, dynamic>> events = [];
  List<WorldObject> world = [];
  List<Achievement> achievements = [];
  int recoveryCount = 0;
  int chestsClaimed = 0;
  List<RewardChest> chests = [];

  // v0.10 foundation modules. These are intentionally data/domain layers;
  // platform-specific notification/audio/timer execution will be added later.
  LumaSettings settings = const LumaSettings();
  final LumaToolRegistry toolRegistry = const LumaToolRegistry();
  List<FocusSession> focusSessions = [];
  List<LumaNote> notes = [];
  List<LearningItem> learningItems = [];
  List<LumaReminder> reminders = [];
  SoundscapeState soundscape = const SoundscapeState();
  WorldEnvironmentState worldEnvironment =
      WorldEnvironmentState.fromDateTime(DateTime.now());

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    final raw = _prefs.getString(_key) ?? _prefs.getString(_legacyKey);
    if (raw != null) { _load(jsonDecode(raw)); }
    else {
      final now = DateTime.now(); final p = rhythm.current(now);
      tasks = [
        LumaTask(id: 't1', title: '30 dakika Arapça çalış', date: now, periodKey: p.key),
        LumaTask(id: 't2', title: 'Kelime tekrarını yap', date: now, periodKey: p.key),
        LumaTask(id: 't3', title: 'Yarın için kısa tekrar', date: now.add(const Duration(days: 1)), periodKey: periodKey(now.add(const Duration(days: 1)), rhythm.type)),
      ];
      world = [WorldObject(id: 'olive-01', name: 'Genç Zeytin Ağacı', kind: WorldKind.tree, rarity: Rarity.rare, assetId: 'olive_tree', growth: .42)];
      achievements = [
        Achievement(id: 'return', title: 'Yeniden Başlayan', description: 'Bir aksaklıktan sonra geri dön.', target: 1),
        Achievement(id: 'weeks', title: 'İlk Koruluk', description: '10 haftalık anlamlı ritmi tamamla.', target: 10),
        Achievement(id: 'species', title: 'Tür Toplayıcısı', description: '5 farklı dünya nesnesi keşfet.', target: 5),
      ];
      await _save();
    }
    _ensureCurrentPeriod();
    _syncRewards();
    ready = true; notifyListeners();
  }

  bool _isFuture(LumaTask task) => task.date.isAfter(DateTime.now());

  bool _hasEventFor(String type, String subjectId, String period) => events.any((e) => e['type'] == type && e['subjectId'] == subjectId && e['periodKey'] == period);

  void complete(LumaTask task) {
    final now = DateTime.now();
    final p = rhythm.current(now);
    if (_hasEventFor(EventType.taskCompleted.name, task.id, p.key)) return;
    final result = progressEngine.completeTask(rhythm: rhythm, task: task, now: now);
    if (!result.changed) return;
    _event(EventType.taskCompleted, task.id, p.key);
    worldEngine.onTaskCompleted(world);
    if (result.periodCompleted) _finalizePeriod(p, missed: false);
    _syncRewards();
    _save(); notifyListeners();
  }

  void postpone(LumaTask task) {
    if (task.status != TaskStatus.planned || _isFuture(task)) return;
    final p = rhythm.current(DateTime.now());
    if (task.periodKey != p.key || p.finalized) return;
    task.status = TaskStatus.postponed; _event(EventType.taskPostponed, task.id, task.periodKey);
    _save(); notifyListeners();
  }

  void makeUp(LumaTask task) {
    if (!progressEngine.canMakeUp(task)) return;
    if (events.any((e) => e['type'] == EventType.taskMadeUp.name && e['subjectId'] == task.id)) return;
    final now = DateTime.now(); final p = rhythm.current(now);
    if (p.finalized || rhythm.status != RhythmStatus.active) return;
    final replacement = LumaTask(id: 'makeup-${DateTime.now().microsecondsSinceEpoch}', title: 'Telafi: ${task.title}', date: now, periodKey: p.key, sourceTaskId: task.id);
    tasks.add(replacement); _event(EventType.taskMadeUp, task.id, p.key, extra: replacement.id);
    _save(); notifyListeners();
  }

  void missPeriod() {
    final now = DateTime.now(); final p = rhythm.current(now);
    if (p.finalized || rhythm.status == RhythmStatus.resting) return;
    for (final t in tasks.where((t) => t.periodKey == p.key && t.status == TaskStatus.planned && !t.date.isAfter(now))) {
      t.status = TaskStatus.missed;
      _event(EventType.taskMissed, t.id, p.key);
    }
    _finalizePeriod(p, missed: true);
    rhythm.status = RhythmStatus.resting;
    recoveryCount++;
    _syncRewards();
    _save(); notifyListeners();
  }

  void _finalizePeriod(RhythmPeriod p, {required bool missed}) {
    if (p.finalized) return;
    p.finalized = true; p.missed = missed;
    _event(missed ? EventType.periodMissed : EventType.periodCompleted, rhythm.id, p.key);
    if (!missed) {
      worldEngine.onRhythmCompleted(world);
      _incrementAchievement('weeks', 1);
    }
    final next = rhythm.current(p.end.add(const Duration(seconds: 1)));
    if (next.key != p.key && rhythm.status == RhythmStatus.active) rhythm.status = RhythmStatus.active;
  }

  void pause() { if (rhythm.status == RhythmStatus.active) { rhythm.status = RhythmStatus.paused; _event(EventType.rhythmPaused, rhythm.id, rhythm.current(DateTime.now()).key); _save(); notifyListeners(); } }
  void resume() { if (rhythm.status == RhythmStatus.paused) { rhythm.status = RhythmStatus.active; _event(EventType.rhythmResumed, rhythm.id, rhythm.current(DateTime.now()).key); _save(); notifyListeners(); } }
  void resumeFromRest() { if (rhythm.status == RhythmStatus.resting) { rhythm.status = RhythmStatus.active; _event(EventType.rhythmResumedFromRest, rhythm.id, rhythm.current(DateTime.now()).key); _incrementAchievement('return', 1); _save(); notifyListeners(); } }
  void shrinkGoal() { final p = rhythm.current(DateTime.now()); if (p.finalized) return; if (rhythm.expected > p.completed + 1) { rhythm.expected--; _event(EventType.goalShrunk, rhythm.id, p.key); _save(); notifyListeners(); } }

  void _ensureCurrentPeriod() {
    final now = DateTime.now();
    final p = rhythm.current(now);
    for (final old in rhythm.periods.where((x) => !x.finalized && x.key != p.key && x.end.isBefore(now)).toList()) {
      _finalizePeriod(old, missed: old.completed < old.expected);
    }
  }

  void _incrementAchievement(String id, int amount) {
    Achievement? a;
    for (final item in achievements) { if (item.id == id) { a = item; break; } }
    if (a == null || a.unlocked) return;
    a.progress = (a.progress + amount).clamp(0, a.target);
    a.unlocked = a.progress >= a.target;
  }

  void _syncRewards() {
    final earned = rewardEngine.evaluate(
      rhythm: rhythm,
      achievements: achievements,
      recoveryCount: recoveryCount,
      chestsClaimed: chestsClaimed,
      existing: chests,
    );
    chests = earned;
  }

  void claimChest(String chestId) {
    final index = chests.indexWhere((c) => c.id == chestId);
    if (index < 0 || chests[index].claimed) return;
    final chest = chests[index];
    chest.claimed = true;
    chestsClaimed++;

    final asset = LumaAssetCatalog.find(chest.assetId);
    if (asset != null && !world.any((x) => x.assetId == asset.id)) {
      final object = WorldObject(
        id: '${asset.id}-${DateTime.now().microsecondsSinceEpoch}',
        name: asset.name,
        kind: asset.kind,
        rarity: asset.rarity,
        assetId: asset.id,
        growth: .12,
      );
      world.add(object);
      _event(EventType.taskCompleted, object.id, rhythm.current(DateTime.now()).key, extra: 'discovery:${asset.id}');
      _refreshSpeciesAchievement();
    }
    _save(); notifyListeners();
  }

  void _refreshSpeciesAchievement() {
    Achievement? a;
    for (final item in achievements) { if (item.id == 'species') { a = item; break; } }
    if (a == null) return;
    final uniqueSpecies = world.map((x) => x.assetId).toSet().length;
    a.progress = uniqueSpecies.clamp(0, a.target);
    a.unlocked = a.progress >= a.target;
  }

  void addTask(String title, DateTime date) {
    final clean = title.trim();
    if (clean.isEmpty) return;
    final key = periodKey(date, rhythm.type);
    tasks.add(LumaTask(
      id: 'task-${DateTime.now().microsecondsSinceEpoch}',
      title: clean,
      date: date,
      periodKey: key,
    ));
    _save(); notifyListeners();
  }


  FocusSession startFocus({
    String techniqueId = 'pomodoro',
    String? taskId,
    String? goalId,
    int? plannedMinutes,
  }) {
    final technique = _techniqueById(techniqueId);
    final session = FocusSession(
      id: 'focus-${DateTime.now().microsecondsSinceEpoch}',
      techniqueId: technique.id,
      startedAt: DateTime.now(),
      taskId: taskId,
      goalId: goalId,
      plannedMinutes: plannedMinutes ?? technique.workMinutes,
    );
    focusSessions.add(session);
    _save();
    notifyListeners();
    return session;
  }

  void finishFocus(String sessionId, {int? completedMinutes}) {
    final index = focusSessions.indexWhere((s) => s.id == sessionId);
    if (index < 0) return;
    final session = focusSessions[index];
    if (session.status != FocusStatus.active) return;
    session.completedMinutes = completedMinutes ?? session.plannedMinutes;
    session.status = FocusStatus.completed;
    session.endedAt = DateTime.now();
    _save();
    notifyListeners();
  }

  TimerTechnique _techniqueById(String id) => switch (id) {
        'quick_start' => TimerTechnique.quickStart,
        'flowtime' => TimerTechnique.flowtime,
        _ => TimerTechnique.pomodoro,
      };

  void addNote(String content, {String title = '', NoteType type = NoteType.text}) {
    final clean = content.trim();
    if (clean.isEmpty) return;
    notes.add(LumaNote(
      id: 'note-${DateTime.now().microsecondsSinceEpoch}',
      title: title.trim(),
      content: clean,
      createdAt: DateTime.now(),
      type: type,
    ));
    _save();
    notifyListeners();
  }

  void addLearningItem(
    String title, {
    LearningMethod method = LearningMethod.activeRecall,
    String? sourceNoteId,
    String? goalId,
  }) {
    final clean = title.trim();
    if (clean.isEmpty) return;
    learningItems.add(LearningItem(
      id: 'learning-${DateTime.now().microsecondsSinceEpoch}',
      title: clean,
      createdAt: DateTime.now(),
      method: method,
      sourceNoteId: sourceNoteId,
      goalId: goalId,
    ));
    _save();
    notifyListeners();
  }

  void addReminder(LumaReminder reminder) {
    reminders.add(reminder);
    _save();
    notifyListeners();
  }

  void updateWorldEnvironment({String? atmosphere}) {
    worldEnvironment = WorldEnvironmentState.fromDateTime(
      DateTime.now(),
      atmosphere: atmosphere ?? worldEnvironment.atmosphere,
    );
    _save();
    notifyListeners();
  }

  void _event(EventType type, String subjectId, String period, {String? extra}) {
    events.add({'id': '${DateTime.now().microsecondsSinceEpoch}-${events.length}', 'type': type.name, 'subjectId': subjectId, 'periodKey': period, 'at': DateTime.now().toIso8601String(), if (extra != null) 'extra': extra});
  }

  void _load(Map<String, dynamic> j) {
    goalTitle = j['goalTitle'] ?? goalTitle;
    final r = j['rhythm'] as Map<String, dynamic>?;
    if (r != null) {
      rhythm = Rhythm(id: r['id'], type: RhythmType.values.byName(r['type']), expected: r['expected'] ?? 4, status: RhythmStatus.values.byName(r['status'] ?? 'active'), periods: ((r['periods'] ?? []) as List).map((e) => RhythmPeriod.fromJson(e)).toList());
    }
    tasks = ((j['tasks'] ?? []) as List).map((e) => LumaTask.fromJson(e)).toList();
    events = ((j['events'] ?? []) as List).map((e) => Map<String, dynamic>.from(e)).toList();
    world = ((j['world'] ?? []) as List).map((e) => WorldObject.fromJson(e)).toList();
    achievements = ((j['achievements'] ?? []) as List).map((e) => Achievement.fromJson(e)).toList();
    recoveryCount = j['recoveryCount'] ?? 0; chestsClaimed = j['chestsClaimed'] ?? 0;
    chests = ((j['chests'] ?? []) as List).map((e) => RewardChest.fromJson(e)).toList();
    settings = LumaSettings.fromJson(Map<String, dynamic>.from(j['settings'] ?? const {}));
    focusSessions = ((j['focusSessions'] ?? []) as List).map((e) => FocusSession.fromJson(e)).toList();
    notes = ((j['notes'] ?? []) as List).map((e) => LumaNote.fromJson(e)).toList();
    learningItems = ((j['learningItems'] ?? []) as List).map((e) => LearningItem.fromJson(e)).toList();
    reminders = ((j['reminders'] ?? []) as List).map((e) => LumaReminder.fromJson(e)).toList();
    soundscape = SoundscapeState.fromJson(Map<String, dynamic>.from(j['soundscape'] ?? const {}));
    worldEnvironment = WorldEnvironmentState.fromJson(
      Map<String, dynamic>.from(
        j['worldEnvironment'] ?? WorldEnvironmentState.fromDateTime(DateTime.now()).toJson(),
      ),
    );
    if (world.isEmpty) world = [WorldObject(id: 'olive-01', name: 'Genç Zeytin Ağacı', kind: WorldKind.tree, rarity: Rarity.rare, assetId: 'olive_tree', growth: .42)];
  }

  Future<void> _save() async => _prefs.setString(_key, jsonEncode({
    'goalTitle': goalTitle, 'rhythm': rhythm.toJson(), 'tasks': tasks.map((e) => e.toJson()).toList(), 'events': events,
    'world': world.map((e) => e.toJson()).toList(), 'achievements': achievements.map((e) => e.toJson()).toList(), 'recoveryCount': recoveryCount, 'chestsClaimed': chestsClaimed, 'chests': chests.map((e) => e.toJson()).toList(), 'settings': settings.toJson(), 'focusSessions': focusSessions.map((e) => e.toJson()).toList(), 'notes': notes.map((e) => e.toJson()).toList(), 'learningItems': learningItems.map((e) => e.toJson()).toList(), 'reminders': reminders.map((e) => e.toJson()).toList(), 'soundscape': soundscape.toJson(), 'worldEnvironment': worldEnvironment.toJson(),
  }));
}

class LumaApp extends StatefulWidget { const LumaApp({super.key}); @override State<LumaApp> createState() => _LumaAppState(); }
class _LumaAppState extends State<LumaApp> { final store = LumaStore(); @override void initState() { super.initState(); store.init(); } @override Widget build(BuildContext context) => AnimatedBuilder(animation: store, builder: (_, __) => MaterialApp(navigatorKey: navigatorKey, debugShowCheckedModeBanner: false, title: 'Luma', theme: ThemeData(useMaterial3: true, colorSchemeSeed: const Color(0xff5d7b68), scaffoldBackgroundColor: const Color(0xfff5f0e7)), home: LumaHome(store: store))); }

class LumaHome extends StatelessWidget {
  const LumaHome({super.key, required this.store}); final LumaStore store;
  @override Widget build(BuildContext context) {
    if (!store.ready) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    final p = store.rhythm.current(DateTime.now());
    return Scaffold(appBar: AppBar(title: const Text('Luma'), backgroundColor: Colors.transparent, actions: [IconButton(onPressed: () => _showAchievements(context), icon: const Icon(Icons.auto_awesome))]), body: ListView(padding: const EdgeInsets.all(18), children: [_hero(), const SizedBox(height: 14), _rhythmCard(p), const SizedBox(height: 14), _chestCard(), const SizedBox(height: 14), _taskCard(), const SizedBox(height: 14), _forestCard(), const SizedBox(height: 14), _historyCard(), const SizedBox(height: 14), _calendarCard(), const SizedBox(height: 14), _actions() ]));
  }
  Widget _hero() => Card(child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Uzun vadeli hedef', style: TextStyle(fontSize: 13, color: Colors.black54)), const SizedBox(height: 5), Text(store.goalTitle, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w700)), const SizedBox(height: 16), LinearProgressIndicator(value: store.world.first.growth), const SizedBox(height: 8), Text('${(store.world.first.growth * 100).round()}% gelişim • geçmiş ilerleme korunuyor')])));
  Widget _rhythmCard(RhythmPeriod p) => Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text('Ritim', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), Text(store.rhythm.status.name.toUpperCase())]), const SizedBox(height: 8), Text('Bu dönem • ${p.completed}/${p.expected} tamamlandı'), const SizedBox(height: 10), LinearProgressIndicator(value: p.progress), const SizedBox(height: 8), Text('Dönem: ${p.start.day}.${p.start.month} – ${p.end.subtract(const Duration(days: 1)).day}.${p.end.month}')])));
  Widget _chestCard() {
    final available = store.chests.where((c) => !c.claimed).toList();
    return Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Ödüller', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 6),
      Text(available.isEmpty ? 'Şimdilik açılmayı bekleyen sandık yok.' : '${available.length} sandık hazır.'),
      if (available.isNotEmpty) ...available.take(2).map((c) => ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.inventory_2_outlined), title: Text(c.title), subtitle: Text(c.description), trailing: FilledButton(onPressed: () => store.claimChest(c.id), child: const Text('Aç')))),
    ])));
  }

  Widget _calendarCard() {
    final now = DateTime.now();
    final days = List.generate(14, (i) => DateTime(now.year, now.month, now.day).subtract(Duration(days: 13 - i)));
    return Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Son 14 gün', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      const SizedBox(height: 10),
      Wrap(spacing: 6, runSpacing: 6, children: days.map((d) {
        final done = store.events.any((e) => e['type'] == EventType.taskCompleted.name && DateTime.tryParse(e['at'] ?? '')?.year == d.year && DateTime.tryParse(e['at'] ?? '')?.month == d.month && DateTime.tryParse(e['at'] ?? '')?.day == d.day);
        final missed = store.events.any((e) => e['type'] == EventType.taskMissed.name && DateTime.tryParse(e['at'] ?? '')?.year == d.year && DateTime.tryParse(e['at'] ?? '')?.month == d.month && DateTime.tryParse(e['at'] ?? '')?.day == d.day);
        return Container(width: 38, height: 48, decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), border: Border.all(color: Colors.black12), color: done ? const Color(0xffdce9d5) : missed ? const Color(0xffeee6dc) : Colors.transparent), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text('${d.day}', style: const TextStyle(fontWeight: FontWeight.bold)), Icon(done ? Icons.eco : missed ? Icons.cloud : Icons.remove, size: 14)]));
      }).toList()),
      const SizedBox(height: 8),
      const Text('Yeşil: adım atıldı • Bulut: aksaklık kaydı • Nokta: henüz olay yok', style: TextStyle(fontSize: 12, color: Colors.black54)),
    ])));
  }

  Widget _historyCard() => Card(child: ListTile(leading: const Icon(Icons.history), title: const Text('Geçmiş'), subtitle: Text('${store.events.length} olay kaydı • geçmiş ilerleme korunuyor'), trailing: const Icon(Icons.chevron_right), onTap: () => _showHistory()));

  void _showHistory() => showModalBottomSheet(context: navigatorKey.currentContext!, isScrollControlled: true, showDragHandle: true, builder: (_) => SizedBox(height: MediaQuery.of(navigatorKey.currentContext!).size.height * .72, child: ListView(padding: const EdgeInsets.all(22), children: [const Text('Geçmiş', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)), const SizedBox(height: 8), const Text('Olaylar geriye dönük değiştirilmez; ritim değişiklikleri geçmiş kayıtları silmez.'), const SizedBox(height: 12), ...store.events.reversed.take(80).map((e) => ListTile(dense: true, leading: const Icon(Icons.eco_outlined), title: Text(_eventTitle(e['type'] ?? '')), subtitle: Text('${e['periodKey'] ?? '-'} • ${e['at'] ?? ''}')))])));

  String _eventTitle(String type) => switch (type) {
    'taskCompleted' => 'Görev tamamlandı', 'taskPostponed' => 'Görev ertelendi', 'taskMadeUp' => 'Telafi görevi oluşturuldu',
    'taskMissed' => 'Görev kaçırıldı', 'periodCompleted' => 'Ritim dönemi tamamlandı', 'periodMissed' => 'Ritim dönemi kaçırıldı',
    'rhythmPaused' => 'Ritim duraklatıldı', 'rhythmResumed' => 'Ritim devam etti', 'rhythmRested' => 'Dinlenme başladı',
    'rhythmResumedFromRest' => 'Dinlenmeden dönüldü', 'goalShrunk' => 'Hedef küçültüldü', _ => type,
  };

  Widget _taskCard() { final now = DateTime.now(); final today = store.tasks.where((t) => t.date.year == now.year && t.date.month == now.month && t.date.day == now.day).toList(); return Card(child: Padding(padding: const EdgeInsets.all(18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text('Bugün', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), const SizedBox(height: 8), ...today.map((t) => ListTile(contentPadding: EdgeInsets.zero, title: Text(t.title), subtitle: Text(t.status.name), trailing: t.status == TaskStatus.planned ? FilledButton(onPressed: () => store.complete(t), child: const Text('Tamamla')) : t.status == TaskStatus.postponed ? OutlinedButton(onPressed: () => store.makeUp(t), child: const Text('Telafi')) : const Icon(Icons.check_circle_outline))), if (today.isEmpty) const Text('Bugün için görev yok.')]))); }
  Widget _forestCard() => Card(child: InkWell(onTap: () => _showForest(), child: Padding(padding: const EdgeInsets.all(18), child: Row(children: [const SizedBox(width: 92, height: 110, child: CustomPaint(painter: TreePainter())), const SizedBox(width: 16), Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text('Ormanın', style: TextStyle(fontSize: 13, color: Colors.black54)), Text(store.world.first.name, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 6), Text('${store.world.first.rarity.label} • ${(store.world.first.growth * 100).round()}% büyüme\nDokun ve ayrıntıları gör.')]))])));
  Widget _actions() => Wrap(spacing: 8, runSpacing: 8, children: [
    FilledButton.icon(onPressed: () => _showAddTask(), icon: const Icon(Icons.add_task), label: const Text('Görev planla')),
    OutlinedButton(onPressed: () { final planned = store.tasks.where((t) => t.status == TaskStatus.planned && !t.date.isAfter(DateTime.now())).toList(); if (planned.isNotEmpty) store.postpone(planned.first); }, child: const Text('Ertele')),
    if (store.rhythm.status == RhythmStatus.resting) OutlinedButton(onPressed: store.resumeFromRest, child: const Text('Dinlenmeden dön')) else OutlinedButton(onPressed: store.rhythm.status == RhythmStatus.active ? store.pause : store.resume, child: Text(store.rhythm.status == RhythmStatus.active ? 'Duraklat' : 'Devam et')),
    OutlinedButton(onPressed: store.missPeriod, child: const Text('Dönemi kaçır')),
    OutlinedButton(onPressed: store.shrinkGoal, child: const Text('Hedefi küçült')),
    OutlinedButton(onPressed: () => _showRhythmHistory(), child: const Text('Ritim geçmişi')),
  ]);

  void _showAddTask() {
    final controller = TextEditingController();
    DateTime selected = DateTime.now();
    showDialog(context: navigatorKey.currentContext!, builder: (context) => StatefulBuilder(builder: (context, setState) => AlertDialog(
      title: const Text('Yeni görev'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: controller, autofocus: true, decoration: const InputDecoration(labelText: 'Ne yapacaksın?', hintText: 'Örn. 20 dakika kelime tekrarı')),
        const SizedBox(height: 12),
        ListTile(contentPadding: EdgeInsets.zero, title: const Text('Tarih'), subtitle: Text('${selected.day}.${selected.month}.${selected.year}'), trailing: const Icon(Icons.calendar_today_outlined), onTap: () async { final picked = await showDatePicker(context: context, firstDate: DateTime.now().subtract(const Duration(days: 365)), lastDate: DateTime.now().add(const Duration(days: 365)), initialDate: selected); if (picked != null) setState(() => selected = picked); }),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')), FilledButton(onPressed: () { store.addTask(controller.text, DateTime(selected.year, selected.month, selected.day, 9)); Navigator.pop(context); }, child: const Text('Planla'))],
    )));
  }

  void _showRhythmHistory() {
    showModalBottomSheet(context: navigatorKey.currentContext!, isScrollControlled: true, showDragHandle: true, builder: (_) => SizedBox(height: MediaQuery.of(navigatorKey.currentContext!).size.height * .78, child: ListView(padding: const EdgeInsets.all(22), children: [
      const Text('Ritim geçmişi', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8),
      Text('Geçmiş dönemler: ${store.rhythm.periods.length} • Tamamlananlar: ${store.rhythm.periods.where((p) => p.finalized && !p.missed).length}'),
      const SizedBox(height: 14),
      ...store.rhythm.periods.reversed.map((p) => Card(margin: const EdgeInsets.only(bottom: 8), child: ListTile(leading: Icon(p.missed ? Icons.cloud_outlined : Icons.eco_outlined), title: Text('${p.start.day}.${p.start.month}.${p.start.year} • ${p.completed}/${p.expected}'), subtitle: Text(p.missed ? 'Kaçırıldı — geçmiş kayıt korunuyor' : p.finalized ? 'Tamamlandı' : 'Devam ediyor')))),
    ])));
  }
  void _showForest() => showModalBottomSheet(context: navigatorKey.currentContext!, showDragHandle: true, builder: (_) => Padding(padding: const EdgeInsets.all(22), child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [Text(store.world.first.name, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)), const SizedBox(height: 8), Text(store.world.first.rarity.label), const SizedBox(height: 8), Text(LumaAssetCatalog.find(store.world.first.assetId)?.description ?? 'Bu nesne uzun vadeli hedefinin ormandaki görsel karşılığıdır.'), const SizedBox(height: 12), const Text('Aksaklık geçmişi silmez; geri dönüşle büyüme devam eder.'), const SizedBox(height: 18), LinearProgressIndicator(value: store.world.first.growth)]));
  void _showAchievements(BuildContext c) => showModalBottomSheet(context: c, showDragHandle: true, builder: (_) => ListView(padding: const EdgeInsets.all(22), children: [const Text('Başarılar & Keşifler', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)), const SizedBox(height: 12), ...store.achievements.map((a) => ListTile(leading: Icon(a.unlocked ? Icons.emoji_events : Icons.lock_outline), title: Text(a.title), subtitle: Text('${a.description}\n${a.progress}/${a.target}')))]));
}

final navigatorKey = GlobalKey<NavigatorState>();

class TreePainter extends CustomPainter { const TreePainter(); @override void paint(Canvas canvas, Size s) { final trunk = Paint()..color = const Color(0xff76533b)..strokeWidth = 9..strokeCap = StrokeCap.round; final leaf = Paint()..color = const Color(0xff6c8c65); final light = Paint()..color = const Color(0xff9aae77); canvas.drawLine(Offset(s.width*.5,s.height*.85), Offset(s.width*.5,s.height*.38), trunk); canvas.drawLine(Offset(s.width*.5,s.height*.57), Offset(s.width*.25,s.height*.42), trunk); canvas.drawLine(Offset(s.width*.5,s.height*.52), Offset(s.width*.76,s.height*.34), trunk); canvas.drawCircle(Offset(s.width*.5,s.height*.28), s.width*.28, leaf); canvas.drawCircle(Offset(s.width*.28,s.height*.39), s.width*.18, light); canvas.drawCircle(Offset(s.width*.74,s.height*.36), s.width*.2, leaf); } @override bool shouldRepaint(covariant CustomPainter oldDelegate) => false; }
