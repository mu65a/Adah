import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'controller.dart';
import 'notification_service.dart';
import 'screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.init();
  final controller = HabitController();
  await controller.load();
  runApp(HabitApp(controller: controller));
}

class HabitApp extends StatefulWidget {
  final HabitController controller;
  const HabitApp({super.key, required this.controller});

  @override
  State<HabitApp> createState() => _HabitAppState();
}

class _HabitAppState extends State<HabitApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// عند العودة للتطبيق نجدد نافذة الإشعارات (30 يومًا قادمة).
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      widget.controller.reschedule();
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'عادة',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2E7D6B),
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF2E7D6B),
        brightness: Brightness.dark,
      ),
      home: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) => widget.controller.hasPlan
            ? HomeScreen(c: widget.controller)
            : PlanPickerScreen(c: widget.controller),
      ),
    );
  }
}
