import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/providers.dart';

Future<void> showSettingsSheet(BuildContext context) =>
    showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) => const SettingsSheet());

class SettingsSheet extends ConsumerWidget {
  const SettingsSheet({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);
    final controller = ref.read(settingsProvider.notifier);
    final scheme = Theme.of(context).colorScheme;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 0, 22, 22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ajustes', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 18),
            const Text('Apariencia', style: TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<ThemeMode>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: ThemeMode.system, icon: Icon(Icons.brightness_auto_rounded), label: Text('Auto')),
                  ButtonSegment(value: ThemeMode.light, icon: Icon(Icons.light_mode_rounded), label: Text('Claro')),
                  ButtonSegment(value: ThemeMode.dark, icon: Icon(Icons.dark_mode_rounded), label: Text('Oscuro')),
                ],
                selected: {settings.themeMode},
                onSelectionChanged: (s) => controller.setThemeMode(s.first),
              ),
            ),
            const SizedBox(height: 22),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Recordatorio diario', style: TextStyle(fontWeight: FontWeight.w700)),
              subtitle: Text(
                'Te cuento qué tienes pendiente y qué sigue en tus metas',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
              value: settings.remindersOn,
              onChanged: (v) => controller.setReminders(on: v),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              enabled: settings.remindersOn,
              leading: const Icon(Icons.schedule_rounded),
              title: const Text('Hora del recordatorio'),
              trailing: Text(
                '${settings.digestHour.toString().padLeft(2, '0')}:00',
                style: TextStyle(fontWeight: FontWeight.w800, color: scheme.primary, fontSize: 16),
              ),
              onTap: () async {
                final t = await showTimePicker(
                  context: context,
                  initialTime: TimeOfDay(hour: settings.digestHour, minute: 0),
                );
                if (t != null) controller.setReminders(hour: t.hour);
              },
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.notifications_active_rounded),
              title: const Text('Probar recordatorio ahora'),
              onTap: () async {
                final scheduler = ref.read(reminderSchedulerProvider);
                await scheduler.requestPermission();
                await scheduler.showNow(ref.read(tasksProvider).value ?? const []);
              },
            ),
          ],
        ),
      ),
    );
  }
}
