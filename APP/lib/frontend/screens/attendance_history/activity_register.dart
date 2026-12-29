import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

const _ink = Color(0xff101b95);
const _rule = BorderSide(color: Color(0xff2936ba), width: .75);
const _header = Color(0xffdce8fc);
const _stamp = Color(0xffe0f1e0);

class ActivityRegister extends StatelessWidget {
  const ActivityRegister({super.key, required this.records});
  final List<Map<String, dynamic>> records;

  // The grouped Time heading spans the same two columns used by each entry.
  static const _widths = [40, 40, 40, 110, 27, 27, 74];

  Table _table(List<int> widths, List<TableRow> rows) => Table(
    border: const TableBorder(verticalInside: _rule, horizontalInside: _rule),
    defaultVerticalAlignment: TableCellVerticalAlignment.middle,
    columnWidths: {
      for (var i = 0; i < widths.length; i++)
        i: FlexColumnWidth(widths[i].toDouble()),
    },
    children: rows,
  );

  Widget _cell(
    String text, {
    bool heading = false,
    Color? color,
    double height = 27,
  }) => Container(
    alignment: Alignment.center,
    constraints: BoxConstraints(minHeight: height),
    padding: const EdgeInsets.symmetric(horizontal: 1.5, vertical: 3),
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: TextStyle(
        color: color ?? (heading ? _ink : const Color(0xff15151b)),
        fontWeight: heading ? FontWeight.w700 : FontWeight.w500,
        fontSize: 11,
        height: 1.22,
      ),
    ),
  );

  Widget _heading(String label) => _cell(label, heading: true, height: 19);

  TableRow _record(Map<String, dynamic>? item) {
    final start = DateTime.tryParse('${item?['attended_at'] ?? ''}')?.toLocal();
    final end = DateTime.tryParse('${item?['checked_out_at'] ?? ''}')
        ?.toLocal();
    String two(int value) => value.toString().padLeft(2, '0');
    String time(DateTime? dt) =>
        dt == null ? '' : '${dt.hour}:${two(dt.minute)}';
    final status = item?['status']?.toString();
    final role = item?['attendance_role']?.toString().toLowerCase();
    final title = [
      if (item != null) item['event_title']?.toString() ?? 'Event',
      if (status != null && status != 'present' && status.isNotEmpty) status,
    ].join('\n');
    return TableRow(
      children: [
        _cell(start == null ? '' : '${two(start.month)}/${two(start.day)}'),
        _cell(status == 'absent' || status == 'excused' ? '' : time(start)),
        _cell(time(end)),
        _cell(title, color: _ink),
        _cell(role == 'participant' ? '✓' : '', color: _ink),
        _cell(role == 'audience' ? '✓' : '', color: _ink),
        _cell(
          item?['signature']?.toString() ?? '',
          color: const Color(0xff17632c),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final scale = MediaQuery.textScalerOf(context).scale(11) / 11;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = math.max(constraints.maxWidth, 310.0 * scale);
        return SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Container(
            width: width,
            decoration: BoxDecoration(
              border: Border.all(color: _ink, width: 1.3),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ColoredBox(
                  color: _header,
                  child: _table(
                    [40, 80, 110, 27, 27, 74],
                    [
                      TableRow(
                        children: [
                          _heading('Date'),
                          Column(
                            children: [
                              _heading('Time'),
                              const Divider(
                                height: 1,
                                thickness: .75,
                                color: _ink,
                              ),
                              _table(
                                [1, 1],
                                [
                                  TableRow(
                                    children: [
                                      _heading('Start'),
                                      _heading('End'),
                                    ],
                                  ),
                                ],
                              ),
                            ],
                          ),
                          _heading('Activity'),
                          _heading('Part'),
                          _heading('Aud'),
                          _heading('Signature'),
                        ],
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, thickness: 1, color: _ink),
                if (records.isEmpty)
                  const Padding(
                    padding: EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'No attended events yet.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _ink, fontSize: 12),
                    ),
                  ),
                Stack(
                  children: [
                    const Positioned.fill(
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: FractionallySizedBox(
                          widthFactor: 74 / 358,
                          heightFactor: 1,
                          child: ColoredBox(color: _stamp),
                        ),
                      ),
                    ),
                    _table(_widths, [
                      for (final item in records) _record(item),
                      for (var i = records.length; i < 20; i++) _record(null),
                    ]),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
