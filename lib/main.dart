import 'package:flutter/foundation.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:go_router/go_router.dart';
import 'package:center_for_biblical_studies/router/app_router.dart';
import 'package:center_for_biblical_studies/router/routes.dart';
import 'package:center_for_biblical_studies/data/controllers/data_controller.dart';
import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_shell_controller.dart';
import 'package:center_for_biblical_studies/services/settings_service.dart';
import 'package:center_for_biblical_studies/supabase/supabase_config.dart';
import 'package:center_for_biblical_studies/utils/cbs_theme.dart';
import 'package:center_for_biblical_studies/core/platform/webview_web_register_stub.dart'
    if (dart.library.html) 'package:center_for_biblical_studies/core/platform/webview_web_register_web.dart'
    as webview_web;
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:get/get.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  webview_web.registerWebViewWebPlatform();
  await Supabase.initialize(
    url: SupabaseConfig.url,
    anonKey: SupabaseConfig.anonKey,
  );
  Get.put(DataController(), permanent: true);
  Get.put(DesktopShellController(), permanent: true);
  // Installed apps open on the splash screen; on the web the address decides.
  final router = createAppRouter(
    initialLocation: kIsWeb ? null : Routes.splash,
  );
  runApp(MyApp(router: router));
}

class MyApp extends StatefulWidget {
  const MyApp({super.key, required this.router});

  final GoRouter router;

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Locale _locale = const Locale('fr');
  ThemeMode _themeMode = ThemeMode.system;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final languageCode = await SettingsService.getLanguage();
    final theme = await SettingsService.getTheme();

    if (mounted) {
      setState(() {
        _locale = Locale(languageCode);
        _themeMode = theme == 'dark'
            ? ThemeMode.dark
            : theme == 'system'
                ? ThemeMode.system
                : ThemeMode.light;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp.router(
      routerDelegate: widget.router.routerDelegate,
      routeInformationParser: widget.router.routeInformationParser,
      routeInformationProvider: widget.router.routeInformationProvider,
      backButtonDispatcher: widget.router.backButtonDispatcher,
      debugShowCheckedModeBanner: false,
      onGenerateTitle: (context) =>
          AppLocalizations.of(context)?.appName ??
          'Center for Biblical Studies',
      theme: CbsTheme.light(),
      darkTheme: CbsTheme.dark(),
      themeMode: _themeMode,
      locale: _locale,
      fallbackLocale: const Locale('fr', ''),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      supportedLocales: const [
        Locale('en', ''),
        Locale('fr', ''),
      ],
    );
  }
}
