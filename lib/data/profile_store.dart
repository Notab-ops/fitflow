import 'package:shared_preferences/shared_preferences.dart';

class ProfileStore {
  static const _nameKey = 'fitflow.profile.name';
  static const _goalKey = 'fitflow.profile.goal';
  static const _bioKey  = 'fitflow.profile.requireBio';

  Future<String> name() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_nameKey) ?? 'Atleta FitFlow';
  }

  Future<void> setName(String v) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_nameKey, v.trim());
  }

  Future<int> dailyGoal() async {
    final p = await SharedPreferences.getInstance();
    return p.getInt(_goalKey) ?? 10000;
  }

  Future<void> setDailyGoal(int v) async {
    final p = await SharedPreferences.getInstance();
    await p.setInt(_goalKey, v);
  }

  Future<bool> requireBiometric() async {
    final p = await SharedPreferences.getInstance();
    return p.getBool(_bioKey) ?? false;
  }

  Future<void> setRequireBiometric(bool v) async {
    final p = await SharedPreferences.getInstance();
    await p.setBool(_bioKey, v);
  }
}