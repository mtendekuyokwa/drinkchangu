import 'package:flutter/material.dart';
import 'package:imosys_flutter_package/imosys_flutter_package.dart';

// TODO: replace with the real API base URL.
const String apiBaseUrl = 'https://api.example.com';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  ImosysConfig.setBaseUrl(apiBaseUrl);

  runApp(
    ImosysAppWrapper(
      config: ImosysConfig(
        defaultFontSize: 14,
        defaultFontColor: Colors.black87,
        primaryColor: Colors.deepPurple,
        defaultHorizontalPadding: 16,
        defaultVerticalPadding: 12,
        defaultHorizontalMargin: 16,
        defaultVerticalMargin: 8,
        defaultContainerRadius: 12,
        primaryButtonBackgroundColor: Colors.deepPurple,
        primaryButtonTextColor: Colors.white,
        circularProgressColor: Colors.deepPurple,
      ),
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    final config = ImosysAppWrapper.of(context);
    return MaterialApp(
      title: 'Drinkchangu',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: config.primaryColor),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const ImosysTextWidget(text: 'Hello, Imosys!'),
              const SizedBox(height: 16),
              ImosysButton(
                text: 'Get started',
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
  }
}
