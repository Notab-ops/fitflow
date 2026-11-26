import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'activity_session.dart';

class SessionRepository extends ChangeNotifier {
  factory SessionRepository() => instance;
  static final SessionRepository instance = SessionRepository._internal();
  SessionRepository._internal();

  static const _key = 'fitflow.sessions.v1';

  Future<List<ActivitySession>> loadAll() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return list
          .map((e) => ActivitySession.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> save(ActivitySession session) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await loadAll();
    await prefs.setString(
      _key,
      jsonEncode([...all, session].map((s) => s.toJson()).toList()),
    );
    notifyListeners();
  }

  Future<void> delete(String id) async {
    final prefs = await SharedPreferences.getInstance();
    final all = await loadAll();
    final filtered = all.where((s) => s.id != id).toList();
    await prefs.setString(
      _key,
      jsonEncode(filtered.map((s) => s.toJson()).toList()),
    );
    notifyListeners();
  }
}