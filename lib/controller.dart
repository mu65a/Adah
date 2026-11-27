import 'dart:math';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'notification_service.dart';

/// رسائل تحفيزية افتراضية. صياغتها عامة ومحايدة حتى لا تُحرج المستخدم
/// إن ظهرت على شاشة القفل.
const List<String> defaultMessages = [
  'أنت أقوى من رغبتك اللحظية. استمر 💪',
  'كل يوم تصمد فيه هو انتصار حقيقي.',
  'تذكّر لماذا بدأت، وتذكّر كم تقدمت.',
  'الرغبة موجة، تعلو ثم تنخفض. اصبر قليلًا وستمر.',
  'اشغل نفسك الآن: امشِ قليلًا، اشرب ماءً، أو اغسل وجهك.',
  'حريتك أغلى من متعة لحظة عابرة.',
  'لا تكسر سلسلتك. أنت قريب من هدفك.',
  'قرارك اليوم يصنع الشخص الذي ستكونه غدًا.',
  'القوة ليست في عدم الشعور بالرغبة، بل في عدم الاستسلام لها.',
  'غيّر مكانك الآن، وابتعد عن الجوال والعزلة.',
  'صلّ ركعتين أو اذكر الله، فالقلب يطمئن بذكره.',
  'تحدث مع صديق أو مارس الرياضة، فالحركة تطفئ الرغبة.',
  'كل نفس من الصبر يقرّبك من النسخة الأفضل منك.',
  'أنت لست وحدك، والكثيرون تجاوزوا هذه المعركة. وأنت منهم.',
  'ركّز على هدفك الكبير، فهو يستحق الصبر.',
];

class HabitController extends ChangeNotifier {
  int planDays = 0;
  DateTime? startDate;
  List<String> times = ['09:00', '15:00', '21:00'];
  List<String> customMessages = [];
  int relapses = 0;
  int bestStreak = 0;
  bool notificationsEnabled = true;

  bool get hasPlan => planDays > 0 && startDate != null;

  Duration get elapsed =>
      hasPlan ? DateTime.now().difference(startDate!) : Duration.zero;

  int get currentDays => elapsed.inDays;

  bool get completed => hasPlan && elapsed.inMinutes >= planDays * 1440;

  int get remainingDays {
    if (!hasPlan) return 0;
    final left = ((planDays * 1440 - elapsed.inMinutes) / 1440).ceil();
    return left.clamp(0, planDays);
  }

  double get progress =>
      hasPlan ? (elapsed.inMinutes / (planDays * 1440)).clamp(0.0, 1.0) : 0.0;

  List<String> get allMessages => [...defaultMessages, ...customMessages];

  String randomMessage() => allMessages[Random().nextInt(allMessages.length)];

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    planDays = p.getInt('planDays') ?? 0;
    final s = p.getString('start');
    startDate = s == null ? null : DateTime.tryParse(s);
    times = p.getStringList('times') ?? times;
    customMessages = p.getStringList('custom') ?? [];
    relapses = p.getInt('relapses') ?? 0;
    bestStreak = p.getInt('best') ?? 0;
    notificationsEnabled = p.getBool('notif') ?? true;
    notifyListeners();
    await reschedule();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setInt('planDays', planDays);
    if (startDate != null) {
      await p.setString('start', startDate!.toIso8601String());
    } else {
      await p.remove('start');
    }
    await p.setStringList('times', times);
    await p.setStringList('custom', customMessages);
    await p.setInt('relapses', relapses);
    await p.setInt('best', bestStreak);
    await p.setBool('notif', notificationsEnabled);
  }

  Future<void> reschedule() {
    return NotificationService.reschedule(
      enabled: notificationsEnabled,
      planDays: planDays,
      startDate: startDate,
      times: times,
      messages: allMessages,
    );
  }

  Future<void> _commit() async {
    notifyListeners();
    await _save();
    await reschedule();
  }

  /// بدء خطة جديدة (أو تغيير الخطة الحالية) والعد من الصفر.
  Future<void> startPlan(int days) async {
    if (hasPlan) bestStreak = max(bestStreak, currentDays);
    planDays = days;
    startDate = DateTime.now();
    await _commit();
  }

  /// عند الفشل: تعود الخطة من البداية.
  Future<void> relapse() async {
    if (!hasPlan) return;
    bestStreak = max(bestStreak, currentDays);
    relapses++;
    startDate = DateTime.now();
    await _commit();
  }

  Future<void> setNotificationsEnabled(bool v) async {
    notificationsEnabled = v;
    await _commit();
  }

  Future<void> addTime(TimeOfDay t) async {
    final s =
        '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
    if (times.contains(s) || times.length >= 6) return;
    times = [...times, s]..sort();
    await _commit();
  }

  Future<void> removeTime(String t) async {
    times = times.where((e) => e != t).toList();
    await _commit();
  }

  Future<void> addMessage(String m) async {
    final text = m.trim();
    if (text.isEmpty) return;
    customMessages = [...customMessages, text];
    await _commit();
  }

  Future<void> removeMessage(String m) async {
    customMessages = customMessages.where((e) => e != m).toList();
    await _commit();
  }
}
