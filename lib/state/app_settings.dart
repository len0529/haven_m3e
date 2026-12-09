import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

/// Appearance mode: follow system / light / dark.
enum AppearanceMode { system, light, dark }

/// UI language.
enum AppLanguage { zh, en }

/// A selectable theme seed colour.
class SeedOption {
  const SeedOption(this.label, this.labelEn, this.color);

  final String label;
  final String labelEn;
  final Color color;
}

/// App-wide theme settings; any change rebuilds [M3EMaterialApp] immediately.
class AppSettings extends ChangeNotifier {
  static const List<SeedOption> seeds = <SeedOption>[
    // Low-chroma soft tones: they only drive the card pastels; background and primary stay fixed (see havenScheme).
    SeedOption('鼠尾草', 'Sage', Color(0xFF7FA58A)),
    SeedOption('霧藍', 'Mist', Color(0xFF7E9CB8)),
    SeedOption('陶土', 'Clay', Color(0xFFC4876A)),
    SeedOption('薰衣草', 'Lavender', Color(0xFF9A8FC0)),
    SeedOption('玫瑰', 'Rose', Color(0xFFC08A97)),
    SeedOption('麥穗', 'Wheat', Color(0xFFB8A06A)),
  ];

  final M3EThemeController themeController = M3EThemeController();

  Color _seed = seeds.first.color;
  Color get seed => _seed;
  set seed(Color value) {
    if (value == _seed) return;
    _seed = value;
    notifyListeners();
  }

  bool _dynamicColoring = false;
  bool get dynamicColoring => _dynamicColoring;
  set dynamicColoring(bool value) {
    if (value == _dynamicColoring) return;
    _dynamicColoring = value;
    notifyListeners();
  }

  AppLanguage _language = AppLanguage.en;
  AppLanguage get language => _language;
  set language(AppLanguage value) {
    if (value == _language) return;
    _language = value;
    notifyListeners();
  }

  AppearanceMode _mode = AppearanceMode.system;
  AppearanceMode get mode => _mode;
  set mode(AppearanceMode value) {
    if (value == _mode) return;
    _mode = value;
    switch (value) {
      case AppearanceMode.system:
        themeController.followSystem();
      case AppearanceMode.light:
        themeController.setBrightness(Brightness.light);
      case AppearanceMode.dark:
        themeController.setBrightness(Brightness.dark);
    }
    notifyListeners();
  }

  /// Quick toggle in the app bar: flips between light and dark (leaving "follow system").
  void toggle(Brightness current) {
    mode = current == Brightness.dark ? AppearanceMode.light : AppearanceMode.dark;
  }

  @override
  void dispose() {
    themeController.dispose();
    super.dispose();
  }
}

/// Exposes [AppSettings] to the subtree.
class SettingsScope extends InheritedNotifier<AppSettings> {
  const SettingsScope({super.key, required AppSettings settings, required super.child}) : super(notifier: settings);

  static AppSettings of(BuildContext context) => context.dependOnInheritedWidgetOfExactType<SettingsScope>()!.notifier!;
}
