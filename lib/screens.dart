import 'dart:async';

import 'package:flutter/material.dart';

import 'controller.dart';
import 'notification_service.dart';

String fmtTime(String t) {
  final p = t.split(':');
  final h = int.parse(p[0]);
  final suffix = h >= 12 ? 'م' : 'ص';
  final h12 = h % 12 == 0 ? 12 : h % 12;
  return '$h12:${p[1]} $suffix';
}

String planLabel(int d) {
  switch (d) {
    case 7:
      return 'أسبوع';
    case 14:
      return 'أسبوعان';
    case 30:
      return 'شهر';
    case 90:
      return '3 أشهر';
    case 180:
      return '6 أشهر';
    case 365:
      return 'سنة';
    default:
      return '$d يوم';
  }
}

Future<bool> confirmDialog(
  BuildContext context,
  String title,
  String body, {
  String yes = 'تأكيد',
}) async {
  final r = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('إلغاء'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(yes),
        ),
      ],
    ),
  );
  return r ?? false;
}

/// ---------------------------------------------------------------------------
/// اختيار الخطة
/// ---------------------------------------------------------------------------
class PlanPickerScreen extends StatelessWidget {
  final HabitController c;
  final bool changing;
  const PlanPickerScreen({super.key, required this.c, this.changing = false});

  static const presets = [7, 14, 30, 90, 180, 365];

  Future<void> _choose(BuildContext context, int days) async {
    if (changing) {
      final ok = await confirmDialog(
        context,
        'تغيير الخطة',
        'سيبدأ العد من جديد بالخطة الجديدة. هل أنت متأكد؟',
      );
      if (!ok) return;
    }
    await NotificationService.requestPermission();
    await c.startPlan(days);
    if (changing && context.mounted) Navigator.pop(context);
  }

  Future<void> _custom(BuildContext context) async {
    final ctrl = TextEditingController();
    final days = await showDialog<int>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('خطة مخصصة'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'عدد الأيام',
            hintText: 'مثال: 45',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () {
              final v = int.tryParse(ctrl.text.trim());
              if (v != null && v > 0 && v <= 3650) Navigator.pop(ctx, v);
            },
            child: const Text('ابدأ'),
          ),
        ],
      ),
    );
    if (days != null && context.mounted) await _choose(context, days);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(changing ? 'تغيير الخطة' : 'اختر خطتك')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (!changing)
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Text(
                'مرحبًا بك في «عادة» 🌱\nاختر المدة التي تريد الالتزام بها. '
                'إذا انتكست ستبدأ الخطة من جديد، وسنذكّرك ونحفّزك في الأوقات التي تحددها.',
                style: TextStyle(fontSize: 16, height: 1.6),
              ),
            ),
          for (final d in presets)
            Card(
              child: ListTile(
                leading: const Icon(Icons.flag_outlined),
                title: Text(planLabel(d)),
                subtitle: Text('$d يوم'),
                trailing: const Icon(Icons.chevron_left),
                onTap: () => _choose(context, d),
              ),
            ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.tune),
              title: const Text('مدة مخصصة'),
              subtitle: const Text('حدد عدد الأيام بنفسك'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => _custom(context),
            ),
          ),
        ],
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// الشاشة الرئيسية
/// ---------------------------------------------------------------------------
class HomeScreen extends StatefulWidget {
  final HabitController c;
  const HomeScreen({super.key, required this.c});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late String _quote;
  Timer? _timer;

  HabitController get c => widget.c;

  @override
  void initState() {
    super.initState();
    _quote = c.randomMessage();
    _timer = Timer.periodic(const Duration(seconds: 30), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _relapse() async {
    final ok = await confirmDialog(
      context,
      'تسجيل انتكاسة',
      'لا بأس، السقوط ليس النهاية والمهم أنك تنهض من جديد. '
          'ستبدأ الخطة من الصفر.\n\nهل تريد المتابعة؟',
      yes: 'نعم، ابدأ من جديد',
    );
    if (!ok) return;
    await c.relapse();
    setState(() => _quote = c.randomMessage());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('بداية جديدة بإذن الله. أنت تستطيع 🌱')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('عادة'),
            actions: [
              IconButton(
                icon: const Icon(Icons.settings_outlined),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => SettingsScreen(c: c)),
                ),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (c.completed) _completedCard(context) else _ring(cs),
              const SizedBox(height: 16),
              Card(
                color: cs.secondaryContainer,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          _quote,
                          style: const TextStyle(fontSize: 17, height: 1.6),
                        ),
                      ),
                      IconButton(
                        tooltip: 'رسالة أخرى',
                        icon: const Icon(Icons.refresh),
                        onPressed: () =>
                            setState(() => _quote = c.randomMessage()),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: _stat('أفضل سلسلة',
                        '${c.bestStreak > c.currentDays ? c.bestStreak : c.currentDays} يوم'),
                  ),
                  Expanded(child: _stat('عدد الانتكاسات', '${c.relapses}')),
                ],
              ),
              const SizedBox(height: 24),
              if (!c.completed)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: cs.error,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('انتكست؟ ابدأ من جديد'),
                  onPressed: _relapse,
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _ring(ColorScheme cs) {
    return Column(
      children: [
        const SizedBox(height: 8),
        SizedBox(
          width: 220,
          height: 220,
          child: Stack(
            alignment: Alignment.center,
            children: [
              SizedBox.expand(
                child: CircularProgressIndicator(
                  value: c.progress,
                  strokeWidth: 12,
                  strokeCap: StrokeCap.round,
                  backgroundColor: cs.surfaceContainerHighest,
                ),
              ),
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${c.currentDays}',
                    style: const TextStyle(
                        fontSize: 64, fontWeight: FontWeight.bold),
                  ),
                  const Text('يوم من الالتزام', style: TextStyle(fontSize: 16)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'باقي ${c.remainingDays} يوم على هدف ${planLabel(c.planDays)}',
          style: const TextStyle(fontSize: 16),
        ),
      ],
    );
  }

  Widget _completedCard(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.emoji_events, size: 72, color: Colors.amber),
            const SizedBox(height: 12),
            Text(
              'مبروك! أتممت خطة ${planLabel(c.planDays)} 🎉',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'إنجاز عظيم يستحق الفخر. يمكنك الآن البدء بهدف أطول للحفاظ على تقدمك.',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => PlanPickerScreen(c: c, changing: true),
                ),
              ),
              child: const Text('ابدأ هدفًا جديدًا'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            Text(value,
                style:
                    const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(label),
          ],
        ),
      ),
    );
  }
}

/// ---------------------------------------------------------------------------
/// الإعدادات
/// ---------------------------------------------------------------------------
class SettingsScreen extends StatelessWidget {
  final HabitController c;
  const SettingsScreen({super.key, required this.c});

  Future<void> _addTime(BuildContext context) async {
    final t = await showTimePicker(
      context: context,
      initialTime: const TimeOfDay(hour: 20, minute: 0),
    );
    if (t != null) await c.addTime(t);
  }

  Future<void> _addMessage(BuildContext context) async {
    final ctrl = TextEditingController();
    final text = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('رسالة تحفيزية جديدة'),
        content: TextField(
          controller: ctrl,
          maxLines: 3,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'اكتب رسالة تحفّزك أنت...',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, ctrl.text),
            child: const Text('إضافة'),
          ),
        ],
      ),
    );
    if (text != null) await c.addMessage(text);
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(title: const Text('الإعدادات')),
          body: ListView(
            children: [
              SwitchListTile(
                title: const Text('تفعيل الإشعارات'),
                subtitle: const Text('رسائل تحفيز وتذكير في الأوقات المحددة'),
                value: c.notificationsEnabled,
                onChanged: (v) async {
                  if (v) await NotificationService.requestPermission();
                  await c.setNotificationsEnabled(v);
                },
              ),
              ListTile(
                leading: const Icon(Icons.notifications_active_outlined),
                title: const Text('إرسال إشعار تجريبي'),
                onTap: () async {
                  await NotificationService.requestPermission();
                  await NotificationService.showTest(c.randomMessage());
                },
              ),
              const Divider(),
              ListTile(
                title: const Text('أوقات التذكير',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('حتى 6 أوقات في اليوم'),
                trailing: IconButton(
                  icon: const Icon(Icons.add_alarm),
                  onPressed: () => _addTime(context),
                ),
              ),
              for (final t in c.times)
                ListTile(
                  leading: const Icon(Icons.access_time),
                  title: Text(fmtTime(t)),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => c.removeTime(t),
                  ),
                ),
              const Divider(),
              ListTile(
                title: const Text('رسائلي التحفيزية',
                    style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: const Text('تُضاف إلى الرسائل الافتراضية'),
                trailing: IconButton(
                  icon: const Icon(Icons.add_comment_outlined),
                  onPressed: () => _addMessage(context),
                ),
              ),
              for (final m in c.customMessages)
                ListTile(
                  title: Text(m),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () => c.removeMessage(m),
                  ),
                ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.swap_horiz),
                title: const Text('تغيير الخطة'),
                subtitle: Text('الخطة الحالية: ${planLabel(c.planDays)}'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => PlanPickerScreen(c: c, changing: true),
                  ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}
