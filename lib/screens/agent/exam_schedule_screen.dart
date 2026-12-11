import 'package:flutter/material.dart';
import 'dart:ui' as ui;
import 'package:flutter/rendering.dart';
import 'package:gal/gal.dart';

import '../../core/api_client.dart';
import '../../core/l10n.dart';
import '../../core/theme.dart';
import '../../core/utils.dart';
import '../../widgets/ui.dart';
import '../../widgets/toast.dart';

class ExamScheduleScreen extends StatefulWidget {
  final Map<String, dynamic>? initialSection;
  const ExamScheduleScreen({super.key, this.initialSection});
  @override
  State<ExamScheduleScreen> createState() => _ExamScheduleScreenState();
}

class _ExamScheduleScreenState extends State<ExamScheduleScreen> {
  List<Map<String, dynamic>>? _sections;
  Map<String, dynamic>? _selected;
  String? _category;
  List<Map<String, dynamic>> _schedules = [];
  final _tableKey = GlobalKey();
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialSection != null) {
      _select(widget.initialSection!);
    } else {
      _loadSections();
    }
  }

  Future<void> _loadSections() async {
    final data = await ApiClient.instance.get(
      '/api/public/sections',
      useCache: false,
    );
    if (mounted) setState(() => _sections = asMapList(data['sections']));
  }

  Future<void> _select(Map<String, dynamic> section) async {
    final data = await ApiClient.instance.get(
      '/api/public/exam-schedules?sectionId=${section['id']}',
      useCache: false,
    );
    if (mounted)
      setState(() {
        _selected = section;
        _schedules = asMapList(data['schedules']);
      });
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: AppColors.zinc50,
    appBar: AppBar(
      backgroundColor: Colors.white,
      title: Text(tr('جدول الامتحانات'), style: AppText.h2),
    ),
    body: _selected == null ? _picker() : _results(),
  );

  Widget _picker() => _sections == null
      ? const AppSpinner()
      : _category == null
      ? _categoryPicker()
      : _sectionPicker();

  Widget _categoryPicker() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text('اختر المرحلة التعليمية', style: AppText.h2),
      const SizedBox(height: 14),
      for (final category in ['ثانوية', 'إعدادية', 'ابتدائية'])
        Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: AppCard(
            padding: EdgeInsets.zero,
            child: InkWell(
              onTap: () => setState(() => _category = category),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.school_outlined, color: AppColors.ok),
                    const SizedBox(width: 12),
                    Expanded(child: Text(category, style: AppText.title)),
                    const Icon(Icons.chevron_left, color: AppColors.zinc400),
                  ],
                ),
              ),
            ),
          ),
        ),
    ],
  );

  Widget _sectionPicker() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text(tr('اختر قسمك لعرض جدول الامتحان'), style: AppText.h2),
      const SizedBox(height: 14),
      ..._sections!
          .where((section) => asStr(section['category']) == _category)
          .map(
            (section) => Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: AppCard(
                padding: EdgeInsets.zero,
                child: InkWell(
                  onTap: () => _select(section),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.event_note_outlined,
                          color: AppColors.ok,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            asStr(section['name']),
                            style: AppText.title,
                          ),
                        ),
                        const Icon(
                          Icons.chevron_left,
                          color: AppColors.zinc400,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
    ],
  );

  Widget _results() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      TextButton.icon(
        onPressed: () => setState(() => _selected = null),
        icon: const Icon(Icons.arrow_back),
        label: Text(tr('تغيير القسم')),
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton.icon(
          onPressed: _download,
          icon: const Icon(Icons.download_outlined),
          label: Text(tr('تحميل الجدول')),
        ),
      ),
      if (_schedules.isEmpty)
        AppCard(
          child: AppEmpty(title: tr('لا يوجد جدول امتحان متاح لهذا القسم')),
        ),
      ..._schedules.map(
        (schedule) => AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(asStr(schedule['title']), style: AppText.h2),
              const SizedBox(height: 10),
              RepaintBoundary(
                key: _tableKey,
                child: _examTable(asMapList(schedule['entries'])),
              ),
            ],
          ),
        ),
      ),
    ],
  );

  Widget _examTable(List<Map<String, dynamic>> entries) {
    final columns = <String, Map<String, dynamic>>{};
    final subjects = <String, List<String>>{};
    for (final entry in entries) {
      final date = asStr(entry['date']).trim();
      final day = asStr(entry['day']).trim();
      final key = date.isNotEmpty ? date : day;
      final subject = asStr(entry['subject']).trim();
      if (key.isEmpty || subject.isEmpty) continue;
      columns.putIfAbsent(key, () => entry);
      final list = subjects.putIfAbsent(key, () => <String>[]);
      if (!list.contains(subject)) list.add(subject);
    }
    final keys = columns.keys.toList();
    if (keys.isEmpty) return const SizedBox.shrink();
    final rowCount = subjects.values.fold<int>(
      3,
      (count, values) => values.length > count ? values.length : count,
    );
    const cellStyle = TextStyle(fontSize: 11, height: 1.1);
    const headerStyle = TextStyle(
      fontSize: 10,
      fontWeight: FontWeight.w700,
      height: 1.1,
    );
    final rows = <TableRow>[
      TableRow(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 5, horizontal: 2),
            child: Text(
              'التاريخ',
              textAlign: TextAlign.center,
              style: headerStyle,
            ),
          ),
          ...keys.map(
            (key) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
              child: Text(
                asStr(columns[key]!['date']),
                textAlign: TextAlign.center,
                style: headerStyle,
              ),
            ),
          ),
        ],
      ),
      TableRow(
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 5, horizontal: 2),
            child: Text(
              'اليوم',
              textAlign: TextAlign.center,
              style: headerStyle,
            ),
          ),
          ...keys.map(
            (key) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 2),
              child: Text(
                asStr(columns[key]!['day']),
                textAlign: TextAlign.center,
                style: headerStyle,
              ),
            ),
          ),
        ],
      ),
    ];
    for (var row = 0; row < rowCount; row++) {
      rows.add(
        TableRow(
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
              child: Text(
                ['8H', '10H', '12H', '16H'][row.clamp(0, 3)],
                textAlign: TextAlign.center,
                style: cellStyle,
              ),
            ),
            ...keys.map(
              (key) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 2),
                child: Text(
                  subjects[key]!.length > row ? subjects[key]![row] : 'X',
                  textAlign: TextAlign.center,
                  style: cellStyle,
                ),
              ),
            ),
          ],
        ),
      );
    }
    return Table(
      defaultColumnWidth: const FlexColumnWidth(),
      border: TableBorder.all(color: AppColors.zinc200),
      children: rows,
    );
  }

  Future<void> _download() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final boundary =
          _tableKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) return;
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      if (data == null) return;
      if (!await Gal.hasAccess()) await Gal.requestAccess();
      await Gal.putImageBytes(
        data.buffer.asUint8List(),
        name: 'exam-schedule-${DateTime.now().millisecondsSinceEpoch}',
      );
      if (mounted) showToast(context, tr('تم حفظ الجدول في المعرض'));
    } catch (_) {
      if (mounted)
        showToast(context, tr('تعذر حفظ الصورة'), type: ToastType.error);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
