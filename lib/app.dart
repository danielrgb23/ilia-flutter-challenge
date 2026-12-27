import 'package:material_ui/material_ui.dart';

import 'core/config/app_config.dart';
import 'core/theme/app_theme.dart';
import 'presentation/home/home_screen.dart';

class CineCatalogoApp extends StatelessWidget {
  const CineCatalogoApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: AppConfig.appTitle,
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    locale: const Locale('pt', 'BR'),
    supportedLocales: const [Locale('pt', 'BR')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    home: const HomeScreen(),
  );
}
