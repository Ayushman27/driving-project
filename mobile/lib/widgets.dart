import 'dart:async';
import 'package:flutter/material.dart';
import 'api.dart';
import 'theme.dart';

const List<String> kShifts = ['Morning', 'Evening'];

/// Brand header matching <header> on the web app.
/// Triple-tapping the profile icon within 1.2s toggles the Admin Login menu.
class BrandHeader extends StatefulWidget {
  final Map<String, dynamic> settings;
  final bool loggedIn;
  final VoidCallback? onLogout;
  final VoidCallback? onAdminLogin;

  const BrandHeader({
    super.key,
    required this.settings,
    this.loggedIn = false,
    this.onLogout,
    this.onAdminLogin,
  });

  @override
  State<BrandHeader> createState() => _BrandHeaderState();
}

class _BrandHeaderState extends State<BrandHeader> {
  final List<DateTime> _taps = [];
  final GlobalKey _profileKey = GlobalKey();

  Future<void> _onProfileTap() async {
    final now = DateTime.now();
    _taps.removeWhere((t) => now.difference(t).inMilliseconds > 1200);
    _taps.add(now);
    if (_taps.length < 3) return;
    _taps.clear();

    final box = _profileKey.currentContext?.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null) return;

    final topLeft = box.localToGlobal(Offset.zero, ancestor: overlay);
    final rect = topLeft & box.size;
    final position = RelativeRect.fromRect(
      Rect.fromLTWH(rect.left, rect.bottom + 6, rect.width, 0),
      Offset.zero & overlay.size,
    );

    final choice = await showMenu<String>(
      context: context,
      position: position,
      elevation: 8,
      color: PadColors.navy,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      items: const [
        PopupMenuItem<String>(
          value: 'admin',
          height: 42,
          child: Text(
            'Admin Login',
            style: TextStyle(
              color: PadColors.white,
              fontWeight: FontWeight.w600,
              fontSize: 13.5,
            ),
          ),
        ),
      ],
    );
    if (choice == 'admin' && mounted) {
      widget.onAdminLogin?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final logoUrl = widget.settings['logo']?.toString() ?? '';
    return Container(
      decoration: const BoxDecoration(
        color: PadColors.white,
        border: Border(bottom: BorderSide(color: PadColors.headerBorder)),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Row(
            children: [
              // Cropped school emblem matching .school-emblem in src/style.css
              if (logoUrl.startsWith('https://'))
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: Image.network(
                    logoUrl,
                    width: 48,
                    height: 44,
                    fit: BoxFit.contain,
                    errorBuilder: (_, _, _) => const _DefaultEmblem(),
                  ),
                )
              else
                const _DefaultEmblem(),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Padmalaya',
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.7,
                        color: PadColors.navyText,
                        height: 1.15,
                      ),
                    ),
                    Text(
                      'Driving Training School',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: PadColors.navyText,
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.loggedIn)
                PadButton(
                  label: 'Logout',
                  ghost: true,
                  onPressed: widget.onLogout,
                )
              else
                InkWell(
                  key: _profileKey,
                  onTap: _onProfileTap,
                  borderRadius: BorderRadius.circular(24),
                  child: Padding(
                    padding: const EdgeInsets.all(2),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: PadColors.profileBg,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.person_outline_rounded,
                            color: PadColors.navyText,
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 2),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 16,
                          color: PadColors.navyText,
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DefaultEmblem extends StatelessWidget {
  const _DefaultEmblem();

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 56,
        height: 42,
        child: OverflowBox(
          maxWidth: 138,
          maxHeight: 138,
          alignment: const Alignment(0, -0.04),
          child: Image.asset('assets/padmalaya.png', fit: BoxFit.contain),
        ),
      ),
    );
  }
}

class PadButton extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool ghost;
  final bool danger;
  final bool expand;
  final EdgeInsetsGeometry? padding;

  const PadButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.ghost = false,
    this.danger = false,
    this.expand = false,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    final bg = danger
        ? PadColors.redText
        : ghost
            ? PadColors.softBg
            : PadColors.navy;
    final fg = ghost ? PadColors.tabText : PadColors.white;
    final btn = ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        elevation: 0,
        backgroundColor: bg,
        foregroundColor: fg,
        disabledBackgroundColor: bg.withValues(alpha: 0.55),
        disabledForegroundColor: fg.withValues(alpha: 0.85),
        padding: padding ??
            const EdgeInsets.symmetric(horizontal: 17, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
      ),
      child: Row(
        mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 18),
            const SizedBox(width: 8),
          ],
          Flexible(child: Text(label, overflow: TextOverflow.ellipsis)),
        ],
      ),
    );
    return expand ? SizedBox(width: double.infinity, child: btn) : btn;
  }
}

class StatusBadge extends StatelessWidget {
  final String value;
  final Widget? child;
  const StatusBadge(this.value, {super.key, this.child});

  @override
  Widget build(BuildContext context) {
    final st = statusStyleOf(value);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: st.bg,
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: st.border),
      ),
      child: child ??
          Text(
            value,
            style: TextStyle(
              color: st.fg,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              height: 1.1,
            ),
          ),
    );
  }
}

class PaidLabel extends StatelessWidget {
  const PaidLabel({super.key});

  @override
  Widget build(BuildContext context) {
    return const Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.check_circle_outline_rounded, color: PadColors.emerald700, size: 18),
        SizedBox(width: 6),
        Text(
          'Bill Paid',
          style: TextStyle(
            color: PadColors.emerald700,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class WaitBox extends StatelessWidget {
  final String? error;
  const WaitBox({super.key, this.error});

  @override
  Widget build(BuildContext context) {
    if (error != null && error!.isNotEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: PadColors.redBg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: PadColors.redBorder),
        ),
        child: Text(
          error!,
          style: const TextStyle(
            color: PadColors.redText,
            fontWeight: FontWeight.w500,
          ),
        ),
      );
    }
    return Container(
      height: 112,
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Center(
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      ),
    );
  }
}

class DetailGrid extends StatelessWidget {
  final Map<String, dynamic> person;
  const DetailGrid({super.key, required this.person});

  static const _fields = {
    'fullName': 'Full name',
    'phoneNumber': 'Mobile number',
    'alternatePhone': 'Alternate mobile',
    'email': 'Email address',
    'dateOfBirth': 'Date of birth',
    'address': 'Address',
  };

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 16,
      runSpacing: 12,
      children: _fields.entries.map((entry) {
        final val = person[entry.key]?.toString() ?? '';
        return SizedBox(
          width: entry.key == 'address' ? double.infinity : 148,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                entry.value,
                style: const TextStyle(fontSize: 12, color: PadColors.slateLight),
              ),
              const SizedBox(height: 2),
              Text(
                val.isEmpty ? '—' : val,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: PadColors.navyText,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

class PersonForm extends StatelessWidget {
  final Map<String, TextEditingController> controllers;
  final bool edit;
  final bool verify;

  const PersonForm({
    super.key,
    required this.controllers,
    this.edit = false,
    this.verify = false,
  });

  static const _labels = {
    'fullName': 'Full name',
    'phoneNumber': 'Mobile number',
    'alternatePhone': 'Alternate mobile',
    'email': 'Email address',
    'dateOfBirth': 'Date of birth',
    'address': 'Address',
  };

  static Map<String, TextEditingController> createControllers([
    Map<String, dynamic>? initial,
  ]) {
    return {
      for (final key in _labels.keys)
        key: TextEditingController(text: initial?[key]?.toString() ?? ''),
    };
  }

  static Map<String, String> valuesOf(Map<String, TextEditingController> c,
      {bool edit = false, bool verify = false}) {
    final out = <String, String>{};
    for (final key in _labels.keys) {
      if (edit && key == 'phoneNumber') continue;
      if (verify && key != 'fullName' && key != 'phoneNumber') continue;
      out[key] = c[key]!.text.trim();
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final keys = _labels.keys.where((k) {
      if (edit && k == 'phoneNumber') return false;
      if (verify && k != 'fullName' && k != 'phoneNumber') return false;
      return true;
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: keys.map((k) {
        final required = k == 'fullName' || k == 'phoneNumber' || k == 'address';
        final mobile = k == 'phoneNumber' || k == 'alternatePhone';
        final dob = k == 'dateOfBirth';
        return Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${_labels[k]}${required ? ' *' : ' (optional)'}',
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: PadColors.navyText,
                ),
              ),
              const SizedBox(height: 6),
              TextFormField(
                controller: controllers[k],
                readOnly: dob,
                keyboardType: mobile
                    ? TextInputType.phone
                    : k == 'email'
                        ? TextInputType.emailAddress
                        : TextInputType.text,
                onTap: dob
                    ? () async {
                        final now = DateTime.now();
                        final picked = await showDatePicker(
                          context: context,
                          initialDate: DateTime(now.year - 20, now.month, now.day),
                          firstDate: DateTime(1920),
                          lastDate: now.subtract(const Duration(days: 1)),
                        );
                        if (picked != null) {
                          controllers[k]!.text =
                              '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                        }
                      }
                    : null,
                decoration: InputDecoration(
                  hintText: dob ? 'YYYY-MM-DD' : null,
                  suffixIcon: dob
                      ? const Icon(Icons.calendar_today_outlined, size: 18)
                      : null,
                ),
                validator: (val) {
                  final s = (val ?? '').trim();
                  if (required && s.isEmpty) return 'Required';
                  if (k == 'fullName' && s.length < 2) return 'Enter full name';
                  if (k == 'address' && s.length < 3) return 'Enter address';
                  if (mobile && s.isNotEmpty) {
                    final norm = s
                        .replaceAll(RegExp(r'[ ()-]'), '')
                        .replaceFirst(RegExp(r'^(?:\+?91|0)(?=\d{10}$)'), '');
                    if (!RegExp(r'^[6-9]\d{9}$').hasMatch(norm)) {
                      return 'Enter a valid 10-digit Indian mobile number';
                    }
                  }
                  if (k == 'email' && s.isNotEmpty && !s.contains('@')) {
                    return 'Enter a valid email address';
                  }
                  return null;
                },
              ),
            ],
          ),
        );
      }).toList(),
    );
  }
}

/// Slot availability grid matching `<Slots>` in src/ui.jsx.
/// When [plain] is true (main page), renders non-selectable solid black cards without colors or legend.
class SlotPicker extends StatefulWidget {
  final String date;
  final ValueChanged<String> onDate;
  final String slot;
  final ValueChanged<String> onSelect;
  final String? end;
  final String? exclude;
  final bool plain;

  const SlotPicker({
    super.key,
    required this.date,
    required this.onDate,
    required this.slot,
    required this.onSelect,
    this.end,
    this.exclude,
    this.plain = false,
  });

  @override
  State<SlotPicker> createState() => _SlotPickerState();
}

class _SlotPickerState extends State<SlotPicker> {
  late String _shift;
  List<dynamic>? _slots;
  String _error = '';
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _shift = widget.slot.compareTo('14') >= 0 && widget.slot.isNotEmpty
        ? 'Evening'
        : 'Morning';
    _load();
    _timer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _load(background: true),
    );
  }

  @override
  void didUpdateWidget(covariant SlotPicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.date != widget.date ||
        oldWidget.end != widget.end ||
        oldWidget.exclude != widget.exclude) {
      setState(() => _slots = null);
      _load();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load({bool background = false}) async {
    try {
      final q = StringBuffer('slots/availability?date=${widget.date}');
      if (widget.end != null && widget.end!.isNotEmpty) {
        q.write('&end=${widget.end}');
      }
      if (widget.exclude != null && widget.exclude!.isNotEmpty) {
        q.write('&exclude=${widget.exclude}');
      }
      final data = await ApiClient.instance.request(
        q.toString(),
        background: background,
      );
      if (mounted) {
        setState(() {
          _slots = data as List<dynamic>;
          _error = '';
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  Future<void> _pickDate() async {
    final todayStr = istToday();
    final minParts = todayStr.split('-').map(int.parse).toList();
    final curParts = widget.date.split('-').map(int.parse).toList();
    final minDate = DateTime(minParts[0], minParts[1], minParts[2]);
    var initial = DateTime(curParts[0], curParts[1], curParts[2]);
    if (initial.isBefore(minDate)) initial = minDate;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: minDate,
      lastDate: DateTime(minParts[0] + 2, 12, 31),
    );
    if (picked != null) {
      final iso =
          '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
      widget.onDate(iso);
      widget.onSelect('');
    }
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _slots
            ?.cast<Map<String, dynamic>>()
            .where((s) => s['shift'] == _shift)
            .toList() ??
        const <Map<String, dynamic>>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Morning / Evening toggle
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: PadColors.softBg,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: kShifts.map((s) {
              final on = _shift == s;
              return Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(9),
                  onTap: () {
                    setState(() => _shift = s);
                    widget.onSelect('');
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    decoration: BoxDecoration(
                      color: on ? PadColors.navyDark : Colors.transparent,
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          s == 'Morning'
                              ? Icons.wb_sunny_outlined
                              : Icons.wb_twilight_rounded,
                          size: 18,
                          color: on ? PadColors.white : PadColors.tabText,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          s,
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: on ? PadColors.white : PadColors.tabText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 12),
        // Start date row
        Row(
          children: [
            const Text(
              'Start date',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: PadColors.navyText,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(9),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: PadColors.white,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(color: PadColors.inputBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        fmtDate(widget.date),
                        style: const TextStyle(color: PadColors.navyText),
                      ),
                      const Icon(
                        Icons.calendar_today_outlined,
                        size: 17,
                        color: PadColors.navyText,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '${fmtDate(widget.date)} – ${fmtDate(widget.end ?? addDays(widget.date, 14))} · ${widget.end != null ? 'Remaining days' : '15 days'} · 30 min daily · IST',
          style: const TextStyle(fontSize: 13, color: PadColors.slate),
        ),
        const SizedBox(height: 14),
        if (_slots == null)
          WaitBox(error: _error)
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filtered.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 3.1,
            ),
            itemBuilder: (_, i) {
              final s = filtered[i];
              final id = s['id'].toString();
              final status = s['status'].toString();
              if (widget.plain) {
                return Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: PadColors.slotNeutralBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: PadColors.slotBorder),
                  ),
                  child: Text(
                    slotRange(s),
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: Colors.black,
                    ),
                  ),
                );
              }
              final selected = widget.slot == id;
              final disabled = status == 'Unavailable' || status == 'Booked';
              final st = statusStyleOf(selected ? 'Selected' : status);
              return InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: disabled ? null : () => widget.onSelect(id),
                child: Container(
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: BoxDecoration(
                    color: st.bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: st.border),
                  ),
                  child: Text(
                    slotRange(s),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: st.fg,
                    ),
                  ),
                ),
              );
            },
          ),
        if (!widget.plain) ...[
          const SizedBox(height: 14),
          const Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              StatusBadge('Available'),
              StatusBadge('Booked'),
              StatusBadge('Pending'),
              StatusBadge('Unavailable'),
              StatusBadge('Selected'),
            ],
          ),
        ],
      ],
    );
  }
}

/// Compact vertical card replacing HTML table rows on mobile screens (matches src/style.css .records).
class RecordCard extends StatelessWidget {
  final String title;
  final Widget? trailing;
  final List<MapEntry<String, Widget>> rows;
  final Widget? actions;
  final Color color;

  const RecordCard({
    super.key,
    required this.title,
    this.trailing,
    required this.rows,
    this.actions,
    this.color = PadColors.white,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: PadColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                    color: PadColors.navyText,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const Divider(height: 16, color: Color(0xFFE6EDF5)),
          ...rows.map(
            (e) => Padding(
              padding: const EdgeInsets.symmetric(vertical: 3.5),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    e.key,
                    style: const TextStyle(fontSize: 12, color: PadColors.slate),
                  ),
                  const SizedBox(width: 12),
                  Flexible(
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: e.value,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (actions != null) ...[
            const SizedBox(height: 10),
            actions!,
          ],
        ],
      ),
    );
  }
}

/// Modal dialog wrapper matching `<Modal>` in src/ui.jsx.
Future<T?> showPadModal<T>(
  BuildContext context, {
  required String title,
  required Widget Function(BuildContext dialogContext) builder,
}) {
  return showDialog<T>(
    context: context,
    barrierColor: const Color(0xA806172D),
    builder: (ctx) => Dialog(
      backgroundColor: PadColors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 680,
          maxHeight: MediaQuery.of(ctx).size.height * 0.9,
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                        color: PadColors.navyText,
                      ),
                    ),
                  ),
                  InkWell(
                    onTap: () => Navigator.of(ctx).pop(),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: PadColors.softBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.close_rounded,
                        size: 19,
                        color: PadColors.tabText,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Flexible(
                child: SingleChildScrollView(child: builder(ctx)),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<bool> showPadConfirm(BuildContext context, String message,
    {bool danger = false, String confirmLabel = 'Confirm'}) async {
  final res = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: PadColors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: Text(
        message,
        style: const TextStyle(fontSize: 14, color: PadColors.navyText),
      ),
      actions: [
        PadButton(
          label: 'Cancel',
          ghost: true,
          onPressed: () => Navigator.of(ctx).pop(false),
        ),
        PadButton(
          label: confirmLabel,
          danger: danger,
          onPressed: () => Navigator.of(ctx).pop(true),
        ),
      ],
    ),
  );
  return res ?? false;
}

void showPadToast(BuildContext context, String message, {bool error = true}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(
        message,
        style: const TextStyle(fontWeight: FontWeight.w600),
      ),
      backgroundColor: error ? PadColors.toastRed : PadColors.greenText,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ),
  );
}
