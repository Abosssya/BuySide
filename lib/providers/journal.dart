import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/research_memo.dart';

class JournalProvider extends ChangeNotifier {
  static const String _journalKey = 'saved_research_memos';

  final SharedPreferences _prefs;
  final List<ResearchMemo> _memos;

  JournalProvider(this._prefs, {required List<ResearchMemo> initialMemos})
      : _memos = List<ResearchMemo>.from(initialMemos);

  List<ResearchMemo> get memos => List.unmodifiable(_memos);
  int get count => _memos.length;

  int get bullishCount => _memos.where((m) => m.isBullish).length;
  int get bearishCount => _memos.where((m) => !m.isBullish).length;

  double get averageExpectedReturn {
    if (_memos.isEmpty) return 0.0;
    final total = _memos.fold<double>(
      0.0,
          (sum, m) => sum + m.expectedReturnPct,
    );
    return total / _memos.length;
  }

  /// Restores saved memos from disk before runApp() for the Kill-App-and-Restart test.
  static List<ResearchMemo> loadInitialMemos(SharedPreferences prefs) {
    final raw = prefs.getString(_journalKey);
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map((item) => ResearchMemo.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addMemo(ResearchMemo memo) async {
    _memos.insert(0, memo);
    notifyListeners();
    await _persist();
  }

  Future<ResearchMemo> removeMemoAt(int index) async {
    final removed = _memos.removeAt(index);
    notifyListeners();
    await _persist();
    return removed;
  }

  Future<void> insertMemoAt(int index, ResearchMemo memo) async {
    final safeIndex = index.clamp(0, _memos.length);
    _memos.insert(safeIndex, memo);
    notifyListeners();
    await _persist();
  }

  Future<void> clearAll() async {
    _memos.clear();
    notifyListeners();
    await _persist();
  }

  Future<void> _persist() async {
    final encoded = jsonEncode(_memos.map((m) => m.toJson()).toList());
    await _prefs.setString(_journalKey, encoded);
  }
}