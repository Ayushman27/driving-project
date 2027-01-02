import 'dart:async';
import 'package:flutter/material.dart';
import 'api.dart';
import 'receipt.dart';
import 'theme.dart';
import 'widgets.dart';

int countAttendance(Map<String, dynamic> course, String status) {
  final days = (course['days'] as List<dynamic>? ?? []);
  return days
      .where((d) => ((d as Map)['entry'] as Map?)?['status'] == status)
      .length;
}

class DownloadBillButton extends StatefulWidget {
  final Map<String, dynamic> course;
  const DownloadBillButton({super.key, required this.course});

  @override
  State<DownloadBillButton> createState() => _DownloadBillButtonState();
}

class _DownloadBillButtonState extends State<DownloadBillButton> {
  bool _busy = false;
  String _error = '';

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final school = await ApiClient.instance.request('settings')
          as Map<String, dynamic>;
      await downloadBillPdf(widget.course, school);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PadButton(
          label: _busy ? 'Preparing…' : 'Download PDF',
          icon: Icons.download_rounded,
          onPressed: _busy ? null : _save,
        ),
        if (_error.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            _error,
            style: const TextStyle(color: PadColors.redText, fontSize: 12),
          ),
        ],
      ],
    );
  }
}

/// 3-step booking flow matching `<Booking>` in src/student.jsx.
class BookingFlow extends StatefulWidget {
  final String initialDate;
  final String initialSlot;
  final Future<void> Function(Future<void> Function()) run;
  final VoidCallback onClose;

  const BookingFlow({
    super.key,
    required this.initialDate,
    required this.initialSlot,
    required this.run,
    required this.onClose,
  });

  @override
  State<BookingFlow> createState() => _BookingFlowState();
}

class _BookingFlowState extends State<BookingFlow> {
  final _formKey = GlobalKey<FormState>();
  late final Map<String, TextEditingController> _controllers;
  late String _date;
  late String _slot;
  int _step = 1;
  Map<String, dynamic>? _result;

  @override
  void initState() {
    super.initState();
    _controllers = PersonForm.createControllers();
    _date = widget.initialDate;
    _slot = widget.initialSlot;
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_result != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const StatusBadge('Pending'),
          const SizedBox(height: 12),
          Text(
            'Request ID ${_result!['requestCode']}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          const Text(
            'Your booking request has been submitted successfully. Please wait for approval from Padmalaya Driving Training School.',
            style: TextStyle(color: PadColors.slate),
          ),
          const SizedBox(height: 18),
          PadButton(label: 'Done', expand: true, onPressed: widget.onClose),
        ],
      );
    }

    final stepLabels = [
      'Personal information',
      'Training preferences',
      'Review and confirm',
    ];
    final details = PersonForm.valuesOf(_controllers);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Step $_step of 3 · ${stepLabels[_step - 1]}',
          style: const TextStyle(color: PadColors.slate, fontSize: 13),
        ),
        const SizedBox(height: 10),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: _step / 3,
            minHeight: 8,
          ),
        ),
        const SizedBox(height: 18),
        if (_step == 1)
          Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                PersonForm(controllers: _controllers),
                PadButton(
                  label: 'Register',
                  expand: true,
                  onPressed: () {
                    if (_formKey.currentState!.validate()) {
                      setState(() => _step = 2);
                    }
                  },
                ),
              ],
            ),
          )
        else if (_step == 2) ...[
          SlotPicker(
            date: _date,
            onDate: (d) => setState(() => _date = d),
            slot: _slot,
            onSelect: (s) => setState(() => _slot = s),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              PadButton(
                label: 'Back',
                ghost: true,
                onPressed: () => setState(() => _step = 1),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PadButton(
                  label: 'Review booking',
                  onPressed: _slot.isEmpty
                      ? null
                      : () => setState(() => _step = 3),
                ),
              ),
            ],
          ),
        ] else ...[
          DetailGrid(person: details),
          const SizedBox(height: 14),
          Text(
            '${_slot.compareTo('12') < 0 ? 'Morning' : 'Evening'} · ${fmtTime(_slot)} IST',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 4),
          Text(
            '${fmtDate(_date)} – ${fmtDate(addDays(_date, 14))} · 15 days · 30 min daily',
            style: const TextStyle(color: PadColors.slate),
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              PadButton(
                label: 'Edit Details',
                ghost: true,
                onPressed: () => setState(() => _step = 1),
              ),
              PadButton(
                label: 'Submit Booking Request',
                onPressed: () => widget.run(() async {
                  final res = await ApiClient.instance.request(
                    'bookings',
                    body: {...details, 'date': _date, 'slot': _slot},
                  );
                  if (mounted) {
                    setState(() => _result = res as Map<String, dynamic>);
                  }
                }),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class VerifyForm extends StatefulWidget {
  final Future<void> Function(Future<void> Function()) run;
  final VoidCallback onSuccess;

  const VerifyForm({super.key, required this.run, required this.onSuccess});

  @override
  State<VerifyForm> createState() => _VerifyFormState();
}

class _VerifyFormState extends State<VerifyForm> {
  final _formKey = GlobalKey<FormState>();
  final _controllers = PersonForm.createControllers();

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PersonForm(controllers: _controllers, verify: true),
          PadButton(
            label: 'View My Details',
            expand: true,
            onPressed: () {
              if (!_formKey.currentState!.validate()) return;
              final values = PersonForm.valuesOf(_controllers, verify: true);
              widget.run(() async {
                await ApiClient.instance.request('students/verify', body: values);
                widget.onSuccess();
              });
            },
          ),
        ],
      ),
    );
  }
}

/// Course progress, bill receipt, Mark Entry, and day-by-day history matching `<History>`.
class CourseHistory extends StatelessWidget {
  final Map<String, dynamic> course;
  final VoidCallback? onCheckIn;
  final bool enteredToday;
  final void Function(String id, bool undo)? onMarkPresent;

  const CourseHistory({
    super.key,
    required this.course,
    this.onCheckIn,
    this.enteredToday = false,
    this.onMarkPresent,
  });

  @override
  Widget build(BuildContext context) {
    final student = course['student'] as Map<String, dynamic>? ?? {};
    final slot = course['slot'] as Map<String, dynamic>? ?? {};
    final bill = course['bill'] as Map<String, dynamic>?;
    final days = (course['days'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final todayStr = istToday();
    final nextPending = days.where((d) {
      final entry = d['entry'] as Map<String, dynamic>?;
      return entry?['status'] == 'Pending' &&
          (d['scheduledDate']?.toString() ?? '').compareTo(todayStr) >= 0;
    }).firstOrNull;
    final status = course['status']?.toString() ?? '';
    final canEnter = onCheckIn != null &&
        !enteredToday &&
        status == 'Active' &&
        (nextPending != null ||
            (course['endDate']?.toString() ?? '').compareTo(todayStr) < 0);
    final present = countAttendance(course, 'Present');
    final miss = countAttendance(course, 'Absent');
    final pct = ((present * 100) / 15).round();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${student['fullName']} · ${student['studentCode']}',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 4),
        Text(
          '${fmtDate(course['startDate']?.toString())} – ${fmtDate(course['endDate']?.toString())} · $status · ${slot['shift'] ?? ''} · ${slotRange(slot)} IST',
          style: const TextStyle(color: PadColors.slate, fontSize: 13),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(value: present / 15, minHeight: 8),
        ),
        const SizedBox(height: 6),
        Text(
          '$present of 15 completed ($pct%) · $miss missed · ${status == 'Cancelled' ? 0 : 15 - present} remaining',
          style: const TextStyle(color: PadColors.slate, fontSize: 13),
        ),
        if (bill != null) ...[
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: PadColors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    bill['paidAt'] != null
                        ? const PaidLabel()
                        : Text(
                            'Course bill',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                    Text(
                      '#${padBillNumber(bill['id'])}',
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Padmalaya Driving Training School',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                ),
                Text(
                  'Issued ${fmtDate(fmtStamp(bill['issuedAt']?.toString()).split(' ').first)} · ${bill['studentName']}',
                  style: const TextStyle(color: PadColors.slate, fontSize: 13),
                ),
                Text(
                  'Student ID ${bill['studentCode']}',
                  style: const TextStyle(color: PadColors.slate, fontSize: 13),
                ),
                const Divider(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Expanded(
                      child: Text(
                        'Driving course · 15 sessions completed',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          bill['paidAt'] != null ? 'Amount paid' : 'Amount due',
                          style: const TextStyle(
                            color: PadColors.slate,
                            fontSize: 12,
                          ),
                        ),
                        Text(
                          '₹${fmtInr(num.tryParse(bill['amount']?.toString() ?? '4000') ?? 4000)}',
                          style: Theme.of(context).textTheme.titleLarge,
                        ),
                      ],
                    ),
                  ],
                ),
                const Divider(height: 24),
                Text(
                  'Download before ${fmtStamp(bill['deleteAt']?.toString())} IST. Your course records will then be deleted.',
                  style: const TextStyle(color: PadColors.slate, fontSize: 12),
                ),
                const SizedBox(height: 12),
                DownloadBillButton(course: course),
              ],
            ),
          ),
        ],
        if (onCheckIn != null && bill == null) ...[
          const SizedBox(height: 14),
          if (enteredToday)
            const Text(
              'Attendance recorded today. One entry per day (IST).',
              style: TextStyle(
                color: PadColors.greenText,
                fontWeight: FontWeight.w600,
              ),
            )
          else if (canEnter)
            Wrap(
              spacing: 12,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                PadButton(label: 'Mark Entry', onPressed: onCheckIn),
                Text(
                  'Session ${present + 1} of 15 · Once per day, anytime (IST)',
                  style: const TextStyle(color: PadColors.slate, fontSize: 13),
                ),
              ],
            ),
        ],
        const SizedBox(height: 16),
        ...days.map((d) {
          final entry = d['entry'] as Map<String, dynamic>? ?? {};
          final daySlot = d['slot'] as Map<String, dynamic>? ?? {};
          final scheduled = d['scheduledDate']?.toString() ?? '';
          final stampStr = fmtStamp(entry['entryTimestamp']?.toString());
          final stampParts = stampStr == '—' ? <String>[] : stampStr.split(' ');
          final entryStatus = entry['status']?.toString() ?? '';
          final upcoming = scheduled.compareTo(todayStr) > 0 &&
              !(canEnter && nextPending?['entry']?['id'] == entry['id']);
          final displayStatus =
              upcoming && entryStatus == 'Pending' ? 'Upcoming' : entryStatus;
          final dayNumber = (entry['dayNumber'] as num?)?.toInt() ?? 0;

          return RecordCard(
            color: const Color(0xFFF9FBFE),
            title: 'Day $dayNumber',
            trailing: StatusBadge(displayStatus),
            rows: [
              MapEntry(
                'Entry date',
                Text(stampParts.isNotEmpty ? fmtDate(stampParts[0]) : '—'),
              ),
              MapEntry(
                'Time slot',
                Text(dayNumber > 15 ? 'Makeup' : slotRange(daySlot)),
              ),
              MapEntry(
                'Entry time (IST)',
                Text(
                  stampParts.length > 1 ? fmtEntryTime(stampParts[1]) : '—',
                ),
              ),
            ],
            actions: (onMarkPresent != null &&
                    status == 'Active' &&
                    (entryStatus == 'Present' ||
                        entryStatus == 'Pending' ||
                        entryStatus == 'Absent'))
                ? Row(
                    children: [
                      Checkbox(
                        value: entryStatus == 'Present',
                        onChanged: (_) => onMarkPresent!(
                          entry['id'].toString(),
                          entryStatus == 'Present',
                        ),
                      ),
                      const Text(
                        'Present',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  )
                : null,
          );
        }),
        const SizedBox(height: 6),
        Text(
          onMarkPresent != null
              ? 'Check or uncheck Present to mark or undo attendance for an active course. Changes are audited.'
              : 'Attendance includes student check-ins and entries recorded by the school.',
          style: const TextStyle(color: PadColors.slate, fontSize: 12),
        ),
      ],
    );
  }
}

class StudentPortal extends StatefulWidget {
  final Future<void> Function(Future<void> Function()) run;
  final VoidCallback onSignedOut;

  const StudentPortal({
    super.key,
    required this.run,
    required this.onSignedOut,
  });

  @override
  State<StudentPortal> createState() => _StudentPortalState();
}

class _StudentPortalState extends State<StudentPortal> {
  Map<String, dynamic>? _profile;
  String _error = '';
  bool _editing = false;
  Map<String, TextEditingController>? _editControllers;
  final _formKey = GlobalKey<FormState>();
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _load();
    _timer = Timer.periodic(
      const Duration(seconds: 5),
      (_) => _load(background: true),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _disposeEdit();
    super.dispose();
  }

  void _disposeEdit() {
    if (_editControllers != null) {
      for (final c in _editControllers!.values) {
        c.dispose();
      }
      _editControllers = null;
    }
  }

  Future<void> _load({bool background = false}) async {
    try {
      final data = await ApiClient.instance.request(
        'student/profile',
        background: background,
      );
      if (mounted) {
        setState(() {
          _profile = data as Map<String, dynamic>;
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

  @override
  Widget build(BuildContext context) {
    final b = _profile;
    if (b == null) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: padCardDecoration(),
          child: WaitBox(error: _error),
        ),
      );
    }

    final records = (b['records'] as List<dynamic>? ?? [])
        .cast<Map<String, dynamic>>();
    final personal = b['personalDetails'] as Map<String, dynamic>? ?? {};
    final course = b['course'] as Map<String, dynamic>?;
    final slot = b['slot'] as Map<String, dynamic>? ?? {};

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: padCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('My training', style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 10),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              StatusBadge(b['status']?.toString() ?? ''),
              Text(
                'Request ${b['requestCode']}',
                style: const TextStyle(color: PadColors.slate, fontSize: 13),
              ),
            ],
          ),
          if (records.length > 1) ...[
            const SizedBox(height: 14),
            const Text(
              'My requests',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 6),
            DropdownButtonFormField<String>(
              initialValue: b['id'].toString(),
              isExpanded: true,
              items: records
                  .map(
                    (r) => DropdownMenuItem(
                      value: r['id'].toString(),
                      child: Text(
                        '${fmtDate(r['requestedStartDate']?.toString())} · ${r['status']} · ${r['requestCode']}',
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  )
                  .toList(),
              onChanged: (id) {
                if (id == null) return;
                widget.run(() async {
                  await ApiClient.instance.request(
                    'student/select',
                    body: {'id': id},
                  );
                  _disposeEdit();
                  setState(() => _editing = false);
                  await _load();
                });
              },
            ),
          ],
          if ((b['rejectionReason']?.toString() ?? '').isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              b['rejectionReason'].toString(),
              style: const TextStyle(color: PadColors.redText),
            ),
          ],
          const SizedBox(height: 16),
          if (_editing && _editControllers != null)
            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PersonForm(controllers: _editControllers!, edit: true),
                  Row(
                    children: [
                      Expanded(
                        child: PadButton(
                          label: 'Save details',
                          onPressed: () {
                            if (!_formKey.currentState!.validate()) return;
                            final values = PersonForm.valuesOf(
                              _editControllers!,
                              edit: true,
                            );
                            widget.run(() async {
                              await ApiClient.instance.request(
                                'student/profile',
                                method: 'PATCH',
                                body: values,
                              );
                              _disposeEdit();
                              setState(() => _editing = false);
                              await _load();
                            });
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      PadButton(
                        label: 'Cancel',
                        ghost: true,
                        onPressed: () {
                          _disposeEdit();
                          setState(() => _editing = false);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            )
          else ...[
            DetailGrid(person: personal),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: PadButton(
                label: 'Edit details',
                onPressed: () {
                  _disposeEdit();
                  _editControllers = PersonForm.createControllers(personal);
                  setState(() => _editing = true);
                },
              ),
            ),
          ],
          const SizedBox(height: 20),
          if (course != null)
            CourseHistory(
              course: course,
              enteredToday: b['enteredToday'] == true,
              onCheckIn: () async {
                final ok = await showPadConfirm(
                  context,
                  'Confirm Entry for this session?',
                );
                if (!ok) return;
                widget.run(() async {
                  await ApiClient.instance.request(
                    'student/attendance/check-in',
                    body: {},
                  );
                  await _load();
                });
              },
            )
          else ...[
            Text(
              'Requested ${fmtDate(b['requestedStartDate']?.toString())} – ${fmtDate(b['requestedEndDate']?.toString())}',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 4),
            Text(
              '${slot['shift'] ?? ''} · ${slotRange(slot)} IST',
              style: const TextStyle(color: PadColors.slate),
            ),
          ],
        ],
      ),
    );
  }
}
