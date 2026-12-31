import 'package:flutter/material.dart';
import 'screens/home_screen.dart';
import 'state/editor_controller.dart';
import 'theme/app_theme.dart';

void main() {
  runApp(const EditFastFreeApp());
}

class EditFastFreeApp extends StatefulWidget {
  const EditFastFreeApp({super.key});

  @override
  State<EditFastFreeApp> createState() => _EditFastFreeAppState();
}

class _EditFastFreeAppState extends State<EditFastFreeApp> {
  final EditorController _controller = EditorController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'قصة',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme(),
      builder: (context, child) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: HomeScreen(controller: _controller),
    );
  }
}
