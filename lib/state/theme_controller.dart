import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../core/palette.dart';

/// Holds the palette and the light or dark choice, and remembers them.
class ThemeController extends ChangeNotifier {
  ThemeController(this._prefs) {
    final saved = _prefs.getString(_paletteKey);
    if (saved != null) {
      final cut = saved.lastIndexOf('|');
      _palette = Palette.decode(saved.substring(cut + 1), name: cut > 0 ? saved.substring(0, cut) : 'My colours') ??
          Palette.mulberry;
    }
    _mode = ThemeMode.values.asNameMap()[_prefs.getString(_modeKey)] ?? ThemeMode.system;
  }

  static const _paletteKey = 'manix.palette';
  static const _modeKey = 'manix.mode';

  final SharedPreferences _prefs;
  Palette _palette = Palette.mulberry;
  ThemeMode _mode = ThemeMode.system;

  Palette get palette => _palette;
  ThemeMode get mode => _mode;

  void setPalette(Palette p) {
    if (p == _palette) return;
    _palette = p;
    _prefs.setString(_paletteKey, '${p.name}|${p.encode()}');
    notifyListeners();
  }

  void setMode(ThemeMode m) {
    if (m == _mode) return;
    _mode = m;
    _prefs.setString(_modeKey, m.name);
    notifyListeners();
  }

  void reset() {
    setPalette(Palette.mulberry);
    setMode(ThemeMode.system);
  }
}
