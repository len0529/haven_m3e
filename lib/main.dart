import 'package:material_3_expressive/material_3_expressive.dart';
import 'package:material_ui/material_ui.dart';

import 'shell.dart';
import 'state/app_settings.dart';
import 'state/home_store.dart';
import 'widgets/always_scrollbar_behavior.dart';
import 'widgets/friendly_error_view.dart';
import 'widgets/haven_palette.dart';
import 'widgets/haven_snackbar_theme.dart';
import 'widgets/haven_themes.dart';

void main() {
  ErrorWidget.builder = (FlutterErrorDetails details) => FriendlyErrorView(details: details);
  runApp(const HavenApp());
}

class HavenApp extends StatefulWidget {
  const HavenApp({super.key});

  @override
  State<HavenApp> createState() => _HavenAppState();
}

class _HavenAppState extends State<HavenApp> with WidgetsBindingObserver {
  final AppSettings _settings = AppSettings();
  final HomeStore _store = HomeStore();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void didChangePlatformBrightness() {
    if (_settings.mode == AppearanceMode.system) setState(() {});
  }

  /// The app picks light/dark itself (see [havenScheme]).
  Brightness get _brightness => switch (_settings.mode) {
    AppearanceMode.light => Brightness.light,
    AppearanceMode.dark => Brightness.dark,
    AppearanceMode.system => WidgetsBinding.instance.platformDispatcher.platformBrightness,
  };

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _settings.dispose();
    _store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild the whole app on any settings change so seed colour and brightness apply live.
    return ListenableBuilder(
      listenable: _settings,
      builder: (BuildContext context, Widget? _) {
        final Brightness brightness = _brightness;
        final bool dynamicColoring = _settings.dynamicColoring;
        final M3EThemeData themed = M3EThemeData(colorScheme: havenScheme(_settings.seed, brightness)).copyWith(
          cardTheme: M3ECardTheme.defaults.copyWith(radius: 28),
          snackBarTheme: const HavenSnackbarTheme(),
          listTheme: M3EListTheme.defaults.copyWith(item: const HavenListItemTheme()),
          appBarTheme: const HavenAppBarTheme(),
          // BunPod-style large pill chips.
          chipTheme: const M3EChipTheme(height: 44, cornerRadius: 22, iconSize: 20, avatarSize: 28, avatarRadius: 14),
          // Google Sans Flex (variable) app-wide: opsz follows the type size and wght follows the weight,
          // so small text opens up and large text tightens. Flex has no CJK; that falls back to the system font.
          fontFamily: 'HavenSans',
          fontFamilyFallback: const <String>['PingFang TC', 'Noto Sans TC'],
          // Title roles (display/headline/title) get slightly rounded corners (ROND 40) to match M3E's
          // round shapes; body and label text stay square so small text stays crisp.
          variableFont: const M3EVariableFontConfig(emphasizedGrad: 0, rond: 40),
        );
        final M3EThemeData data = themed.copyWith(typography: havenTypography(themed.typography));
        final bool en = _settings.language == AppLanguage.en;
        return SettingsScope(
          settings: _settings,
          child: HomeScope(
            store: _store,
            child: M3EMaterialApp(
              title: 'Haven',
              locale: en ? const Locale('en') : const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
              supportedLocales: const <Locale>[
                Locale('en'),
                Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant'),
              ],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              debugShowCheckedModeBanner: false,
              drawUnderSystemBars: true,
              scrollBehavior: const AlwaysScrollbarBehavior(),
              data: data,
              // In dark mode the Material theme uses the same warm scheme instead of a seed-recomputed one.
              darkTheme: data.toThemeData(),
              // Only dynamic colour uses the package's automatic brightness; otherwise it's baked into data.
              autoTheming: dynamicColoring && _settings.mode == AppearanceMode.system,
              initialTheme: dynamicColoring ? brightness : null,
              dynamicColoring: dynamicColoring,
              controller: dynamicColoring ? _settings.themeController : null,
              home: const HavenShell(),
            ),
          ),
        );
      },
    );
  }
}
