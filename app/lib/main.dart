import 'package:flutter/material.dart';

import 'model.dart';
import 'ui/colors.dart';
import 'ui/shell.dart';

export 'data/sample.dart' show sampleSummary;

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FmApp());
  model.init(); // reads the saved figures, then the bank messages if allowed
}

class FmApp extends StatelessWidget {
  const FmApp({super.key});

  @override
  Widget build(BuildContext context) => MaterialApp(
        title: 'Finance Manager',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(useMaterial3: true, colorSchemeSeed: incomeColor),
        darkTheme: ThemeData(useMaterial3: true, colorSchemeSeed: incomeColor, brightness: Brightness.dark),
        home: const Shell(),
      );
}

