import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';
import 'admin.dart';
import 'api.dart';
import 'student.dart';
import 'theme.dart';
import 'widgets.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiClient.instance.init();
  runApp(const PadmalayaApp());
}

class PadmalayaApp extends StatelessWidget {
  const PadmalayaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Padmalaya Driving Training School',
      debugShowCheckedModeBanner: false,
      theme: buildPadmalayaTheme(),
      home: const HomeScreen(),
    );
  }
}

enum AppMode { home, student, admin }

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AppMode _mode = AppMode.home;
  bool _busy = false;
  OverlayEntry? _loadingOverlay;
  late String _date;
  String _slot = '';
  Map<String, dynamic> _settings = {};
  Timer? _settingsTimer;

  @override
  void initState() {
    super.initState();
    _date = addDays(istToday(), 1);
    _loadSettings();
    _settingsTimer = Timer.periodic(
      const Duration(seconds: 15),
      (_) => _loadSettings(background: true),
    );
  }

  @override
  void dispose() {
    _settingsTimer?.cancel();
    _hideLoadingOverlay();
    super.dispose();
  }

  void _showLoadingOverlay() {
    if (_loadingOverlay != null) return;
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    _loadingOverlay = OverlayEntry(
      builder: (_) => const AbsorbPointer(
        absorbing: true,
        child: ColoredBox(
          color: Color(0x4D06172D),
          child: Center(
            child: Material(
              color: PadColors.navy,
              elevation: 10,
              borderRadius: BorderRadius.all(Radius.circular(14)),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 22, vertical: 16),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        strokeWidth: 2.8,
                        color: PadColors.yellow,
                      ),
                    ),
                    SizedBox(width: 14),
                    Text(
                      'Updating…',
                      style: TextStyle(
                        color: PadColors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(_loadingOverlay!);
  }

  void _hideLoadingOverlay() {
    _loadingOverlay?.remove();
    _loadingOverlay = null;
  }

  Future<void> _loadSettings({bool background = false}) async {
    try {
      final data = await ApiClient.instance.request(
        'settings',
        background: background,
      );
      if (mounted && data is Map<String, dynamic>) {
        setState(() => _settings = data);
      }
    } catch (_) {
      // Non-blocking on initial home load; slot picker surfaces connectivity errors.
    }
  }

  Future<void> _run(Future<void> Function() fn) async {
    if (_busy) return;
    _busy = true;
    _showLoadingOverlay();
    try {
      await fn();
    } on ApiException catch (e) {
      if (mounted) {
        showPadToast(context, e.message);
        if (e.message == 'Sign in again') {
          setState(() => _mode = AppMode.home);
        }
      }
    } catch (e) {
      if (mounted) showPadToast(context, e.toString());
    } finally {
      _hideLoadingOverlay();
      _busy = false;
    }
  }

  Future<void> _logout() => _run(() async {
        final role = _mode == AppMode.student ? 'student' : 'admin';
        await ApiClient.instance.request('$role/logout', body: {});
        await ApiClient.instance.clearSession();
        if (mounted) setState(() => _mode = AppMode.home);
      });

  void _openBooking() {
    showPadModal(
      context,
      title: 'New Booking',
      builder: (ctx) => BookingFlow(
        initialDate: _date,
        initialSlot: _slot,
        run: _run,
        onClose: () => Navigator.of(ctx).pop(),
      ),
    );
  }

  void _openVerify() {
    showPadModal(
      context,
      title: 'See My Details',
      builder: (ctx) => VerifyForm(
        run: _run,
        onSuccess: () {
          Navigator.of(ctx).pop();
          setState(() => _mode = AppMode.student);
        },
      ),
    );
  }

  void _openAdminLogin() {
    showPadModal(
      context,
      title: 'Admin Login',
      builder: (ctx) => _AdminLoginForm(
        run: _run,
        onSuccess: () {
          Navigator.of(ctx).pop();
          setState(() => _mode = AppMode.admin);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          BrandHeader(
            settings: _settings,
            loggedIn: _mode != AppMode.home,
            onLogout: _logout,
            onAdminLogin: _openAdminLogin,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: () => _loadSettings(),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 20, 16, 28),
                child: _mode == AppMode.home
                    ? _buildHomeBody()
                    : _mode == AppMode.student
                        ? StudentPortal(
                            run: _run,
                            onSignedOut: () =>
                                setState(() => _mode = AppMode.home),
                          )
                        : AdminPortal(
                            run: _run,
                            onLogout: _logout,
                            onSignedOut: () =>
                                setState(() => _mode = AppMode.home),
                          ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHomeBody() {
    final contactStr = _settings['contact']?.toString() ?? '';
    final addressStr = _settings['address']?.toString() ?? '';
    final feesStr = _settings['fees']?.toString() ?? '';
    final phoneList = contactStr
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Hero card matching mobile web layout: clean text on top, car scene cleanly below.
        Container(
          decoration: BoxDecoration(
            color: PadColors.heroBg,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFDCE8F6)),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 26,
                          height: 3.5,
                          decoration: BoxDecoration(
                            color: PadColors.yellowBar,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 9),
                        const Text(
                          'STUDENT PORTAL',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.8,
                            color: PadColors.navyText,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    RichText(
                      text: const TextSpan(
                        style: TextStyle(
                          fontSize: 36,
                          fontWeight: FontWeight.w700,
                          height: 1.05,
                          letterSpacing: -1.5,
                          color: PadColors.navyText,
                        ),
                        children: [
                          TextSpan(text: 'Welcome to\nPadmalaya'),
                          TextSpan(
                            text: '.',
                            style: TextStyle(color: PadColors.yellowDot),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      'Book your driving lessons and track your training in one place.',
                      style: TextStyle(
                        fontSize: 14.5,
                        color: PadColors.heroSubtext,
                        height: 1.42,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Wrap(
                      spacing: 10,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.calendar_month_outlined,
                              size: 16,
                              color: PadColors.navyText,
                            ),
                            SizedBox(width: 5),
                            Text(
                              '15-day course',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: PadColors.navyText,
                              ),
                            ),
                          ],
                        ),
                        Container(
                          width: 1,
                          height: 14,
                          color: const Color(0xFFBDCCDE),
                        ),
                        const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.access_time_rounded,
                              size: 16,
                              color: PadColors.navyText,
                            ),
                            SizedBox(width: 5),
                            Text(
                              '30 min daily',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: PadColors.navyText,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              SizedBox(
                height: 170,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    SvgPicture.asset(
                      'assets/drive.svg',
                      fit: BoxFit.cover,
                      alignment: Alignment.bottomCenter,
                    ),
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.center,
                          colors: [
                            PadColors.heroBg,
                            Color(0x00EAF4FF),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        // Primary action card: New Booking
        _ActionCard(
          primary: true,
          icon: Icons.event_available_outlined,
          title: 'New Booking',
          subtitle: 'Register for a new 15-day driving training course.',
          onTap: _openBooking,
        ),
        const SizedBox(height: 14),
        // Secondary action card: See My Details
        _ActionCard(
          primary: false,
          icon: Icons.assignment_outlined,
          title: 'See My Details',
          subtitle:
              'View your training schedule, personal information and daily attendance.',
          onTap: _openVerify,
        ),
        const SizedBox(height: 18),
        // Slot Availability card (non-selectable solid black text on home screen)
        Container(
          padding: const EdgeInsets.all(20),
          decoration: padCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Slot Availability',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              const Wrap(
                spacing: 14,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.wb_sunny_outlined,
                        size: 18,
                        color: PadColors.sunOrange,
                      ),
                      SizedBox(width: 6),
                      Text(
                        '5 AM – 11 AM',
                        style: TextStyle(
                          color: Color(0xFF50617A),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.wb_twilight_rounded,
                        size: 18,
                        color: PadColors.sunOrange,
                      ),
                      SizedBox(width: 6),
                      Text(
                        '2 PM – 6 PM',
                        style: TextStyle(
                          color: Color(0xFF50617A),
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SlotPicker(
                date: _date,
                onDate: (d) => setState(() => _date = d),
                slot: _slot,
                onSelect: (s) => setState(() => _slot = s),
                plain: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        // Footer contact card
        Container(
          padding: const EdgeInsets.all(20),
          decoration: padCardDecoration(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Contact the school admin',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  color: PadColors.navyText,
                ),
              ),
              const SizedBox(height: 12),
              if (phoneList.isEmpty && addressStr.isEmpty)
                const Text(
                  'Contact details have not been published.',
                  style: TextStyle(color: PadColors.slate),
                )
              else
                Wrap(
                  spacing: 16,
                  runSpacing: 10,
                  children: [
                    ...phoneList.map((raw) {
                      final digits = raw.replaceAll(RegExp(r'\D'), '');
                      final prefix = digits.length == 10
                          ? '+91'
                          : raw.startsWith('+')
                              ? '+'
                              : '';
                      return InkWell(
                        onTap: () => launchUrl(Uri.parse('tel:$prefix$digits')),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.phone_outlined,
                              size: 18,
                              color: PadColors.navyLink,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              raw,
                              style: const TextStyle(
                                color: PadColors.navyLink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                    if (addressStr.isNotEmpty)
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 18,
                            color: PadColors.navyText,
                          ),
                          const SizedBox(width: 6),
                          Flexible(child: Text(addressStr)),
                        ],
                      ),
                    if (feesStr.isNotEmpty)
                      Text(
                        'Course fees · $feesStr',
                        style: const TextStyle(color: PadColors.slate),
                      ),
                  ],
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ActionCard extends StatelessWidget {
  final bool primary;
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ActionCard({
    required this.primary,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: primary ? PadColors.navyDark : PadColors.white,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: primary ? PadColors.navyDark : PadColors.border,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0A15345A),
                blurRadius: 14,
                offset: Offset(0, 4),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: primary ? PadColors.yellowCard : PadColors.softIconBg,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  icon,
                  size: 27,
                  color: primary ? PadColors.navyBorder : PadColors.navySoft,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                        color: primary ? PadColors.white : PadColors.navyText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: primary
                            ? PadColors.actionSubtext
                            : PadColors.slate,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_rounded,
                size: 24,
                color: primary ? PadColors.yellowCard : PadColors.navyText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AdminLoginForm extends StatefulWidget {
  final Future<void> Function(Future<void> Function()) run;
  final VoidCallback onSuccess;

  const _AdminLoginForm({required this.run, required this.onSuccess});

  @override
  State<_AdminLoginForm> createState() => _AdminLoginFormState();
}

class _AdminLoginFormState extends State<_AdminLoginForm> {
  final _password = TextEditingController();
  bool _visible = false;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Password',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _password,
                obscureText: !_visible,
                autofocus: true,
                onSubmitted: (_) => _submit(),
              ),
            ),
            const SizedBox(width: 8),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => setState(() => _visible = !_visible),
              child: Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: PadColors.softBg,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _visible
                      ? Icons.visibility_off_outlined
                      : Icons.visibility_outlined,
                  size: 20,
                  color: PadColors.tabText,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: PadButton(label: 'Login', onPressed: _submit)),
            const SizedBox(width: 10),
            PadButton(
              label: 'Cancel',
              ghost: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        ),
      ],
    );
  }

  void _submit() {
    final pwd = _password.text;
    if (pwd.isEmpty) return;
    widget.run(() async {
      await ApiClient.instance.request('admin/login', body: {'password': pwd});
      widget.onSuccess();
    });
  }
}
