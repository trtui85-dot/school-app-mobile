import 'package:flutter/material.dart';

import '../../core/api_client.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../widgets/ui.dart';

class ExamScheduleScreen extends StatefulWidget {
  const ExamScheduleScreen({super.key});
  @override
  State<ExamScheduleScreen> createState() => _ExamScheduleScreenState();
}

class _ExamScheduleScreenState extends State<ExamScheduleScreen> {
  List<Map<String, dynamic>>? _sections;
  Map<String, dynamic>? _selected;
  List<Map<String, dynamic>> _schedules = [];

  @override
  void initState() { super.initState(); _loadSections(); }

  Future<void> _loadSections() async {
    final data = await ApiClient.instance.get('/api/public/sections', useCache: false);
    if (mounted) setState(() => _sections = asMapList(data['sections']));
  }

  Future<void> _select(Map<String, dynamic> section) async {
    final data = await ApiClient.instance.get('/api/public/exam-schedules?sectionId=${section['id']}', useCache: false);
    if (mounted) setState(() { _selected = section; _schedules = asMapList(data['schedules']); });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.zinc50,
    appBar: AppBar(backgroundColor: Colors.white, title: Text(tr('جدول الامتحانات'), style: AppText.h2)),
    body: _selected == null ? _picker() : _results(),
  );

  Widget _picker() => _sections == null ? const AppSpinner() : ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text(tr('اختر قسمك لعرض جدول الامتحان'), style: AppText.h2),
      const SizedBox(height: 14),
      ..._sections!.map((section) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: AppCard(padding: EdgeInsets.zero, child: InkWell(
          onTap: () => _select(section),
          child: Padding(padding: const EdgeInsets.all(16), child: Row(children: [
            const Icon(Icons.event_note_outlined, color: AppColors.ok), const SizedBox(width: 12),
            Expanded(child: Text(asStr(section['name']), style: AppText.title)),
            const Icon(Icons.chevron_left, color: AppColors.zinc400),
          ])),
        )),
      )),
    ],
  );

  Widget _results() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      TextButton.icon(onPressed: () => setState(() => _selected = null), icon: const Icon(Icons.arrow_back), label: Text(tr('تغيير القسم'))),
      if (_schedules.isEmpty) AppCard(child: AppEmpty(title: tr('لا يوجد جدول امتحان متاح لهذا القسم'))),
      ..._schedules.map((schedule) => AppCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(asStr(schedule['title']), style: AppText.h2),
        const SizedBox(height: 10),
        ...asMapList(schedule['entries']).map((entry) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 7),
          child: Row(children: [
            SizedBox(width: 82, child: Text(asStr(entry['day']), style: AppText.label)),
            Expanded(child: Text(asStr(entry['date']), style: AppText.small)),
            Expanded(flex: 2, child: Text(asStr(entry['subject']), style: AppText.title)),
          ]),
        )),
      ]))),
    ],
  );
}
