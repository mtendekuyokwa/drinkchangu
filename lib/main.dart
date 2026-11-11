import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:imosys_flutter_package/imosys_flutter_package.dart';
import 'package:provider/provider.dart';

import 'common/functions/api_client.dart';
import 'common/functions/app_services.dart';
import 'constants/app_sizes.dart';
import 'constants/app_theme.dart';
import 'constants/fonts.dart';
import 'constants/strings.dart';
import 'feature_login/providers/session_provider.dart';
import 'feature_login/widgets/session_gate.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle.dark);
  final services = await AppServices.start();
  runApp(DrinkchanguApp(services: services));
}

class DrinkchanguApp extends StatelessWidget {
  const DrinkchanguApp({super.key, required this.services});

  final AppServices services;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AppServices>.value(value: services),
        Provider<ApiClient>.value(value: services.api),
        ChangeNotifierProvider(
          create: (_) => SessionProvider(
            auth: services.auth,
            api: services.api,
            push: services.push,
          )..start(),
        ),
      ],
      child: ImosysAppWrapper(
        config: ImosysConfig(
          defaultFontSize: 15,
          defaultFontFamily: Fonts.interTight,
          defaultFontColor: AppTheme.ink,
          primaryColor: AppTheme.ink,
          defaultHorizontalPadding: AppSizes.gutter,
          defaultVerticalPadding: AppSizes.section,
          defaultHorizontalMargin: AppSizes.gutter,
          defaultVerticalMargin: AppSizes.section,
          defaultContainerRadius: AppSizes.radiusOption,
          primaryButtonBackgroundColor: AppTheme.ink,
          primaryButtonTextColor: AppTheme.card,
          circularProgressColor: AppTheme.ink,
          themeMode: ThemeMode.light,
          semanticColors: const ImosysSemanticColors(
            background: AppTheme.canvas,
            surface: AppTheme.card,
            onSurface: AppTheme.ink,
          ),
        ),
        child: MaterialApp(
          title: Strings.appName,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          themeMode: ThemeMode.light,
          home: const SessionGate(),
        ),
      ),
    );
  }
}
