import 'dart:async';
import 'package:flutter/material.dart';
import 'api.dart';
import 'receipt.dart';
import 'student.dart';
import 'theme.dart';
import 'widgets.dart';

const _adminPages = [
  'Dashboard',
  'Booking Requests',
  'All Students',
  'Slot Management',
  'Attendance Records',
  'Completed Students',
  'Settings',
];

class AdminPortal extends StatefulWidget {
  final Future<void> Function(Future<void> Function()) run;
  final VoidCallback onLogout;
  final VoidCallback onSignedOut;

  const AdminPortal({
    super.key,
    required this.run,
    required this.onLogout,
    required this.onSignedOut,
  });

  @override
  State<AdminPortal> createState() => _AdminPortalState();
}

class _AdminPortalState extends State<AdminPortal> {
  int _page = 0;
  int _version = 0;
  Map<String, dynamic>? _data;
  String _error = '';
  String _message = '';
  String _q = '';
  String _bookingStatus = 'Pending';
  String _shift = '';
  String _status = '';
  String _from = '';
  String _to = '';
  bool _wise = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _load(background: true),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool background = false}) async {
    try {
      final res = await ApiClient.instance.request(
        'admin/dashboard',
        background: background,
      );
      if (mounted) {
        setState(() {
          _data = res as Map<String, dynamic>;
          _error = '';
        });
      }
    } on ApiException catch (e) {
      if (e.status == 401) {
        widget.onSignedOut();
        return;
      }
      if (mounted) setState(() => _error = e.message);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<bool> _act(
    String path, {
    Object? body = const {},
    String method = 'PATCH',
  }) async {
    var ok = false;
    await widget.run(() async {
      await ApiClient.instance.request(
        'admin/$path',
        method: method,
        body: method == 'DELETE' ? null : body,
      );
      ok = true;
      setState(() {
        _version++;
        _message = 'Changes saved';
      });
      await _load();
    });
    return ok;
  }

  bool _matchesQuery(Map<String, dynamic> p) {
    final s = _q.trim().toLowerCase();
    if (s.isEmpty) return true;
    final combined =
        '${p['fullName'] ?? ''} ${p['phoneNumber'] ?? ''} ${p['studentCode'] ?? ''} ${p['requestCode'] ?? ''}'
            .toLowerCase();
    return combined.contains(s);
  }

  bool _within(String start, [String? end]) {
    final e = end ?? start;
    return (_from.isEmpty || e.compareTo(_from) >= 0) &&
        (_to.isEmpty || start.compareTo(_to) <= 0);
  }

  void _openBookingReview(Map<String, dynamic> b) {
    showPadModal(
      context,
      title: 'Review request',
      builder: (ctx) => _BookingReviewModal(
        booking: b,
        onAct: (path, body) async {
          final ok = await _act(path, body: body);
          if (ok && ctx.mounted) Navigator.of(ctx).pop();
        },
      ),
    );
  }

  void _openStudentProfile(String enrollmentId) {
    showPadModal(
      context,
      title: 'Student profile',
      builder: (ctx) => _StudentProfileModal(
        enrollmentId: enrollmentId,
        getCourse: () {
          final students = (_data?['students'] as List<dynamic>? ?? [])
              .cast<Map<String, dynamic>>();
          return students.where((c) => c['id'] == enrollmentId).firstOrNull;
        },
        onAct: (path, {body = const {}, method = 'PATCH', close = true}) async {
          final ok = await _act(path, body: body, method: method);
          if (ok && close && ctx.mounted) Navigator.of(ctx).pop();
        },
      ),
    );
  }

  Future<void> _pickFilterDate(bool isFrom) async {
    final current = isFrom ? _from : _to;
    final now = DateTime.now();
    DateTime init = now;
    if (current.isNotEmpty) {
      final p = current.split('-').map(int.tryParse).toList();
      if (p.length == 3 && p[0] != null && p[1] != null && p[2] != null) {
        init = DateTime(p[0]!, p[1]!, p[2]!);
      }
    }
    final picked = await showDatePicker(
      context: context,
      initialDate: init,
      firstDate: DateTime(2020),
      lastDate: DateTime(now.year + 3),
    );
    if (picked != null) {
      final iso =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      setState(() {
        if (isFrom) {
          _from = iso;
        } else {
          _to = iso;
        }
      });
    }
  }

  Widget _buildFilters() {
    final statusOptions = _page == 2
        ? ['Active', 'Cancelled', 'Completed', 'Archived']
        : ['Present', 'Absent', 'Pending', 'Cancelled'];
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: [
          TextField(
            decoration: const InputDecoration(hintText: 'Search name, mobile or ID'),
            onChanged: (v) => setState(() => _q = v),
          ),
          if (_page != 1) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _shift,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(value: '', child: Text('All shifts')),
                      ...kShifts.map(
                        (s) => DropdownMenuItem(value: s, child: Text(s)),
                      ),
                    ],
                    onChanged: (v) => setState(() => _shift = v ?? ''),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    initialValue: _status,
                    isExpanded: true,
                    items: [
                      const DropdownMenuItem(value: '', child: Text('All statuses')),
                      ...statusOptions.map(
                        (s) => DropdownMenuItem(value: s, child: Text(s)),
                      ),
                    ],
                    onChanged: (v) => setState(() => _status = v ?? ''),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: _DateField(
                    label: 'From',
                    value: _from,
                    onTap: () => _pickFilterDate(true),
                    onClear: _from.isNotEmpty
                        ? () => setState(() => _from = '')
                        : null,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _DateField(
                    label: 'To',
                    value: _to,
                    onTap: () => _pickFilterDate(false),
                    onClear:
                        _to.isNotEmpty ? () => setState(() => _to = '') : null,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    if (data == null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: padCardDecoration(),
        child: WaitBox(error: _error),
      );
    }

    final students = (data['students'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final requests = (data['requests'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final summary = data['summary'] as Map<String, dynamic>? ?? {};

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 3-column mobile nav matching src/style.css aside @media (max-width: 850px)
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: _adminPages.length + 1,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.05,
          ),
          itemBuilder: (_, i) {
            final isLogout = i == _adminPages.length;
            final active = !isLogout && _page == i;
            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                if (isLogout) {
                  widget.onLogout();
                  return;
                }
                setState(() {
                  _page = i;
                  _message = '';
                  _q = '';
                  _shift = '';
                  _status = '';
                  _from = i == 4 ? istToday() : '';
                  _to = i == 4 ? istToday() : '';
                  _wise = false;
                });
              },
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active || isLogout ? PadColors.navy : PadColors.softBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  isLogout ? 'Logout' : _adminPages[i],
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    height: 1.25,
                    color: active || isLogout
                        ? PadColors.white
                        : PadColors.tabText,
                  ),
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: padCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _adminPages[_page],
                style: Theme.of(context).textTheme.titleLarge,
              ),
              if (_message.isNotEmpty) ...[
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: StatusBadge(_message),
                ),
              ],
              const SizedBox(height: 14),
              if (_page == 0) _buildDashboard(summary, students, requests),
              if (_page == 1) _buildBookingRequests(requests),
              if (_page == 2) _buildAllStudents(students),
              if (_page == 3)
                _TimetableView(
                  students: students,
                  version: _version,
                  onAct: _act,
                  onViewStudent: _openStudentProfile,
                ),
              if (_page == 4) _buildAttendanceRecords(students),
              if (_page == 5)
                _CompletedStudentsView(
                  students: students,
                  onAct: _act,
                ),
              if (_page == 6)
                _SettingsView(
                  version: _version,
                  run: widget.run,
                  onAct: _act,
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDashboard(
    Map<String, dynamic> summary,
    List<Map<String, dynamic>> students,
    List<Map<String, dynamic>> requests,
  ) {
    final todayStr = istToday();
    final entries = students
        .expand((c) => (c['days'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>()
            .map((d) => {'c': c, 'd': d}))
        .where((item) {
      final c = item['c']!;
      final d = item['d']!;
      return d['scheduledDate'] == todayStr &&
          d['status'] == 'Reserved' &&
          c['status'] == 'Active';
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        GridView.count(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisCount: 2,
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 1.9,
          children: summary.entries
              .map(
                (e) => Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        e.key,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 12,
                          color: PadColors.slate,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        e.value.toString(),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ],
                  ),
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 18),
        Text(
          'Today’s training · ${fmtDate(todayStr)}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 10),
        if (entries.isEmpty)
          const Text('No records to show.', style: TextStyle(color: PadColors.slate))
        else
          ...entries.map((item) => _attendanceCard(item['c']!, item['d']!)),
        const SizedBox(height: 16),
        Text('Recent requests', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        ...requests.take(5).map(_requestCard),
      ],
    );
  }

  Widget _buildBookingRequests(List<Map<String, dynamic>> requests) {
    final filtered = requests
        .where((b) => _matchesQuery(b) && b['status'] == _bookingStatus)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: ['Pending', 'Approved', 'Cancelled', 'Rejected'].map((s) {
            final count = requests
                .where((b) => b['status'] == s && _matchesQuery(b))
                .length;
            final active = _bookingStatus == s;
            return InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _bookingStatus = s),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: active ? PadColors.navy : PadColors.softBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      s,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                        color: active ? PadColors.white : PadColors.tabText,
                      ),
                    ),
                    const SizedBox(width: 6),
                    StatusBadge(
                      s,
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: statusStyleOf(s).fg,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),
        _buildFilters(),
        if (filtered.isEmpty)
          const Text('No records to show.', style: TextStyle(color: PadColors.slate))
        else
          ...filtered.map(_requestCard),
      ],
    );
  }

  Widget _requestCard(Map<String, dynamic> b) {
    final slot = b['slot'] as Map<String, dynamic>?;
    return RecordCard(
      title: b['fullName']?.toString() ?? '',
      trailing: StatusBadge(b['status']?.toString() ?? ''),
      rows: [
        MapEntry('Request ID', Text(b['requestCode']?.toString() ?? '')),
        MapEntry('Mobile', Text(b['phoneNumber']?.toString() ?? '')),
        MapEntry('Shift', Text(slot?['shift']?.toString() ?? '')),
        MapEntry('Time', Text(slotRange(slot))),
        MapEntry('Start', Text(fmtDate(b['requestedStartDate']?.toString()))),
        MapEntry('Submitted (IST)', Text(fmtStamp(b['createdAt']?.toString()))),
      ],
      actions: PadButton(
        label: 'View request',
        expand: true,
        onPressed: () => _openBookingReview(b),
      ),
    );
  }

  Widget _buildAllStudents(List<Map<String, dynamic>> students) {
    final visible = students.where((c) {
      final student = c['student'] as Map<String, dynamic>? ?? {};
      final slot = c['slot'] as Map<String, dynamic>? ?? {};
      return _matchesQuery(student) &&
          _within(c['startDate']?.toString() ?? '', c['endDate']?.toString()) &&
          (_shift.isEmpty || slot['shift'] == _shift) &&
          (_status == 'Archived'
              ? c['archived'] == true
              : c['archived'] != true &&
                  (_status.isEmpty || _status == c['status']));
    }).toList();

    final approved = students.where((c) {
      final student = c['student'] as Map<String, dynamic>? ?? {};
      final slot = c['slot'] as Map<String, dynamic>? ?? {};
      final st = c['status']?.toString() ?? '';
      return (st == 'Active' || st == 'Completed') &&
          _matchesQuery(student) &&
          _within(c['startDate']?.toString() ?? '', c['endDate']?.toString()) &&
          (_shift.isEmpty || slot['shift'] == _shift) &&
          (_status == 'Archived'
              ? c['archived'] == true
              : _status.isEmpty || _status == st);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildFilters(),
        Align(
          alignment: Alignment.centerLeft,
          child: PadButton(
            label: 'Export Excel',
            icon: Icons.table_view_rounded,
            onPressed: approved.isEmpty
                ? null
                : () => widget.run(() => exportApprovedStudentsXlsx(approved)),
          ),
        ),
        const SizedBox(height: 14),
        if (visible.isEmpty)
          const Text('No records to show.', style: TextStyle(color: PadColors.slate))
        else
          ...visible.map((c) {
            final student = c['student'] as Map<String, dynamic>? ?? {};
            final slot = c['slot'] as Map<String, dynamic>? ?? {};
            return RecordCard(
              title: student['fullName']?.toString() ?? '',
              trailing: StatusBadge(c['status']?.toString() ?? ''),
              rows: [
                MapEntry('Student ID', Text(student['studentCode']?.toString() ?? '')),
                MapEntry('Mobile', Text(student['phoneNumber']?.toString() ?? '')),
                MapEntry('Shift', Text(slot['shift']?.toString() ?? '')),
                MapEntry('Time', Text(slotRange(slot))),
                MapEntry('Start', Text(fmtDate(c['startDate']?.toString()))),
                MapEntry('End', Text(fmtDate(c['endDate']?.toString()))),
                MapEntry('Present', Text('${countAttendance(c, 'Present')}/15')),
              ],
              actions: Row(
                children: [
                  Expanded(
                    child: PadButton(
                      label: 'View Student',
                      onPressed: () => _openStudentProfile(c['id'].toString()),
                    ),
                  ),
                  const SizedBox(width: 8),
                  PadButton(
                    label: 'Delete',
                    danger: true,
                    onPressed: () async {
                      final ok = await showPadConfirm(
                        context,
                        'Permanently delete ${student['fullName']} (${student['studentCode']}, ${fmtDate(c['startDate']?.toString())})? This removes the enrollment, attendance, booking and releases its slots. This cannot be undone.',
                        danger: true,
                        confirmLabel: 'Delete',
                      );
                      if (ok) {
                        await _act('enrollments/${c['id']}', method: 'DELETE');
                      }
                    },
                  ),
                ],
              ),
            );
          }),
      ],
    );
  }

  Widget _buildAttendanceRecords(List<Map<String, dynamic>> students) {
    final entries = students
        .expand((c) => (c['days'] as List<dynamic>? ?? [])
            .cast<Map<String, dynamic>>()
            .map((d) => {'c': c, 'd': d}))
        .where((item) {
      final c = item['c']!;
      final d = item['d']!;
      final student = c['student'] as Map<String, dynamic>? ?? {};
      final slot = d['slot'] as Map<String, dynamic>? ?? {};
      final entry = d['entry'] as Map<String, dynamic>? ?? {};
      return _matchesQuery(student) &&
          _within(d['scheduledDate']?.toString() ?? '') &&
          (_shift.isEmpty || slot['shift'] == _shift) &&
          (_status.isEmpty || entry['status'] == _status);
    }).toList();

    entries.sort((a, b) {
      if (_wise) {
        final na = ((a['c']!['student'] as Map)['fullName'] ?? '').toString();
        final nb = ((b['c']!['student'] as Map)['fullName'] ?? '').toString();
        final cmp = na.compareTo(nb);
        if (cmp != 0) return cmp;
      }
      final da = (a['d']!['scheduledDate'] ?? '').toString();
      final db = (b['d']!['scheduledDate'] ?? '').toString();
      final dc = da.compareTo(db);
      if (dc != 0) return dc;
      return (a['d']!['slotId'] ?? '')
          .toString()
          .compareTo((b['d']!['slotId'] ?? '').toString());
    });

    final finished = entries.where((item) {
      final st = ((item['d']!['entry'] as Map)['status'] ?? '').toString();
      return st == 'Present' || st == 'Absent';
    }).toList();
    final presentCount = finished
        .where((item) => ((item['d']!['entry'] as Map)['status']) == 'Present')
        .length;
    final pct = finished.isNotEmpty
        ? '${((100 * presentCount) / finished.length).round()}%'
        : '—';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _buildFilters(),
        Wrap(
          spacing: 12,
          runSpacing: 8,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            PadButton(
              label: _wise ? 'Daily view' : 'Group by student',
              onPressed: () => setState(() {
                _wise = !_wise;
                _from = _wise ? '' : istToday();
                _to = _wise ? '' : istToday();
              }),
            ),
            Text(
              'Attendance $pct',
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (entries.isEmpty)
          const Text('No records to show.', style: TextStyle(color: PadColors.slate))
        else
          ...entries.map((item) => _attendanceCard(item['c']!, item['d']!)),
      ],
    );
  }

  Widget _attendanceCard(Map<String, dynamic> c, Map<String, dynamic> d) {
    final student = c['student'] as Map<String, dynamic>? ?? {};
    final slot = d['slot'] as Map<String, dynamic>? ?? {};
    final entry = d['entry'] as Map<String, dynamic>? ?? {};
    return RecordCard(
      title: student['fullName']?.toString() ?? '',
      trailing: StatusBadge(entry['status']?.toString() ?? ''),
      rows: [
        MapEntry('Student ID', Text(student['studentCode']?.toString() ?? '')),
        MapEntry('Date', Text(d['scheduledDate']?.toString() ?? '')),
        MapEntry('Shift', Text(slot['shift']?.toString() ?? '')),
        MapEntry('Slot', Text(slotRange(slot))),
        MapEntry('Day', Text('${countAttendance(c, 'Present')}/15')),
        MapEntry(
          'Entry (IST)',
          Text(fmtStamp(entry['entryTimestamp']?.toString())),
        ),
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;
  final VoidCallback? onClear;

  const _DateField({
    required this.label,
    required this.value,
    required this.onTap,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 4),
        InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(9),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            decoration: BoxDecoration(
              color: PadColors.white,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: PadColors.inputBorder),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    value.isEmpty ? 'Any date' : fmtDate(value),
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      color: value.isEmpty
                          ? PadColors.slateMuted
                          : PadColors.navyText,
                    ),
                  ),
                ),
                if (onClear != null)
                  GestureDetector(
                    onTap: onClear,
                    child: const Icon(Icons.close, size: 16, color: PadColors.slate),
                  )
                else
                  const Icon(Icons.calendar_today_outlined, size: 15),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _BookingReviewModal extends StatefulWidget {
  final Map<String, dynamic> booking;
  final Future<void> Function(String path, Object? body) onAct;

  const _BookingReviewModal({required this.booking, required this.onAct});

  @override
  State<_BookingReviewModal> createState() => _BookingReviewModalState();
}

class _BookingReviewModalState extends State<_BookingReviewModal> {
  late String _date;
  late String _slot;
  final _reason = TextEditingController();

  @override
  void initState() {
    super.initState();
    _date = widget.booking['requestedStartDate']?.toString() ?? istToday();
    _slot = widget.booking['requestedSlotId']?.toString() ?? '';
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final b = widget.booking;
    final path = 'bookings/${b['id']}/';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DetailGrid(person: b['personalDetails'] as Map<String, dynamic>? ?? {}),
        const SizedBox(height: 12),
        Text(
          '${b['requestCode']} · ${b['status']} · ${fmtDate(b['requestedStartDate']?.toString())} – ${fmtDate(b['requestedEndDate']?.toString())} · ${slotRange(b['slot'] as Map<String, dynamic>?)} ${b['rejectionReason'] ?? ''}',
          style: const TextStyle(color: PadColors.slate, fontSize: 13),
        ),
        if (b['status'] == 'Pending') ...[
          const SizedBox(height: 16),
          SlotPicker(
            date: _date,
            onDate: (d) => setState(() => _date = d),
            slot: _slot,
            onSelect: (s) => setState(() => _slot = s),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: PadButton(
                  label: 'Approve',
                  onPressed: _slot.isEmpty
                      ? null
                      : () => widget.onAct('${path}approve', {
                            'date': _date,
                            'slot': _slot,
                          }),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: PadButton(
                  label: 'Save proposal',
                  ghost: true,
                  onPressed: _slot.isEmpty
                      ? null
                      : () => widget.onAct('${path}propose', {
                            'date': _date,
                            'slot': _slot,
                          }),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const Text(
            'Rejection reason',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 6),
          TextField(
            controller: _reason,
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 10),
          PadButton(
            label: 'Reject',
            danger: true,
            expand: true,
            onPressed: _reason.text.trim().isEmpty
                ? null
                : () => widget.onAct('${path}reject', {
                      'reason': _reason.text.trim(),
                    }),
          ),
        ],
      ],
    );
  }
}

class _StudentProfileModal extends StatefulWidget {
  final String enrollmentId;
  final Map<String, dynamic>? Function() getCourse;
  final Future<void> Function(
    String path, {
    Object? body,
    String method,
    bool close,
  }) onAct;

  const _StudentProfileModal({
    required this.enrollmentId,
    required this.getCourse,
    required this.onAct,
  });

  @override
  State<_StudentProfileModal> createState() => _StudentProfileModalState();
}

class _StudentProfileModalState extends State<_StudentProfileModal> {
  final _formKey = GlobalKey<FormState>();
  Map<String, TextEditingController>? _edit;
  bool _changingSlot = false;
  String? _effectiveDate;
  String _newSlot = '';

  @override
  void dispose() {
    if (_edit != null) {
      for (final c in _edit!.values) {
        c.dispose();
      }
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.getCourse();
    if (c == null) {
      return const Text('Record no longer available.');
    }
    final student = c['student'] as Map<String, dynamic>? ?? {};
    final days = (c['days'] as List<dynamic>? ?? []).cast<Map<String, dynamic>>();
    final clockNow = istClock();
    _effectiveDate ??= days
        .where((d) => '${d['scheduledDate']} ${d['slotId']}'.compareTo(clockNow) > 0)
        .firstOrNull?['scheduledDate']
        ?.toString();
    final path = 'enrollments/${c['id']}/';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_edit != null)
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PersonForm(controllers: _edit!, edit: true),
                PadButton(
                  label: 'Save details',
                  expand: true,
                  onPressed: () {
                    if (!_formKey.currentState!.validate()) return;
                    widget.onAct(
                      'students/${c['studentId']}',
                      body: PersonForm.valuesOf(_edit!, edit: true),
                    );
                  },
                ),
              ],
            ),
          )
        else ...[
          DetailGrid(person: student),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PadButton(
                label: 'Edit details',
                onPressed: () => setState(
                  () => _edit = PersonForm.createControllers(student),
                ),
              ),
              if (c['status'] == 'Completed' && c['archived'] != true)
                PadButton(
                  label: 'Archive',
                  onPressed: () => widget.onAct('${path}archive'),
                ),
              if (c['status'] == 'Active' && _effectiveDate != null) ...[
                PadButton(
                  label: 'Change Slot',
                  onPressed: () => setState(() => _changingSlot = !_changingSlot),
                ),
                PadButton(
                  label: 'Cancel future sessions',
                  danger: true,
                  onPressed: () async {
                    final ok = await showPadConfirm(
                      context,
                      'Cancel all future training sessions?',
                      danger: true,
                    );
                    if (ok) await widget.onAct('${path}cancel');
                  },
                ),
              ],
            ],
          ),
        ],
        if (_changingSlot && _effectiveDate != null) ...[
          const SizedBox(height: 16),
          Text(
            'Effective date · ${days.where((d) => (d['scheduledDate']?.toString() ?? '').compareTo(_effectiveDate!) >= 0).length} days from this date',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text(
            'Assigned slot ${slotRange(c['slot'] as Map<String, dynamic>?)}',
            style: const TextStyle(color: PadColors.slate),
          ),
          const SizedBox(height: 10),
          SlotPicker(
            date: _effectiveDate!,
            onDate: (d) => setState(() => _effectiveDate = d),
            slot: _newSlot,
            onSelect: (s) => setState(() => _newSlot = s),
            end: c['endDate']?.toString(),
            exclude: c['id']?.toString(),
          ),
          const SizedBox(height: 12),
          PadButton(
            label: 'Confirm change',
            expand: true,
            onPressed: _newSlot.isEmpty
                ? null
                : () async {
                    final ok = await showPadConfirm(
                      context,
                      'Move remaining sessions from $_effectiveDate to $_newSlot IST?',
                    );
                    if (ok) {
                      await widget.onAct(
                        '${path}change-slot',
                        body: {'date': _effectiveDate, 'slot': _newSlot},
                      );
                    }
                  },
          ),
        ],
        const SizedBox(height: 18),
        CourseHistory(
          course: c,
          onMarkPresent: (attId, undo) => widget.onAct(
            'attendance/$attId/${undo ? 'undo' : 'present'}',
            close: false,
          ),
        ),
      ],
    );
  }
}

class _TimetableView extends StatefulWidget {
  final List<Map<String, dynamic>> students;
  final int version;
  final Future<bool> Function(String path, {Object? body, String method}) onAct;
  final ValueChanged<String> onViewStudent;

  const _TimetableView({
    required this.students,
    required this.version,
    required this.onAct,
    required this.onViewStudent,
  });

  @override
  State<_TimetableView> createState() => _TimetableViewState();
}

class _TimetableViewState extends State<_TimetableView> {
  String _date = istToday();
  String _shift = '';
  String _status = '';
  bool _calendar = false;
  List<dynamic>? _slots;
  Map<String, dynamic>? _schedule;
  String _error = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _TimetableView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.version != widget.version) _load();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        ApiClient.instance.request('slots'),
        ApiClient.instance.request('admin/schedule?date=$_date'),
      ]);
      if (mounted) {
        setState(() {
          _slots = results[0] as List<dynamic>;
          _schedule = results[1] as Map<String, dynamic>;
          _error = '';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  void _setDate(String d) {
    setState(() {
      _date = d;
      _schedule = null;
    });
    _load();
  }

  Future<void> _blockSlot(String slotId) async {
    final controller = TextEditingController();
    final reason = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: PadColors.white,
        title: Text('Reason for blocking $slotId'),
        content: TextField(controller: controller, autofocus: true),
        actions: [
          PadButton(
            label: 'Cancel',
            ghost: true,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          PadButton(
            label: 'Block',
            onPressed: () => Navigator.of(ctx).pop(controller.text),
          ),
        ],
      ),
    );
    controller.dispose();
    if (reason != null) {
      await widget.onAct(
        'slots/block',
        method: 'POST',
        body: {'slot': slotId, 'date': _date, 'reason': reason},
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateParts = _date.split('-').map(int.parse).toList();
    final totalDays = daysInMonth(dateParts[0], dateParts[1]);
    final firstWeekday = DateTime.utc(dateParts[0], dateParts[1], 1).weekday % 7;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            PadButton(
              label: 'Previous',
              onPressed: () => _setDate(addDays(_date, -1)),
            ),
            PadButton(
              label: fmtDate(_date),
              ghost: true,
              icon: Icons.calendar_today_outlined,
              onPressed: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: DateTime(dateParts[0], dateParts[1], dateParts[2]),
                  firstDate: DateTime(2020),
                  lastDate: DateTime(dateParts[0] + 3),
                );
                if (picked != null) {
                  _setDate(
                    '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}',
                  );
                }
              },
            ),
            PadButton(
              label: 'Next',
              onPressed: () => _setDate(addDays(_date, 1)),
            ),
            PadButton(
              label: 'Today',
              ghost: true,
              onPressed: () => _setDate(istToday()),
            ),
            PadButton(
              label: _calendar ? 'Daily view' : 'Calendar',
              onPressed: () => setState(() => _calendar = !_calendar),
            ),
          ],
        ),
        if (_calendar) ...[
          const SizedBox(height: 14),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 7,
            mainAxisSpacing: 4,
            crossAxisSpacing: 4,
            children: [
              ...['Su', 'Mo', 'Tu', 'We', 'Th', 'Fr', 'Sa'].map(
                (d) => Center(
                  child: Text(d, style: const TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
              ...List.generate(firstWeekday, (_) => const SizedBox()),
              ...List.generate(totalDays, (i) {
                final iso =
                    '${dateParts[0]}-${dateParts[1].toString().padLeft(2, '0')}-${(i + 1).toString().padLeft(2, '0')}';
                final n = widget.students
                    .where((c) =>
                        c['status'] == 'Active' &&
                        (c['days'] as List<dynamic>? ?? []).any((r) =>
                            (r as Map)['scheduledDate'] == iso &&
                            r['status'] == 'Reserved'))
                    .length;
                final active = _date == iso;
                return InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () => _setDate(iso),
                  child: Container(
                    decoration: BoxDecoration(
                      color: active ? PadColors.navy : PadColors.softBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '${i + 1}',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: active ? PadColors.white : PadColors.navyText,
                          ),
                        ),
                        Text(
                          '$n/20',
                          style: TextStyle(
                            fontSize: 10,
                            color: active ? PadColors.white : PadColors.slate,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ],
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _shift,
                isExpanded: true,
                items: [
                  const DropdownMenuItem(value: '', child: Text('All shifts')),
                  ...kShifts.map((s) => DropdownMenuItem(value: s, child: Text(s))),
                ],
                onChanged: (v) => setState(() => _shift = v ?? ''),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                initialValue: _status,
                isExpanded: true,
                items: const [
                  DropdownMenuItem(value: '', child: Text('All statuses')),
                  DropdownMenuItem(value: 'Available', child: Text('Available')),
                  DropdownMenuItem(value: 'Booked', child: Text('Booked')),
                  DropdownMenuItem(value: 'Blocked', child: Text('Blocked')),
                  DropdownMenuItem(value: 'Unavailable', child: Text('Unavailable')),
                ],
                onChanged: (v) => setState(() => _status = v ?? ''),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        if (_slots == null || _schedule == null)
          WaitBox(error: _error)
        else
          ...kShifts.where((s) => _shift.isEmpty || _shift == s).map((shift) {
            final days = (_schedule!['days'] as List<dynamic>? ?? [])
                .cast<Map<String, dynamic>>();
            final blocks = (_schedule!['blocks'] as List<dynamic>? ?? [])
                .cast<Map<String, dynamic>>();
            final list = _slots!
                .cast<Map<String, dynamic>>()
                .where((t) => t['shift'] == shift)
                .toList();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Text(shift, style: Theme.of(context).textTheme.titleMedium),
                ),
                ...list.map((t) {
                  final id = t['id'].toString();
                  final d = days.where((x) => x['slotId'] == id).firstOrNull;
                  final b = blocks.where((x) => x['slotId'] == id).firstOrNull;
                  final state = d != null
                      ? 'Booked'
                      : b != null
                          ? 'Blocked'
                          : ('$_date $id'.compareTo(istClock()) <= 0 ||
                                  t['isActive'] != true)
                              ? 'Unavailable'
                              : 'Available';
                  if (_status.isNotEmpty && state != _status) {
                    return const SizedBox.shrink();
                  }
                  return Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: PadColors.cardBorder),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              slotRange(t),
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            StatusBadge(state),
                          ],
                        ),
                        if (d != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            '${((d['course'] as Map)['student'] as Map)['fullName']} · Day ${(d['entry'] as Map)['dayNumber']}',
                            style: const TextStyle(color: PadColors.slate),
                          ),
                          const SizedBox(height: 8),
                          PadButton(
                            label: 'View Student',
                            onPressed: () =>
                                widget.onViewStudent(d['enrollmentId'].toString()),
                          ),
                        ] else if (b != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            b['reason']?.toString() ?? '',
                            style: const TextStyle(color: PadColors.slate),
                          ),
                          const SizedBox(height: 8),
                          PadButton(
                            label: 'Unblock',
                            onPressed: () => widget.onAct(
                              'slots/block/${b['id']}',
                              method: 'DELETE',
                            ),
                          ),
                        ] else if (state == 'Available') ...[
                          const SizedBox(height: 8),
                          PadButton(
                            label: 'Block',
                            ghost: true,
                            onPressed: () => _blockSlot(id),
                          ),
                        ],
                      ],
                    ),
                  );
                }),
              ],
            );
          }),
      ],
    );
  }
}

class _CompletedStudentsView extends StatefulWidget {
  final List<Map<String, dynamic>> students;
  final Future<bool> Function(String path, {Object? body, String method}) onAct;

  const _CompletedStudentsView({required this.students, required this.onAct});

  @override
  State<_CompletedStudentsView> createState() => _CompletedStudentsViewState();
}

class _CompletedStudentsViewState extends State<_CompletedStudentsView> {
  String _query = '';
  Timer? _tick;

  @override
  void initState() {
    super.initState();
    _tick = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _tick?.cancel();
    super.dispose();
  }

  String _countdown(String until) {
    final target = DateTime.tryParse(until);
    if (target == null) return '—';
    final diff = target.difference(DateTime.now()).inSeconds;
    if (diff <= 0) return 'Expired';
    final d = diff ~/ 86400;
    final h = ((diff % 86400) ~/ 3600).toString().padLeft(2, '0');
    final m = ((diff % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (diff % 60).toString().padLeft(2, '0');
    return '${d}d $h:$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final rows = widget.students.where((c) {
      if (c['status'] != 'Completed' || c['bill'] == null) return false;
      final st = c['student'] as Map<String, dynamic>? ?? {};
      return '${st['fullName']} ${st['phoneNumber']} ${st['studentCode']}'
          .toLowerCase()
          .contains(q);
    }).toList();
    rows.sort((a, b) =>
        ((a['bill'] as Map)['deleteAt'] ?? '')
            .toString()
            .compareTo(((b['bill'] as Map)['deleteAt'] ?? '').toString()));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Download each bill before the countdown ends. After five days, the course, attendance, bill and associated student data are permanently deleted, even if payment is pending.',
          style: TextStyle(color: PadColors.slate, fontSize: 13),
        ),
        const SizedBox(height: 12),
        TextField(
          decoration: const InputDecoration(hintText: 'Search name, mobile or ID'),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 14),
        if (rows.isEmpty)
          const Text('No records to show.', style: TextStyle(color: PadColors.slate))
        else
          ...rows.map((c) {
            final student = c['student'] as Map<String, dynamic>? ?? {};
            final bill = c['bill'] as Map<String, dynamic>;
            final paid = bill['paidAt'] != null;
            final amount = num.tryParse(bill['amount']?.toString() ?? '4000') ?? 4000;
            final deleteAt = bill['deleteAt']?.toString() ?? '';

            return RecordCard(
              title: student['fullName']?.toString() ?? '',
              trailing: paid
                  ? const StatusBadge('Present', child: PaidLabel())
                  : const StatusBadge('Completed'),
              rows: [
                MapEntry('Mobile', Text(student['phoneNumber']?.toString() ?? '')),
                MapEntry(
                  'Completed',
                  Text(fmtDate(fmtStamp(bill['issuedAt']?.toString()).split(' ').first)),
                ),
                MapEntry(
                  'Deletes in',
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        _countdown(deleteAt),
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${fmtStamp(deleteAt)} IST',
                        style: const TextStyle(fontSize: 11, color: PadColors.slate),
                      ),
                    ],
                  ),
                ),
              ],
              actions: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!paid) ...[
                    PadButton(
                      label: 'Confirm payment',
                      ghost: true,
                      expand: true,
                      onPressed: () async {
                        final ok = await showPadConfirm(
                          context,
                          'Confirm you received ₹${fmtInr(amount)} from ${student['fullName']}? This marks the bill as paid.',
                        );
                        if (ok) await widget.onAct('enrollments/${c['id']}/paid');
                      },
                    ),
                    const SizedBox(height: 8),
                  ],
                  DownloadBillButton(course: c),
                ],
              ),
            );
          }),
      ],
    );
  }
}

class _SettingsView extends StatefulWidget {
  final int version;
  final Future<void> Function(Future<void> Function()) run;
  final Future<bool> Function(String path, {Object? body, String method}) onAct;

  const _SettingsView({
    required this.version,
    required this.run,
    required this.onAct,
  });

  @override
  State<_SettingsView> createState() => _SettingsViewState();
}

class _SettingsViewState extends State<_SettingsView> {
  Map<String, dynamic>? _settings;
  List<dynamic>? _logs;
  String _error = '';
  final _address = TextEditingController();
  final _contact = TextEditingController();
  final _fees = TextEditingController();
  final _logo = TextEditingController();

  final _curPass = TextEditingController();
  final _newPass = TextEditingController();
  final _confirmPass = TextEditingController();
  bool _showPasswords = false;
  bool _passwordSaved = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(covariant _SettingsView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.version != widget.version) _load();
  }

  @override
  void dispose() {
    _address.dispose();
    _contact.dispose();
    _fees.dispose();
    _logo.dispose();
    _curPass.dispose();
    _newPass.dispose();
    _confirmPass.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final results = await Future.wait([
        ApiClient.instance.request('settings'),
        ApiClient.instance.request('admin/audit-logs'),
      ]);
      if (!mounted) return;
      final s = results[0] as Map<String, dynamic>;
      setState(() {
        _settings = s;
        _logs = results[1] as List<dynamic>;
        _address.text = s['address']?.toString() ?? '';
        _contact.text = s['contact']?.toString() ?? '';
        _fees.text = s['fees']?.toString() ?? '';
        _logo.text = s['logo']?.toString() ?? '';
        _error = '';
      });
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_settings == null) return WaitBox(error: _error);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _labeledField('School address', _address),
        _labeledField('Contact number', _contact),
        _labeledField('Course fees', _fees),
        _labeledField('Logo URL (HTTPS)', _logo),
        PadButton(
          label: 'Save settings',
          expand: true,
          onPressed: () => widget.onAct(
            'settings',
            body: {
              'address': _address.text,
              'contact': _contact.text,
              'fees': _fees.text,
              'logo': _logo.text,
            },
          ),
        ),
        const Divider(height: 36),
        Text(
          'Change admin password',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        const Text(
          'Use at least 14 characters. Other admin sessions will be signed out.',
          style: TextStyle(color: PadColors.slate, fontSize: 13),
        ),
        const SizedBox(height: 12),
        _labeledField('Current password', _curPass, obscure: !_showPasswords),
        _labeledField('New password', _newPass, obscure: !_showPasswords),
        _labeledField('Confirm new password', _confirmPass, obscure: !_showPasswords),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          value: _showPasswords,
          title: const Text('Show passwords', style: TextStyle(fontSize: 13)),
          onChanged: (v) => setState(() => _showPasswords = v ?? false),
        ),
        PadButton(
          label: 'Change Password',
          expand: true,
          onPressed: () => widget.run(() async {
            await ApiClient.instance.request(
              'admin/password',
              method: 'PATCH',
              body: {
                'currentPassword': _curPass.text,
                'newPassword': _newPass.text,
                'confirmPassword': _confirmPass.text,
              },
            );
            _curPass.clear();
            _newPass.clear();
            _confirmPass.clear();
            if (mounted) {
              setState(() {
                _showPasswords = false;
                _passwordSaved = true;
              });
            }
          }),
        ),
        if (_passwordSaved) ...[
          const SizedBox(height: 8),
          const Text(
            'Admin password changed. You’re still signed in on this device.',
            style: TextStyle(
              color: PadColors.emerald700,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
        const Divider(height: 36),
        Text('Audit log', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 10),
        ...(_logs ?? const []).cast<Map<String, dynamic>>().take(50).map(
              (l) => RecordCard(
                title: l['action']?.toString() ?? '',
                rows: [
                  MapEntry('Date (IST)', Text(fmtStamp(l['createdAt']?.toString()))),
                  MapEntry('Record', Text(l['entityId']?.toString() ?? '')),
                ],
              ),
            ),
      ],
    );
  }

  Widget _labeledField(
    String label,
    TextEditingController controller, {
    bool obscure = false,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 5),
          TextField(
            controller: controller,
            obscureText: obscure,
            onChanged: (_) => setState(() => _passwordSaved = false),
          ),
        ],
      ),
    );
  }
}
