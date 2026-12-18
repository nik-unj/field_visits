import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/visit.dart';

/// Visits and the signal switch, both kept on the device.
class VisitStore {
  static const _visitsKey = 'visits.v1';
  static const _signalKey = 'signal.online';
  final SharedPreferences _prefs;

  VisitStore(this._prefs);

  /// Remembered so a restart still looks offline if the switch was off.
  bool get hasSignal => _prefs.getBool(_signalKey) ?? true;

  /// Loads all visits from the store.
  List<Visit> loadAll() {
    final raw = _prefs.getString(_visitsKey);
    if (raw == null || raw.isEmpty) {
      return [];
    }

    final decoded = jsonDecode(raw) as List<dynamic>;
    return [
      for (final item in decoded)
        Visit.fromJson((item as Map).cast<String, dynamic>()),
    ];
  }

  /// Saves all visits to the store.
  Future<void> saveAll(List<Visit> visits) async {
    final encoded = jsonEncode([for (final visit in visits) visit.toJson()]);
    await _prefs.setString(_visitsKey, encoded);
  }

  /// Sets the signal state.
  Future<void> setSignal(bool online) async {
    await _prefs.setBool(_signalKey, online);
  }
}
