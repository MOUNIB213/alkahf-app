import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' show ThemeMode;
import 'package:shared_preferences/shared_preferences.dart';

import '../core/design/motion.dart';

/// تُستبدل بالنسخة الحقيقية في main قبل بناء أي شاشة.
final prefsProvider = Provider<SharedPreferences>(
  (_) => throw StateError('prefsProvider'),
);

class Settings {
  const Settings({
    this.theme = ThemeMode.system,
    this.reduceMotion = false,
    this.introSeen = false,
    this.hiddenKinds = const {},
  });
  final ThemeMode theme;
  final bool reduceMotion, introSeen;

  /// أنواع الإشعارات التي أوقفها صاحب الهاتف: social | message | story | call.
  final Set<String> hiddenKinds;

  Settings copyWith({
    ThemeMode? theme,
    bool? reduceMotion,
    bool? introSeen,
    Set<String>? hiddenKinds,
  }) => Settings(
    theme: theme ?? this.theme,
    reduceMotion: reduceMotion ?? this.reduceMotion,
    introSeen: introSeen ?? this.introSeen,
    hiddenKinds: hiddenKinds ?? this.hiddenKinds,
  );
}

/// إعدادات هذا الهاتف وحده؛ لا تُرسل إلى الخادم.
class SettingsNotifier extends Notifier<Settings> {
  SharedPreferences get _prefs => ref.read(prefsProvider);

  @override
  Settings build() {
    final p = ref.watch(prefsProvider);
    final s = Settings(
      theme: ThemeMode.values.firstWhere(
        (m) => m.name == p.getString('theme_mode'),
        orElse: () => ThemeMode.system,
      ),
      reduceMotion: p.getBool('reduce_motion') ?? false,
      introSeen: p.getBool('intro_seen') ?? false,
      hiddenKinds: {...?p.getStringList('hidden_kinds')},
    );
    CaveMotion.reduce.value = s.reduceMotion;
    return s;
  }

  void setTheme(ThemeMode mode) {
    _prefs.setString('theme_mode', mode.name);
    state = state.copyWith(theme: mode);
  }

  void setReduceMotion(bool on) {
    _prefs.setBool('reduce_motion', on);
    CaveMotion.reduce.value = on;
    state = state.copyWith(reduceMotion: on);
  }

  void finishIntro() {
    _prefs.setBool('intro_seen', true);
    state = state.copyWith(introSeen: true);
  }

  void setKind(String kind, bool shown) {
    final next = {...state.hiddenKinds};
    shown ? next.remove(kind) : next.add(kind);
    _prefs.setStringList('hidden_kinds', next.toList());
    state = state.copyWith(hiddenKinds: next);
  }
}

final settingsProvider = NotifierProvider<SettingsNotifier, Settings>(
  SettingsNotifier.new,
);
