import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'theme/vektor_theme.dart';
import 'state/vektor_controller.dart';
import 'screens/workbench_screen.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const VektorApp());
}

class VektorApp extends StatelessWidget {
  const VektorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => VektorController()..initialize(),
      child: MaterialApp(
        title: 'Vektor',
        debugShowCheckedModeBanner: false,
        theme: VektorTheme.lightTheme(),
        home: const WorkbenchScreen(),
      ),
    );
  }
}
