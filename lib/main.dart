import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  runApp(const TimestampApp());
}

/// アプリ全体の状態（職員マスタ・ステップ設定・記録）を保持するストア。
class AppStore extends ChangeNotifier {
  AppStore(this._prefs) {
    _load();
  }

  final SharedPreferences _prefs;

  static const _kStaff = 'staff_list';
  static const _kGroups = 'step_groups';
  static const _kRecords = 'records';

  List<String> staff = [];
  List<StepGroup> groups = [];
  List<SessionRecord> records = [];

  // ---- 既定値 ----
  static const _defaultStaff = [
    'Hattori', 'Okamoto', 'Fukao', 'Inoue', 'Imahori', 'Magari',
    'Shinagawa', 'Sumi', 'Kuroki', 'Kiwamoto', 'Imai', 'Sakaguchi',
  ];

  static List<StepGroup> _defaultGroups() => [
        StepGroup(
          name: '透析開始まで',
          steps: ['来院', '体重測定', 'ベッド到着', '穿刺完了', '透析開始'],
        ),
        StepGroup(
          name: '帰宅まで',
          steps: ['透析終了', '止血完了', 'お会計', '帰宅', 'ベッド清掃完了'],
        ),
      ];

  void _load() {
    final staffJson = _prefs.getString(_kStaff);
    staff = staffJson != null
        ? List<String>.from(jsonDecode(staffJson))
        : List<String>.from(_defaultStaff);

    final groupsJson = _prefs.getString(_kGroups);
    groups = groupsJson != null
        ? (jsonDecode(groupsJson) as List)
            .map((e) => StepGroup.fromJson(e))
            .toList()
        : _defaultGroups();

    final recJson = _prefs.getString(_kRecords);
    records = recJson != null
        ? (jsonDecode(recJson) as List)
            .map((e) => SessionRecord.fromJson(e))
            .toList()
        : [];
  }

  // ---- 永続化 ----
  void _saveStaff() {
    _prefs.setString(_kStaff, jsonEncode(staff));
    notifyListeners();
  }

  void _saveGroups() {
    _prefs.setString(
        _kGroups, jsonEncode(groups.map((g) => g.toJson()).toList()));
    notifyListeners();
  }

  void _saveRecords() {
    _prefs.setString(
        _kRecords, jsonEncode(records.map((r) => r.toJson()).toList()));
    notifyListeners();
  }

  /// 全ステップ（グループをまたいだ平坦化リスト）。
  List<String> get allSteps =>
      groups.expand((g) => g.steps).toList(growable: false);

  // ---- 職員操作 ----
  void addStaff(String name) {
    final n = name.trim();
    if (n.isEmpty || staff.contains(n)) return;
    staff.add(n);
    _saveStaff();
  }

  void removeStaff(int index) {
    staff.removeAt(index);
    _saveStaff();
  }

  void renameStaff(int index, String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    staff[index] = n;
    _saveStaff();
  }

  // ---- ステップ設定操作 ----
  void addGroup(String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    groups.add(StepGroup(name: n, steps: []));
    _saveGroups();
  }

  void removeGroup(int gi) {
    groups.removeAt(gi);
    _saveGroups();
  }

  void renameGroup(int gi, String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    groups[gi].name = n;
    _saveGroups();
  }

  void addStep(int gi, String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    groups[gi].steps.add(n);
    _saveGroups();
  }

  void removeStep(int gi, int si) {
    groups[gi].steps.removeAt(si);
    _saveGroups();
  }

  void renameStep(int gi, int si, String name) {
    final n = name.trim();
    if (n.isEmpty) return;
    groups[gi].steps[si] = n;
    _saveGroups();
  }

  // ---- 記録操作 ----
  void saveRecord(SessionRecord r) {
    records.insert(0, r);
    _saveRecords();
  }

  void removeRecord(int index) {
    records.removeAt(index);
    _saveRecords();
  }
}

class StepGroup {
  StepGroup({required this.name, required this.steps});
  String name;
  List<String> steps;

  Map<String, dynamic> toJson() => {'name': name, 'steps': steps};
  factory StepGroup.fromJson(Map<String, dynamic> j) =>
      StepGroup(name: j['name'], steps: List<String>.from(j['steps']));
}

class SessionRecord {
  SessionRecord({
    required this.createdAt,
    required this.mainStaff,
    required this.subStaff,
    required this.groupName,
    required this.stamps,
  });

  final DateTime createdAt;
  final String mainStaff;
  final String subStaff;
  final String groupName;

  /// ステップ名 -> 打刻時刻（挿入順を保持）。
  final Map<String, DateTime> stamps;

  Map<String, dynamic> toJson() => {
        'createdAt': createdAt.toIso8601String(),
        'mainStaff': mainStaff,
        'subStaff': subStaff,
        'groupName': groupName,
        'stamps': stamps.map((k, v) => MapEntry(k, v.toIso8601String())),
      };

  factory SessionRecord.fromJson(Map<String, dynamic> j) => SessionRecord(
        createdAt: DateTime.parse(j['createdAt']),
        mainStaff: j['mainStaff'],
        subStaff: j['subStaff'],
        groupName: j['groupName'] ?? '',
        stamps: (j['stamps'] as Map).map(
          (k, v) => MapEntry(k as String, DateTime.parse(v as String)),
        ),
      );
}

class TimestampApp extends StatelessWidget {
  const TimestampApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'タイムスタンプ',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: const Color(0xFF1565C0),
        useMaterial3: true,
      ),
      home: const RootPage(),
    );
  }
}

class RootPage extends StatefulWidget {
  const RootPage({super.key});
  @override
  State<RootPage> createState() => _RootPageState();
}

class _RootPageState extends State<RootPage> {
  AppStore? _store;
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) setState(() => _store = AppStore(p));
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = _store;
    if (store == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final pages = [
          RecordTab(store: store),
          StaffTab(store: store),
          StepSettingTab(store: store),
        ];
        return Scaffold(
          body: SafeArea(child: pages[_tab]),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (i) => setState(() => _tab = i),
            destinations: const [
              NavigationDestination(
                  icon: Icon(Icons.timer_outlined),
                  selectedIcon: Icon(Icons.timer),
                  label: '記録'),
              NavigationDestination(
                  icon: Icon(Icons.people_outline),
                  selectedIcon: Icon(Icons.people),
                  label: '職員名'),
              NavigationDestination(
                  icon: Icon(Icons.tune_outlined),
                  selectedIcon: Icon(Icons.tune),
                  label: '設定'),
            ],
          ),
        );
      },
    );
  }
}

// ======================= ① 記録タブ =======================

class RecordTab extends StatelessWidget {
  const RecordTab({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Column(
        children: [
          const _Header(title: 'タイムスタンプ', subtitle: '記録'),
          Container(
            color: const Color(0xFF1565C0),
            child: const TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              indicatorColor: Colors.white,
              tabs: [
                Tab(text: '新規記録'),
                Tab(text: '履歴'),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                NewRecordView(store: store),
                HistoryView(store: store),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

enum _Stage { setup, recording, summary }

class NewRecordView extends StatefulWidget {
  const NewRecordView({super.key, required this.store});
  final AppStore store;
  @override
  State<NewRecordView> createState() => _NewRecordViewState();
}

class _NewRecordViewState extends State<NewRecordView> {
  _Stage _stage = _Stage.setup;
  String? _main;
  String? _sub;
  StepGroup? _group;

  /// ステップ名 -> 打刻時刻。
  final Map<String, DateTime> _stamps = {};

  DateTime _now = DateTime.now();
  Timer? _timer;

  AppStore get store => widget.store;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), duration: const Duration(seconds: 2)),
    );
  }

  // ---- フロー遷移 ----
  void _startRecording(StepGroup g) {
    if (_main == null) {
      _toast('メイン職員を選択してください');
      return;
    }
    setState(() {
      _group = g;
      _stamps.clear();
      _stage = _Stage.recording;
    });
  }

  void _stamp(String step) {
    setState(() => _stamps[step] = DateTime.now());
  }

  void _clearStamp(String step) {
    setState(() => _stamps.remove(step));
  }

  void _backToSetup() {
    setState(() => _stage = _Stage.setup);
  }

  void _save() {
    store.saveRecord(SessionRecord(
      createdAt: DateTime.now(),
      mainStaff: _main!,
      subStaff: _sub ?? '',
      groupName: _group?.name ?? '',
      stamps: _orderedStampsByTime(),
    ));
    _toast('保存しました');
    setState(() {
      _stamps.clear();
      _group = null;
      _stage = _Stage.setup;
    });
  }

  /// 打刻時刻の昇順に並べた Map（サマリー＝時系列）。
  Map<String, DateTime> _orderedStampsByTime() {
    final entries = _stamps.entries.toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    return {for (final e in entries) e.key: e.value};
  }

  @override
  Widget build(BuildContext context) {
    switch (_stage) {
      case _Stage.setup:
        return _buildSetup();
      case _Stage.recording:
        return _buildRecording();
      case _Stage.summary:
        return _buildSummary();
    }
  }

  // ===== 画面1: 職員選択 + フェーズ選択 =====
  Widget _buildSetup() {
    final staff = store.staff;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
      children: [
        const Text('職員を選択',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: _StaffDropdown(
                label: 'メイン',
                value: _main,
                items: staff,
                onChanged: (v) => setState(() => _main = v),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _StaffDropdown(
                label: 'サブ（任意）',
                value: _sub,
                items: staff,
                onChanged: (v) => setState(() => _sub = v),
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        const Text('フェーズを選択',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        const SizedBox(height: 8),
        for (int i = 0; i < store.groups.length; i++) ...[
          _PhaseButton(
            index: i + 1,
            label: store.groups[i].name,
            stepCount: store.groups[i].steps.length,
            enabled: _main != null,
            onPressed: () => _startRecording(store.groups[i]),
          ),
          const SizedBox(height: 12),
        ],
        if (_main == null)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text('※ メイン職員を選択すると開始できます',
                style: TextStyle(color: Colors.grey, fontSize: 13)),
          ),
      ],
    );
  }

  // ===== 画面2: 打刻 =====
  Widget _buildRecording() {
    final g = _group!;
    final remaining = g.steps.where((s) => !_stamps.containsKey(s)).length;
    final allDone = remaining == 0 && g.steps.isNotEmpty;
    final pressed = _orderedStampsByTime();

    return Column(
      children: [
        // ヘッダ（戻る・フェーズ名・職員）
        Container(
          color: const Color(0xFFE3F2FD),
          padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
          child: Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: _backToSetup,
                tooltip: 'フェーズ選択へ',
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(g.name,
                        style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: Color(0xFF1565C0))),
                    Text(
                      '$_main${(_sub != null && _sub!.isNotEmpty) ? ' / $_sub' : ''}',
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        // 現在時刻（ライブ）
        Container(
          width: double.infinity,
          color: const Color(0xFF1565C0),
          padding: const EdgeInsets.symmetric(vertical: 14),
          child: Column(
            children: [
              const Text('現在時刻',
                  style: TextStyle(color: Colors.white70, fontSize: 12)),
              Text(
                _fmtTime(_now),
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 40,
                    fontWeight: FontWeight.bold,
                    fontFeatures: [FontFeature.tabularFigures()]),
              ),
            ],
          ),
        ),
        // ステップボタン一覧
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              for (final step in g.steps)
                _StampButton(
                  step: step,
                  time: _stamps[step],
                  onStamp: () => _stamp(step),
                  onClear: () => _clearStamp(step),
                ),
              const SizedBox(height: 8),
              Text(
                allDone
                    ? '全ステップ完了。記録完了を押してください。'
                    : '残り $remaining ステップ',
                textAlign: TextAlign.center,
                style: TextStyle(
                    color: allDone ? const Color(0xFF2E7D32) : Colors.grey,
                    fontWeight: allDone ? FontWeight.bold : FontWeight.normal),
              ),
            ],
          ),
        ),
        // 記録完了ボタン
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor:
                      allDone ? const Color(0xFF2E7D32) : Colors.grey.shade400,
                ),
                icon: const Icon(Icons.checklist),
                label: Text(allDone
                    ? '記録完了（${pressed.length}件）'
                    : '記録完了（全ステップ打刻後）'),
                onPressed:
                    allDone ? () => setState(() => _stage = _Stage.summary) : null,
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ===== 画面3: サマリー =====
  Widget _buildSummary() {
    final entries = _orderedStampsByTime().entries.toList();
    return Column(
      children: [
        Container(
          color: const Color(0xFF1565C0),
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('サマリー',
                  style: TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.bold)),
              const SizedBox(height: 2),
              Text(
                '${_group?.name ?? ''}　|　$_main'
                '${(_sub != null && _sub!.isNotEmpty) ? ' / $_sub' : ''}',
                style: const TextStyle(color: Colors.white70, fontSize: 13),
              ),
            ],
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              _SummaryTable(entries: entries),
              const SizedBox(height: 16),
              if (entries.length >= 2)
                _DurationSummary(stamps: _orderedStampsByTime()),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const Icon(Icons.edit),
                    label: const Text('修正に戻る'),
                    onPressed: () =>
                        setState(() => _stage = _Stage.recording),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    icon: const Icon(Icons.save),
                    label: const Text('保存'),
                    onPressed: _save,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// フェーズ選択用の大きなボタン。
class _PhaseButton extends StatelessWidget {
  const _PhaseButton({
    required this.index,
    required this.label,
    required this.stepCount,
    required this.enabled,
    required this.onPressed,
  });
  final int index;
  final String label;
  final int stepCount;
  final bool enabled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        style: FilledButton.styleFrom(
          padding: const EdgeInsets.symmetric(vertical: 18),
          alignment: Alignment.centerLeft,
          backgroundColor:
              enabled ? const Color(0xFF1565C0) : Colors.grey.shade300,
        ),
        onPressed: enabled ? onPressed : null,
        child: Row(
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: Colors.white24,
              child: Text('$index',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.bold)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.bold)),
            ),
            Text('$stepCount項目',
                style: const TextStyle(fontSize: 12, color: Colors.white70)),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }
}

/// 打刻画面の1ステップ分のボタン（押すと時刻記録、もう一度で取消）。
class _StampButton extends StatelessWidget {
  const _StampButton({
    required this.step,
    required this.time,
    required this.onStamp,
    required this.onClear,
  });
  final String step;
  final DateTime? time;
  final VoidCallback onStamp;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final done = time != null;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      color: done ? const Color(0xFFE8F5E9) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
        side: BorderSide(
            color: done ? const Color(0xFF66BB6A) : const Color(0xFFBBDEFB),
            width: 1.5),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: done ? null : onStamp,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
          child: Row(
            children: [
              Icon(
                done ? Icons.check_circle : Icons.touch_app,
                color: done ? const Color(0xFF2E7D32) : const Color(0xFF1565C0),
                size: 26,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(step,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.w600)),
              ),
              if (done) ...[
                const Text('記録済み',
                    style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF2E7D32))),
                IconButton(
                  icon: const Icon(Icons.undo, size: 20),
                  tooltip: '取消',
                  onPressed: onClear,
                  padding: const EdgeInsets.only(left: 8),
                  constraints: const BoxConstraints(),
                  visualDensity: VisualDensity.compact,
                ),
              ] else
                const Text('タップで記録',
                    style: TextStyle(color: Colors.grey, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}

/// 添付画像ふうの記録サマリー表（No / 時刻 / 項目名称）。
class _SummaryTable extends StatelessWidget {
  const _SummaryTable({required this.entries});
  final List<MapEntry<String, DateTime>> entries;

  static const _rowColors = [
    Color(0xFFFFFFFF),
    Color(0xFFFDE7EC), // 薄ピンク
    Color(0xFFE6F0FB), // 薄ブルー
    Color(0xFFFFF8E1), // 薄イエロー
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFB0BEC5)),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Column(
        children: [
          // ヘッダ行
          Container(
            decoration: const BoxDecoration(
              color: Color(0xFFECEFF1),
              border: Border(
                  bottom: BorderSide(color: Color(0xFFB0BEC5), width: 1)),
            ),
            child: const Row(
              children: [
                _Cell(
                    width: 48,
                    child: Text('No',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                _Cell(
                    width: 64,
                    child: Text('時刻',
                        style: TextStyle(fontWeight: FontWeight.bold))),
                Expanded(
                  child: _Cell(
                      child: Text('項目名称',
                          style: TextStyle(fontWeight: FontWeight.bold))),
                ),
              ],
            ),
          ),
          // データ行
          for (int i = 0; i < entries.length; i++)
            Container(
              decoration: BoxDecoration(
                color: _rowColors[i % _rowColors.length],
                border: i == entries.length - 1
                    ? null
                    : const Border(
                        bottom: BorderSide(color: Color(0xFFE0E0E0))),
              ),
              child: Row(
                children: [
                  _Cell(
                    width: 48,
                    child: Row(
                      children: [
                        Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: _markerColor(i),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Text('${i + 1}',
                            style: const TextStyle(fontSize: 13)),
                      ],
                    ),
                  ),
                  _Cell(
                    width: 64,
                    child: Text(
                      '${_two(entries[i].value.hour)}:${_two(entries[i].value.minute)}',
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontFeatures: [FontFeature.tabularFigures()]),
                    ),
                  ),
                  Expanded(child: _Cell(child: Text(entries[i].key))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Color _markerColor(int i) {
    const palette = [
      Color(0xFF1565C0),
      Color(0xFFD81B60),
      Color(0xFF2E7D32),
      Color(0xFFF9A825),
      Color(0xFF6A1B9A),
    ];
    return palette[i % palette.length];
  }
}

class _Cell extends StatelessWidget {
  const _Cell({this.width, required this.child});
  final double? width;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
      alignment: Alignment.centerLeft,
      child: child,
    );
  }
}

class _StaffDropdown extends StatelessWidget {
  const _StaffDropdown({
    required this.label,
    required this.value,
    required this.items,
    required this.onChanged,
  });
  final String label;
  final String? value;
  final List<String> items;
  final ValueChanged<String?> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: items.contains(value) ? value : null,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      ),
      items: [
        const DropdownMenuItem(value: null, child: Text('（未選択）')),
        for (final s in items) DropdownMenuItem(value: s, child: Text(s)),
      ],
      onChanged: onChanged,
    );
  }
}

class _DurationSummary extends StatelessWidget {
  const _DurationSummary({required this.stamps});
  final Map<String, DateTime> stamps;

  @override
  Widget build(BuildContext context) {
    final entries = stamps.entries.toList();
    final segments = <_Segment>[];
    for (int i = 1; i < entries.length; i++) {
      segments.add(_Segment(
        label: '${entries[i - 1].key} → ${entries[i].key}',
        duration: entries[i].value.difference(entries[i - 1].value),
      ));
    }
    final total = entries.last.value.difference(entries.first.value);
    final maxMs = segments.isEmpty
        ? 1
        : segments
            .map((s) => s.duration.inMilliseconds)
            .reduce((a, b) => a > b ? a : b);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F5F5),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('所要時間',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text('合計 ${_fmtDuration(total)}',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, color: Color(0xFF1565C0))),
            ],
          ),
          const SizedBox(height: 12),
          for (final s in segments) ...[
            _DurationBar(
                label: s.label,
                duration: s.duration,
                fraction: maxMs == 0 ? 0 : s.duration.inMilliseconds / maxMs),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _DurationBar extends StatelessWidget {
  const _DurationBar({
    required this.label,
    required this.duration,
    required this.fraction,
  });
  final String label;
  final Duration duration;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(label, style: const TextStyle(fontSize: 13))),
            Text(_fmtDuration(duration),
                style:
                    const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: fraction.clamp(0.02, 1.0),
            minHeight: 10,
            backgroundColor: const Color(0xFFE0E0E0),
            valueColor: const AlwaysStoppedAnimation(Color(0xFF42A5F5)),
          ),
        ),
      ],
    );
  }
}

class _Segment {
  _Segment({required this.label, required this.duration});
  final String label;
  final Duration duration;
}

// ---- 履歴 ----

class HistoryView extends StatelessWidget {
  const HistoryView({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    if (store.records.isEmpty) {
      return const Center(
        child: Text('記録がありません', style: TextStyle(color: Colors.grey)),
      );
    }
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: store.records.length,
      itemBuilder: (context, index) {
        final r = store.records[index];
        final entries = r.stamps.entries.toList();
        final total = entries.length >= 2
            ? entries.last.value.difference(entries.first.value)
            : Duration.zero;
        return Card(
          margin: const EdgeInsets.symmetric(vertical: 6),
          child: ExpansionTile(
            title: Text(
              '${r.groupName.isNotEmpty ? '[${r.groupName}] ' : ''}'
              '${r.mainStaff}${r.subStaff.isNotEmpty ? ' / ${r.subStaff}' : ''}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle:
                Text('${_fmtDateTime(r.createdAt)}　合計 ${_fmtDuration(total)}'),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0; i < entries.length; i++)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Row(
                          children: [
                            const Icon(Icons.check_circle,
                                size: 16, color: Color(0xFF1565C0)),
                            const SizedBox(width: 8),
                            Expanded(child: Text(entries[i].key)),
                            Text(_fmtTime(entries[i].value)),
                            if (i > 0) ...[
                              const SizedBox(width: 8),
                              Text(
                                '+${_fmtDuration(entries[i].value.difference(entries[i - 1].value))}',
                                style: const TextStyle(
                                    color: Colors.grey, fontSize: 12),
                              ),
                            ],
                          ],
                        ),
                      ),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('削除'),
                        style:
                            TextButton.styleFrom(foregroundColor: Colors.red),
                        onPressed: () => store.removeRecord(index),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ======================= ② 職員名タブ =======================

class StaffTab extends StatelessWidget {
  const StaffTab({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _Header(title: 'タイムスタンプ', subtitle: '職員名'),
        Expanded(
          child: store.staff.isEmpty
              ? const Center(
                  child:
                      Text('職員が登録されていません', style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: store.staff.length,
                  itemBuilder: (context, index) {
                    final name = store.staff[index];
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFE3F2FD),
                          child: Text(name.isNotEmpty ? name[0] : '?',
                              style: const TextStyle(
                                  color: Color(0xFF1565C0),
                                  fontWeight: FontWeight.bold)),
                        ),
                        title: Text(name),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, size: 20),
                              onPressed: () async {
                                final v = await _editDialog(
                                    context, '職員名を編集', name);
                                if (v != null) store.renameStaff(index, v);
                              },
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete_outline,
                                  size: 20, color: Colors.red),
                              onPressed: () async {
                                final ok = await _confirm(
                                    context, '「$name」を削除しますか？');
                                if (ok) store.removeStaff(index);
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              icon: const Icon(Icons.person_add),
              label: const Text('職員を追加'),
              onPressed: () async {
                final v = await _editDialog(context, '新しい職員名', '');
                if (v != null) store.addStaff(v);
              },
            ),
          ),
        ),
      ],
    );
  }
}

// ======================= ③ イベント設定タブ =======================

class StepSettingTab extends StatelessWidget {
  const StepSettingTab({super.key, required this.store});
  final AppStore store;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const _Header(title: 'タイムスタンプ', subtitle: 'イベント設定'),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE3F2FD),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Text(
                  'フェーズ（記録のまとまり）ごとにイベント（項目）を自由に追加・削除できます。'
                  '「フェーズを新規作成」で、自分たちのワークフローをゼロから登録できます。',
                  style: TextStyle(fontSize: 13, color: Color(0xFF0D47A1)),
                ),
              ),
              for (int gi = 0; gi < store.groups.length; gi++)
                _GroupCard(store: store, gi: gi),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  icon: const Icon(Icons.add),
                  label: const Text('フェーズを新規作成（ゼロから）'),
                  onPressed: () async {
                    final v = await _editDialog(
                        context, '新しいフェーズ名', '',
                        hint: '例：透析中ラウンド、緊急対応 など');
                    if (v != null) store.addGroup(v);
                  },
                ),
              ),
              const SizedBox(height: 32),
            ],
          ),
        ),
      ],
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.store, required this.gi});
  final AppStore store;
  final int gi;

  @override
  Widget build(BuildContext context) {
    final g = store.groups[gi];
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 5),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        // 再描画されても展開状態を保持する。
        key: PageStorageKey('phase_${gi}_${g.name}'),
        leading: const Icon(Icons.folder_outlined, color: Color(0xFF1565C0)),
        title: Text(g.name,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        subtitle: Text('${g.steps.length} イベント',
            style: const TextStyle(fontSize: 12, color: Colors.black54)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 12, 12),
        children: [
          // ---- フェーズ操作 ----
          Row(
            children: [
              TextButton.icon(
                icon: const Icon(Icons.edit, size: 18),
                label: const Text('フェーズ名'),
                onPressed: () async {
                  final v = await _editDialog(context, 'フェーズ名を編集', g.name);
                  if (v != null) store.renameGroup(gi, v);
                },
              ),
              const Spacer(),
              TextButton.icon(
                icon: const Icon(Icons.delete_outline, size: 18),
                label: const Text('フェーズを削除'),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                onPressed: () async {
                  final ok = await _confirm(
                      context, 'フェーズ「${g.name}」を削除しますか？');
                  if (ok) store.removeGroup(gi);
                },
              ),
            ],
          ),
          const Divider(height: 8),
          if (g.steps.isEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('イベントがありません。下のボタンで追加してください。',
                  style: TextStyle(color: Colors.grey, fontSize: 13)),
            ),
          for (int si = 0; si < g.steps.length; si++)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      color: Color(0xFFE3F2FD),
                      shape: BoxShape.circle,
                    ),
                    child: Text('${si + 1}',
                        style: const TextStyle(
                            fontSize: 12, color: Color(0xFF1565C0))),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Text(g.steps[si])),
                  IconButton(
                    icon: const Icon(Icons.edit, size: 18),
                    onPressed: () async {
                      final v = await _editDialog(
                          context, 'イベント名を編集', g.steps[si]);
                      if (v != null) store.renameStep(gi, si, v);
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline,
                        size: 18, color: Colors.red),
                    tooltip: '削除',
                    onPressed: () => store.removeStep(gi, si),
                  ),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              icon: const Icon(Icons.add, size: 18),
              label: const Text('イベントを追加'),
              onPressed: () async {
                final v = await _editDialog(context, '新しいイベント名', '');
                if (v != null) store.addStep(gi, v);
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ======================= 共通ウィジェット =======================

class _Header extends StatelessWidget {
  const _Header({required this.title, required this.subtitle});
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      color: const Color(0xFF1565C0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title,
              style: const TextStyle(
                  color: Colors.white70, fontSize: 13, letterSpacing: 1)),
          const SizedBox(height: 2),
          Text(subtitle,
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

// ======================= ダイアログ / フォーマッタ =======================

Future<String?> _editDialog(
    BuildContext context, String title, String initial,
    {String? hint}) {
  final controller = TextEditingController(text: initial);
  return showDialog<String>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title),
      content: TextField(
        controller: controller,
        autofocus: true,
        decoration: InputDecoration(
            border: const OutlineInputBorder(), hintText: hint),
        onSubmitted: (v) {
          final t = v.trim();
          Navigator.pop(context, t.isEmpty ? null : t);
        },
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル')),
        FilledButton(
          onPressed: () {
            final v = controller.text.trim();
            Navigator.pop(context, v.isEmpty ? null : v);
          },
          child: const Text('保存'),
        ),
      ],
    ),
  );
}

Future<bool> _confirm(BuildContext context, String message) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      content: Text(message),
      actions: [
        TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('キャンセル')),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: Colors.red),
          onPressed: () => Navigator.pop(context, true),
          child: const Text('削除'),
        ),
      ],
    ),
  );
  return r ?? false;
}

String _two(int n) => n.toString().padLeft(2, '0');

// 時刻は分単位で表示する。
String _fmtTime(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}';

String _fmtDateTime(DateTime t) =>
    '${t.year}/${_two(t.month)}/${_two(t.day)} ${_two(t.hour)}:${_two(t.minute)}';

String _fmtDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  final s = d.inSeconds % 60;
  if (h > 0) return '${h}時間${m}分';
  if (m > 0) return '${m}分${s}秒';
  return '${s}秒';
}
