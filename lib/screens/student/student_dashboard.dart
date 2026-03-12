import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/screens/auth/login_screen.dart';
import 'package:frontend/services/api_service.dart';
import 'package:frontend/screens/student/student_attendance_screen.dart';
import 'package:frontend/screens/student/materials_screen.dart';
import 'package:frontend/screens/student/student_events_screen.dart';

// ─────────────────────────────────────────────
//  SHARED COLOR PALETTE
// ─────────────────────────────────────────────
class AppColors {
  static const ink    = Color(0xFF0D0D14);
  static const paper  = Color(0xFFF5F4EF);
  static const accent = Color(0xFF5B4FE9);
  static const accent2= Color(0xFFE9734F);
  static const accent3= Color(0xFF4FE9A0);
  static const muted  = Color(0xFF8A8A99);
  static const border = Color(0xFFE8E7E2);
  static const success= Color(0xFF2ECC8F);
  static const danger = Color(0xFFF05A5A);
  static const warn   = Color(0xFFF0A030);
}

// ─────────────────────────────────────────────
//  ROOT DASHBOARD
// ─────────────────────────────────────────────
class StudentDashboard extends StatefulWidget {
  const StudentDashboard({super.key});
  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard>
    with TickerProviderStateMixin {
  int _currentIndex = 0;
  List<dynamic> _attendanceSummary = [];
  bool _isLoading = true;
  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 600));
    _fadeAnim =
        CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeOut);
    _fetchAttendance();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchAttendance() async {
    final user =
        Provider.of<AuthProvider>(context, listen: false).user;
    if (user == null) return;
    try {
      final response = await ApiService.get(
          '/student/attendance?student_id=${user['id']}&semester=${user['current_semester']}');
      if (mounted) {
        setState(() {
          _attendanceSummary = response;
          _isLoading = false;
        });
        _fadeCtrl.forward();
      }
    } catch (_) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _updateSemester(int newSemester) async {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user == null) return;

    try {
      await ApiService.put('/student/semester', {
        'student_id': user['id'],
        'new_semester': newSemester,
      });

      // Update the user data in AuthProvider
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final updatedUser = Map<String, dynamic>.from(user);
      updatedUser['current_semester'] = newSemester;
      authProvider.setUser(updatedUser);

      // Refresh attendance data for new semester
      _fetchAttendance();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Semester updated successfully!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update semester: $e'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _showSemesterChangeDialog() {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    final currentSem = user?['current_semester'] ?? 1;
    int selectedSem = currentSem;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Change Semester',
              style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Select your new semester. This will update your subjects and attendance data.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13)),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                value: selectedSem,
                decoration: InputDecoration(
                  labelText: 'Semester',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                items: List.generate(6, (i) => i + 1).map((sem) =>
                  DropdownMenuItem(value: sem, child: Text('Semester $sem'))
                ).toList(),
                onChanged: (value) => setState(() => selectedSem = value!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _updateSemester(selectedSem);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: const Text('Update Semester'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      SystemUiOverlayStyle.light.copyWith(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    final pages = [
      _HomeTab(
          attendanceSummary: _attendanceSummary,
          isLoading: _isLoading,
          fadeAnim: _fadeAnim,
          onSemesterChange: _showSemesterChangeDialog),
      _AttendanceTab(
          attendanceSummary: _attendanceSummary,
          isLoading: _isLoading),
      const StudentMaterialsScreen(),
      const StudentEventsScreen(),
      const _ProfileTab(),
    ];

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        child: KeyedSubtree(
            key: ValueKey(_currentIndex),
            child: pages[_currentIndex]),
      ),
      bottomNavigationBar: _BottomNav(
        currentIndex: _currentIndex,
        onTap: (i) => setState(() => _currentIndex = i),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  BOTTOM NAV
// ─────────────────────────────────────────────
class _BottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  const _BottomNav({required this.currentIndex, required this.onTap});

  static const _items = [
    (label: 'Home',       icon: Icons.grid_view_outlined,      activeIcon: Icons.grid_view_rounded),
    (label: 'Attendance', icon: Icons.calendar_month_outlined,  activeIcon: Icons.calendar_month_rounded),
    (label: 'Materials',  icon: Icons.library_books_outlined,   activeIcon: Icons.library_books_rounded),
    (label: 'Events',     icon: Icons.celebration_outlined,     activeIcon: Icons.celebration_rounded),
    (label: 'Profile',    icon: Icons.person_outline_rounded,   activeIcon: Icons.person_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_items.length, (i) {
              final active = currentIndex == i;
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => onTap(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeInOut,
                  padding: EdgeInsets.symmetric(
                      horizontal: active ? 14 : 10, vertical: 8),
                  decoration: BoxDecoration(
                    color: active ? AppColors.ink : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        active
                            ? _items[i].activeIcon
                            : _items[i].icon,
                        size: 20,
                        color: active ? Colors.white : AppColors.muted,
                      ),
                      if (active) ...[
                        const SizedBox(width: 6),
                        Text(_items[i].label,
                            style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.2)),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  HOME TAB
// ─────────────────────────────────────────────
class _HomeTab extends StatelessWidget {
  final List<dynamic> attendanceSummary;
  final bool isLoading;
  final Animation<double> fadeAnim;
  final VoidCallback? onSemesterChange;
  const _HomeTab({
    required this.attendanceSummary,
    required this.isLoading,
    required this.fadeAnim,
    this.onSemesterChange,
  });

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).user;

    int totalL = 0, totalP = 0;
    for (final s in attendanceSummary) {
      totalL += (s['total_sessions'] as int? ?? 0);
      totalP += (s['present_count'] as int? ?? 0);
    }
    final pct =
        totalL == 0 ? 0 : (totalP / totalL * 100).round();

    return FadeTransition(
      opacity: fadeAnim,
      child: CustomScrollView(
        slivers: [
          // ── Dark header ──
          SliverToBoxAdapter(
              child: _HomeHeader(user: user, overallPct: pct, onSemesterChange: onSemesterChange)),

          // ── Stat cards ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            sliver: SliverToBoxAdapter(
              child: Row(children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.pie_chart_rounded,
                    iconBg: AppColors.accent.withOpacity(0.1),
                    iconColor: AppColors.accent,
                    value: '$pct%',
                    label: 'Attendance',
                    valueColor: pct < 75
                        ? AppColors.warn
                        : AppColors.success,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: _StatCard(
                    icon: Icons.auto_stories_rounded,
                    iconBg: AppColors.accent2.withOpacity(0.1),
                    iconColor: AppColors.accent2,
                    value: '${attendanceSummary.length}',
                    label: 'Subjects',
                  ),
                ),
              ]),
            ),
          ),

          // ── Section title ──
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
            sliver: SliverToBoxAdapter(
              child: Row(
                children: [
                  const Text('My Subjects',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          color: AppColors.ink)),
                  const Spacer(),
                  Text('See all',
                      style: TextStyle(
                          color: AppColors.accent,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                ],
              ),
            ),
          ),

          // ── Horizontal subject scroll ──
          SliverToBoxAdapter(
            child: SizedBox(
              height: 130,
              child: isLoading
                  ? const Center(
                      child: CircularProgressIndicator(
                          color: AppColors.accent, strokeWidth: 2))
                  : attendanceSummary.isEmpty
                      ? const Center(
                          child: Text('No subjects yet',
                              style:
                                  TextStyle(color: AppColors.muted)))
                      : ListView.separated(
                          scrollDirection: Axis.horizontal,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20),
                          itemCount: attendanceSummary.length,
                          separatorBuilder: (_, __) =>
                              const SizedBox(width: 12),
                          itemBuilder: (ctx, i) {
                            final s = attendanceSummary[i];
                            final p = s['total_sessions'] == 0
                                ? 0
                                : ((s['present_count'] /
                                            s['total_sessions']) *
                                        100)
                                    .round();
                            return _SubjectMiniCard(
                              name: s['subject_name'] ?? '',
                              percentage: p,
                              onTap: () => Navigator.push(
                                  ctx,
                                  MaterialPageRoute(
                                      builder: (_) =>
                                          StudentAttendanceScreen(
                                            subjectId:
                                                s['subject_id'],
                                            subjectName:
                                                s['subject_name'],
                                          ))),
                            );
                          },
                        ),
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  HOME HEADER
// ─────────────────────────────────────────────
class _HomeHeader extends StatelessWidget {
  final Map? user;
  final int overallPct;
  final VoidCallback? onSemesterChange;
  const _HomeHeader({this.user, required this.overallPct, this.onSemesterChange});

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.of(context).padding.top;
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: AppColors.ink,
        borderRadius:
            BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      padding: EdgeInsets.fromLTRB(20, top + 14, 20, 26),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // decorative circles — clipped to container
          Positioned(
            top: -40,
            right: -30,
            child: _Circle(180, AppColors.accent.withOpacity(0.12)),
          ),
          Positioned(
            bottom: -60,
            left: -40,
            child: _Circle(160, AppColors.accent2.withOpacity(0.1)),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // top row
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.accent.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.school_rounded,
                        color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 10),
                  const Text('TRCAC',
                      style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 17,
                          letterSpacing: 1.5)),
                  const Spacer(),
                  // avatar with gradient ring
                  Container(
                    width: 40,
                    height: 40,
                    padding: const EdgeInsets.all(2),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(colors: [
                        AppColors.accent,
                        AppColors.accent2
                      ]),
                    ),
                    child: CircleAvatar(
                      backgroundColor: AppColors.ink,
                      child: Text(
                        (user?['name'] as String? ?? 'S')
                            .substring(0, 1)
                            .toUpperCase(),
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 14),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text('Good morning,',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.5),
                      fontSize: 13)),
              const SizedBox(height: 2),
              Text(user?['name'] ?? 'Student',
                  style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 24,
                      letterSpacing: -0.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              const SizedBox(height: 12),
              // pills row – wrapped so it never overflows
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  _HeaderPill(
                      label:
                          'Semester ${user?['current_semester'] ?? ''}',
                      pulseDot: true,
                      onTap: onSemesterChange),
                  _HeaderPill(
                      label: user?['department'] ?? 'Dept'),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Circle extends StatelessWidget {
  final double size;
  final Color color;
  const _Circle(this.size, this.color);
  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
      );
}

class _HeaderPill extends StatefulWidget {
  final String label;
  final bool pulseDot;
  final VoidCallback? onTap;
  const _HeaderPill({required this.label, this.pulseDot = false, this.onTap});
  @override
  State<_HeaderPill> createState() => _HeaderPillState();
}

class _HeaderPillState extends State<_HeaderPill>
    with SingleTickerProviderStateMixin {
  late AnimationController _c;
  late Animation<double> _a;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
    _a = Tween<double>(begin: 0.5, end: 1.0)
        .animate(CurvedAnimation(parent: _c, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          border: Border.all(color: Colors.white.withOpacity(0.15)),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.pulseDot)
              FadeTransition(
                opacity: _a,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                      color: AppColors.accent3, shape: BoxShape.circle),
                ),
              )
            else
              const Icon(Icons.business_outlined,
                  color: Colors.white54, size: 12),
            const SizedBox(width: 6),
            Text(widget.label,
                style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w500)),
            if (widget.onTap != null) ...[
              const SizedBox(width: 6),
              const Icon(Icons.edit_rounded,
                  color: Colors.white54, size: 12),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  STAT CARD
// ─────────────────────────────────────────────
class _StatCard extends StatelessWidget {
  final IconData icon;
  final Color iconBg, iconColor;
  final String value, label;
  final Color? valueColor;
  const _StatCard({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.value,
    required this.label,
    this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: iconBg,
                borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 12),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 26,
                  color: valueColor ?? AppColors.ink,
                  letterSpacing: -1)),
          const SizedBox(height: 2),
          Text(label,
              style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  SUBJECT MINI CARD
// ─────────────────────────────────────────────
class _SubjectMiniCard extends StatelessWidget {
  final String name;
  final int percentage;
  final VoidCallback onTap;
  const _SubjectMiniCard(
      {required this.name,
      required this.percentage,
      required this.onTap});

  Color get _color => percentage >= 75
      ? AppColors.success
      : percentage >= 65
          ? AppColors.warn
          : AppColors.danger;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 130,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 8)
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(name,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                      height: 1.3)),
            ),
            const SizedBox(height: 8),
            Text('$percentage%',
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: _color)),
            const SizedBox(height: 5),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: percentage / 100,
                backgroundColor: AppColors.border,
                color: _color,
                minHeight: 4,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  ATTENDANCE TAB
// ─────────────────────────────────────────────
class _AttendanceTab extends StatelessWidget {
  final List<dynamic> attendanceSummary;
  final bool isLoading;
  const _AttendanceTab(
      {required this.attendanceSummary, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(
          backgroundColor: AppColors.paper,
          body: Center(
              child: CircularProgressIndicator(
                  color: AppColors.accent, strokeWidth: 2)));
    }

    int totalL = 0, totalP = 0;
    for (final s in attendanceSummary) {
      totalL += (s['total_sessions'] as int? ?? 0);
      totalP += (s['present_count'] as int? ?? 0);
    }
    final overall =
        totalL == 0 ? 0 : (totalP / totalL * 100).round();
    final safeCount = attendanceSummary
        .where((s) =>
            s['total_sessions'] > 0 &&
            (s['present_count'] / s['total_sessions'] * 100) >= 75)
        .length;
    final riskCount = attendanceSummary.length - safeCount;

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: CustomScrollView(
        slivers: [
          // ── Page title ──
          SliverToBoxAdapter(
            child: Container(
              color: Colors.white,
              padding: EdgeInsets.fromLTRB(
                  20,
                  MediaQuery.of(context).padding.top + 14,
                  20,
                  18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Attendance',
                      style: TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 22,
                          color: AppColors.ink,
                          letterSpacing: -0.5)),
                  const SizedBox(height: 2),
                  const Text('Semester overview',
                      style: TextStyle(
                          color: AppColors.muted, fontSize: 13)),
                ],
              ),
            ),
          ),

          // ── Overview donut card ──
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverToBoxAdapter(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                    color: AppColors.ink,
                    borderRadius: BorderRadius.circular(22)),
                child: Row(
                  children: [
                    SizedBox(
                      width: 70,
                      height: 70,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CircularProgressIndicator(
                            value: overall / 100,
                            strokeWidth: 6,
                            backgroundColor:
                                Colors.white.withOpacity(0.1),
                            color: overall >= 75
                                ? AppColors.accent3
                                : AppColors.warn,
                            strokeCap: StrokeCap.round,
                          ),
                          Text('$overall%',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 18),
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text('$overall%',
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 28,
                                  letterSpacing: -1)),
                          const Text('Overall Rate',
                              style: TextStyle(
                                  color: Colors.white54,
                                  fontSize: 12)),
                          const SizedBox(height: 10),
                          Row(children: [
                            _OvPill(
                                label: '$safeCount Safe',
                                color: AppColors.accent3),
                            const SizedBox(width: 8),
                            _OvPill(
                                label: '$riskCount At Risk',
                                color: AppColors.danger),
                          ]),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            sliver: const SliverToBoxAdapter(
              child: Text('ALL SUBJECTS',
                  style: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                      color: AppColors.muted,
                      letterSpacing: 1.5)),
            ),
          ),

          // ── Subject list ──
          SliverList(
            delegate: SliverChildBuilderDelegate(
              (ctx, i) {
                final s = attendanceSummary[i];
                final p = s['total_sessions'] == 0
                    ? 0
                    : ((s['present_count'] / s['total_sessions']) *
                            100)
                        .round();
                final color = p >= 75
                    ? AppColors.success
                    : p >= 65
                        ? AppColors.warn
                        : AppColors.danger;
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: GestureDetector(
                    onTap: () => Navigator.push(
                        ctx,
                        MaterialPageRoute(
                            builder: (_) => StudentAttendanceScreen(
                                subjectId: s['subject_id'],
                                subjectName: s['subject_name']))),
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: AppColors.border),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withOpacity(0.03),
                              blurRadius: 8)
                        ],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: color.withOpacity(0.1),
                              borderRadius:
                                  BorderRadius.circular(12),
                            ),
                            child: Icon(Icons.class_rounded,
                                color: color, size: 20),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(s['subject_name'] ?? '',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w700,
                                        fontSize: 14,
                                        color: AppColors.ink)),
                                const SizedBox(height: 3),
                                Text(
                                    '${s['present_count']} / ${s['total_sessions']} classes',
                                    style: const TextStyle(
                                        fontSize: 12,
                                        color: AppColors.muted)),
                                const SizedBox(height: 9),
                                ClipRRect(
                                  borderRadius:
                                      BorderRadius.circular(4),
                                  child: LinearProgressIndicator(
                                    value: s['total_sessions'] == 0
                                        ? 0.0
                                        : (s['present_count'] /
                                                s['total_sessions'])
                                            .toDouble(),
                                    backgroundColor: AppColors.border,
                                    color: color,
                                    minHeight: 5,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Text('$p%',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                  color: color)),
                          const SizedBox(width: 2),
                          const Icon(Icons.chevron_right_rounded,
                              color: AppColors.muted, size: 18),
                        ],
                      ),
                    ),
                  ),
                );
              },
              childCount: attendanceSummary.length,
            ),
          ),

          const SliverToBoxAdapter(child: SizedBox(height: 80)),
        ],
      ),
    );
  }
}

class _OvPill extends StatelessWidget {
  final String label;
  final Color color;
  const _OvPill({required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Container(
        padding:
            const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20)),
        child: Text(label,
            style: TextStyle(
                color: color,
                fontWeight: FontWeight.w700,
                fontSize: 11)),
      );
}

// ─────────────────────────────────────────────
//  PROFILE TAB
// ─────────────────────────────────────────────
class _ProfileTab extends StatelessWidget {
  const _ProfileTab();

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context).user;
    final name = user?['name'] as String? ?? 'Student';
    final email = user?['email'] as String? ?? '';
    final sem = user?['current_semester']?.toString() ?? '-';
    final dept = user?['department'] as String? ?? '-';
    final roll = user?['roll_number']?.toString() ?? '-';
    final phone = user?['phone_number'] as String? ?? '-';

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: CustomScrollView(
        slivers: [
          // ── Hero ──
          SliverToBoxAdapter(
            child: Container(
              width: double.infinity,
              color: AppColors.ink,
              padding: EdgeInsets.fromLTRB(
                  24,
                  MediaQuery.of(context).padding.top + 20,
                  24,
                  48),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Positioned(
                      top: -30,
                      right: -30,
                      child: _Circle(
                          150, AppColors.accent.withOpacity(0.1))),
                  Column(
                    children: [
                      // avatar square with gradient
                      Container(
                        width: 78,
                        height: 78,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                AppColors.accent,
                                AppColors.accent2
                              ]),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Center(
                          child: Text(
                            name.substring(0, 1).toUpperCase(),
                            style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w800,
                                fontSize: 30),
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(name,
                          style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 20)),
                      const SizedBox(height: 4),
                      Text(email,
                          style: TextStyle(
                              color: Colors.white.withOpacity(0.5),
                              fontSize: 13)),
                      const SizedBox(height: 14),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _HeaderPill(label: 'Sem $sem'),
                          const SizedBox(width: 8),
                          _HeaderPill(label: dept),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // ── White rounded overlap card ──
          SliverToBoxAdapter(
            child: Transform.translate(
              offset: const Offset(0, -20),
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.paper,
                  borderRadius:
                      BorderRadius.vertical(top: Radius.circular(24)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 10),
                    _SecLabel('Account'),
                    _ProfileMenuItem(
                      icon: Icons.person_rounded,
                      iconBg: AppColors.accent.withOpacity(0.1),
                      iconColor: AppColors.accent,
                      title: 'Personal Info',
                      sub: 'Name, phone, email',
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  PersonalInfoScreen(user: user))),
                    ),
                    _ProfileMenuItem(
                      icon: Icons.school_rounded,
                      iconBg: AppColors.success.withOpacity(0.1),
                      iconColor: AppColors.success,
                      title: 'Academic Details',
                      sub: 'Department, semester, roll no.',
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  AcademicDetailsScreen(user: user))),
                    ),
                    _ProfileMenuItem(
                      icon: Icons.notifications_rounded,
                      iconBg: AppColors.warn.withOpacity(0.1),
                      iconColor: AppColors.warn,
                      title: 'Notifications',
                      sub: 'Alerts, reminders, events',
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  const NotificationsSettingsScreen())),
                    ),
                    _ProfileMenuItem(
                      icon: Icons.lock_rounded,
                      iconBg: AppColors.accent.withOpacity(0.08),
                      iconColor: AppColors.accent,
                      title: 'Change Password',
                      sub: 'Update your credentials',
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  const ChangePasswordScreen())),
                    ),
                    _SecLabel('More'),
                    _ProfileMenuItem(
                      icon: Icons.help_rounded,
                      iconBg: AppColors.muted.withOpacity(0.1),
                      iconColor: AppColors.muted,
                      title: 'Help & Support',
                      sub: 'FAQs and contact',
                      onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  const HelpSupportScreen())),
                    ),
                    // Logout
                    Padding(
                      padding:
                          const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: GestureDetector(
                        onTap: () {
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              backgroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                  borderRadius:
                                      BorderRadius.circular(20)),
                              title: const Text('Logout',
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: AppColors.ink)),
                              content: const Text(
                                  'Are you sure you want to logout?',
                                  style: TextStyle(
                                      color: AppColors.muted)),
                              actions: [
                                TextButton(
                                    onPressed: () =>
                                        Navigator.pop(ctx),
                                    child: const Text('Cancel',
                                        style: TextStyle(
                                            color: AppColors.muted))),
                                ElevatedButton(
                                  style: ElevatedButton.styleFrom(
                                      backgroundColor:
                                          AppColors.danger,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(
                                                  10))),
                                  onPressed: () {
                                    Navigator.pop(ctx);
                                    Provider.of<AuthProvider>(context,
                                            listen: false)
                                        .logout();
                                    Navigator.of(context)
                                        .pushAndRemoveUntil(
                                            MaterialPageRoute(
                                                builder: (_) =>
                                                    const LoginScreen()),
                                            (_) => false);
                                  },
                                  child: const Text('Logout'),
                                ),
                              ],
                            ),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: AppColors.danger.withOpacity(0.06),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                                color:
                                    AppColors.danger.withOpacity(0.2)),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                    color: AppColors.danger
                                        .withOpacity(0.1),
                                    borderRadius:
                                        BorderRadius.circular(10)),
                                child: const Icon(Icons.logout_rounded,
                                    color: AppColors.danger, size: 18),
                              ),
                              const SizedBox(width: 14),
                              const Expanded(
                                  child: Text('Logout',
                                      style: TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: AppColors.danger))),
                              const Icon(Icons.chevron_right_rounded,
                                  color: AppColors.danger, size: 18),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 60),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  SHARED PROFILE WIDGETS
// ─────────────────────────────────────────────
class _SecLabel extends StatelessWidget {
  final String text;
  const _SecLabel(this.text);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
        child: Text(text.toUpperCase(),
            style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 11,
                color: AppColors.muted,
                letterSpacing: 1.5)),
      );
}

class _ProfileMenuItem extends StatelessWidget {
  final IconData icon;
  final Color iconBg, iconColor;
  final String title, sub;
  final VoidCallback? onTap;
  const _ProfileMenuItem({
    required this.icon,
    required this.iconBg,
    required this.iconColor,
    required this.title,
    required this.sub,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(10)),
                child: Icon(icon, color: iconColor, size: 18),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                            color: AppColors.ink)),
                    const SizedBox(height: 2),
                    Text(sub,
                        style: const TextStyle(
                            fontSize: 11, color: AppColors.muted)),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded,
                  color: AppColors.muted, size: 18),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  SHARED DETAIL SCREEN SCAFFOLD
// ─────────────────────────────────────────────
class _DetailScaffold extends StatelessWidget {
  final String title;
  final List<Widget> children;
  const _DetailScaffold(
      {required this.title, required this.children});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.ink,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        title: Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.w800, fontSize: 17)),
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8)),
            child: const Icon(Icons.arrow_back_ios_new_rounded,
                size: 15),
          ),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: children,
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  INFO ROW WIDGET
// ─────────────────────────────────────────────
class _InfoRow extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label, value;
  const _InfoRow({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.border),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withOpacity(0.03),
                blurRadius: 8)
          ]),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12)),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style: const TextStyle(
                        fontSize: 11,
                        color: AppColors.muted,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 0.5)),
                const SizedBox(height: 3),
                Text(value,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.ink)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// helper to safely read a field
String _str(Map? user, String key,
    {String fallback = 'Not set'}) {
  final v = user?[key];
  if (v == null) return fallback;
  final s = v.toString().trim();
  return s.isEmpty ? fallback : s;
}

// ─────────────────────────────────────────────
//  PERSONAL INFO SCREEN
// ─────────────────────────────────────────────
class PersonalInfoScreen extends StatelessWidget {
  final Map? user;
  const PersonalInfoScreen({super.key, this.user});

  @override
  Widget build(BuildContext context) {
    final name = _str(user, 'name');
    final email = _str(user, 'email');
    final phone = _str(user, 'phone_number');
    final dob = _str(user, 'dob');
    final gender = _str(user, 'gender');
    final address = _str(user, 'address');

    return _DetailScaffold(
      title: 'Personal Info',
      children: [
        // avatar header card
        Container(
          margin: const EdgeInsets.only(bottom: 24),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.ink,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: [
                    AppColors.accent,
                    AppColors.accent2
                  ]),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Center(
                  child: Text(
                    name.substring(0, 1).toUpperCase(),
                    style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 26),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 18)),
                    const SizedBox(height: 3),
                    Text(email,
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.55),
                            fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),

        const _SectionDivider(label: 'Contact'),
        _InfoRow(
            icon: Icons.person_rounded,
            iconColor: AppColors.accent,
            label: 'FULL NAME',
            value: name),
        _InfoRow(
            icon: Icons.email_rounded,
            iconColor: AppColors.accent2,
            label: 'EMAIL ADDRESS',
            value: email),
        _InfoRow(
            icon: Icons.phone_rounded,
            iconColor: AppColors.success,
            label: 'PHONE NUMBER',
            value: phone),

        const _SectionDivider(label: 'Personal'),
        _InfoRow(
            icon: Icons.cake_rounded,
            iconColor: AppColors.warn,
            label: 'DATE OF BIRTH',
            value: dob),
        _InfoRow(
            icon: Icons.wc_rounded,
            iconColor: AppColors.accent,
            label: 'GENDER',
            value: gender),
        _InfoRow(
            icon: Icons.location_on_rounded,
            iconColor: AppColors.danger,
            label: 'ADDRESS',
            value: address),
      ],
    );
  }
}

// ─────────────────────────────────────────────
//  ACADEMIC DETAILS SCREEN
// ─────────────────────────────────────────────
class AcademicDetailsScreen extends StatefulWidget {
  final Map? user;
  const AcademicDetailsScreen({super.key, this.user});

  @override
  State<AcademicDetailsScreen> createState() => _AcademicDetailsScreenState();
}

class _AcademicDetailsScreenState extends State<AcademicDetailsScreen> {
  bool _isUpdatingSemester = false;

  Future<void> _updateSemester(int newSemester) async {
    if (widget.user == null) return;

    setState(() => _isUpdatingSemester = true);
    try {
      await ApiService.put('/student/semester', {
        'student_id': widget.user!['id'],
        'new_semester': newSemester,
      });

      // Update the user data in AuthProvider
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final updatedUser = Map<String, dynamic>.from(widget.user!);
      updatedUser['current_semester'] = newSemester;
      authProvider.setUser(updatedUser);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Semester updated successfully!'),
            backgroundColor: AppColors.success,
            behavior: SnackBarBehavior.floating,
          ),
        );
        // Navigate back to refresh the dashboard
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to update semester: $e'),
            backgroundColor: AppColors.danger,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdatingSemester = false);
    }
  }

  void _showSemesterChangeDialog() {
    final currentSem = widget.user?['current_semester'] ?? 1;
    int selectedSem = currentSem;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Change Semester',
              style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.ink)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Select your new semester. This will update your subjects and dashboard.',
                  style: TextStyle(color: AppColors.muted, fontSize: 13)),
              const SizedBox(height: 16),
              DropdownButtonFormField<int>(
                value: selectedSem,
                decoration: InputDecoration(
                  labelText: 'Semester',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                ),
                items: List.generate(6, (i) => i + 1).map((sem) =>
                  DropdownMenuItem(value: sem, child: Text('Semester $sem'))
                ).toList(),
                onChanged: (value) => setState(() => selectedSem = value!),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel', style: TextStyle(color: AppColors.muted)),
            ),
            ElevatedButton(
              onPressed: _isUpdatingSemester
                  ? null
                  : () {
                      Navigator.pop(ctx);
                      _updateSemester(selectedSem);
                    },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              child: _isUpdatingSemester
                  ? const SizedBox(
                      width: 20, height: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : const Text('Update Semester'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roll = _str(widget.user, 'roll_number');
    final enrollNo = _str(widget.user, 'enrollment_number');
    final dept = _str(widget.user, 'department');
    final sem = _str(widget.user, 'current_semester');
    final batch = _str(widget.user, 'batch');
    final section = _str(widget.user, 'section');
    final programme = _str(widget.user, 'programme');

    return _DetailScaffold(
      title: 'Academic Details',
      children: [
        // summary banner
        Container(
          margin: const EdgeInsets.only(bottom: 24),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF1a1a3e), Color(0xFF2a1a4e)]),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                    color: AppColors.accent.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(16)),
                child: const Icon(Icons.school_rounded,
                    color: AppColors.accent, size: 28),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(dept,
                        style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 15)),
                    const SizedBox(height: 4),
                    Text('Semester $sem',
                        style: TextStyle(
                            color: Colors.white.withOpacity(0.55),
                            fontSize: 13)),
                  ],
                ),
              ),
              Column(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                        color: AppColors.accent.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20)),
                    child: Text('Sem $sem',
                        style: const TextStyle(
                            color: AppColors.accent,
                            fontWeight: FontWeight.w700,
                            fontSize: 13)),
                  ),
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    onPressed: _showSemesterChangeDialog,
                    icon: const Icon(Icons.edit_rounded, size: 14),
                    label: const Text('Change'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                      elevation: 0,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        const _SectionDivider(label: 'Identification'),
        _InfoRow(
            icon: Icons.badge_rounded,
            iconColor: AppColors.accent,
            label: 'ROLL NUMBER',
            value: roll),
        _InfoRow(
            icon: Icons.numbers_rounded,
            iconColor: AppColors.accent2,
            label: 'ENROLLMENT NUMBER',
            value: enrollNo),

        const _SectionDivider(label: 'Programme'),
        _InfoRow(
            icon: Icons.menu_book_rounded,
            iconColor: AppColors.success,
            label: 'PROGRAMME',
            value: programme),
        _InfoRow(
            icon: Icons.business_rounded,
            iconColor: AppColors.warn,
            label: 'DEPARTMENT',
            value: dept),
        _InfoRow(
            icon: Icons.calendar_today_rounded,
            iconColor: AppColors.accent,
            label: 'CURRENT SEMESTER',
            value: sem),
        _InfoRow(
            icon: Icons.group_rounded,
            iconColor: AppColors.danger,
            label: 'SECTION',
            value: section),
        _InfoRow(
            icon: Icons.date_range_rounded,
            iconColor: AppColors.muted,
            label: 'BATCH',
            value: batch),
      ],
    );
  }
}

// ─────────────────────────────────────────────
//  NOTIFICATIONS SETTINGS SCREEN
// ─────────────────────────────────────────────
class NotificationsSettingsScreen extends StatefulWidget {
  const NotificationsSettingsScreen({super.key});
  @override
  State<NotificationsSettingsScreen> createState() =>
      _NotificationsSettingsScreenState();
}

class _NotificationsSettingsScreenState
    extends State<NotificationsSettingsScreen> {
  bool _attendance = true;
  bool _materials = true;
  bool _events = true;
  bool _results = false;
  bool _announcements = true;

  @override
  Widget build(BuildContext context) {
    return _DetailScaffold(
      title: 'Notifications',
      children: [
        _NotifToggle(
          icon: Icons.calendar_month_rounded,
          iconColor: AppColors.accent,
          title: 'Attendance Alerts',
          sub: 'Notify when attendance drops below 75%',
          value: _attendance,
          onChanged: (v) => setState(() => _attendance = v),
        ),
        _NotifToggle(
          icon: Icons.library_books_rounded,
          iconColor: AppColors.success,
          title: 'New Materials',
          sub: 'When teachers upload notes or assignments',
          value: _materials,
          onChanged: (v) => setState(() => _materials = v),
        ),
        _NotifToggle(
          icon: Icons.celebration_rounded,
          iconColor: AppColors.accent2,
          title: 'Events',
          sub: 'Upcoming events and registration reminders',
          value: _events,
          onChanged: (v) => setState(() => _events = v),
        ),
        _NotifToggle(
          icon: Icons.grade_rounded,
          iconColor: AppColors.warn,
          title: 'Results',
          sub: 'Exam and assignment results',
          value: _results,
          onChanged: (v) => setState(() => _results = v),
        ),
        _NotifToggle(
          icon: Icons.campaign_rounded,
          iconColor: AppColors.muted,
          title: 'Announcements',
          sub: 'College and department announcements',
          value: _announcements,
          onChanged: (v) => setState(() => _announcements = v),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Notification preferences saved!'),
                  backgroundColor: AppColors.success,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.ink,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              elevation: 0,
            ),
            child: const Text('Save Preferences',
                style: TextStyle(
                    fontWeight: FontWeight.w700, fontSize: 15)),
          ),
        ),
      ],
    );
  }
}

class _NotifToggle extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String title, sub;
  final bool value;
  final ValueChanged<bool> onChanged;
  const _NotifToggle({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.sub,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(10)),
            child: Icon(icon, color: iconColor, size: 18),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                        color: AppColors.ink)),
                const SizedBox(height: 2),
                Text(sub,
                    style: const TextStyle(
                        fontSize: 11, color: AppColors.muted)),
              ],
            ),
          ),
          Switch.adaptive(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.accent,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  CHANGE PASSWORD SCREEN
// ─────────────────────────────────────────────
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});
  @override
  State<ChangePasswordScreen> createState() =>
      _ChangePasswordScreenState();
}

class _ChangePasswordScreenState
    extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _oldCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _showOld = false, _showNew = false, _showConfirm = false;
  bool _loading = false;

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    await Future.delayed(const Duration(seconds: 1)); // simulate API
    setState(() => _loading = false);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Password changed successfully!'),
        backgroundColor: AppColors.success,
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return _DetailScaffold(
      title: 'Change Password',
      children: [
        // info banner
        Container(
          margin: const EdgeInsets.only(bottom: 24),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.accent.withOpacity(0.08),
            borderRadius: BorderRadius.circular(16),
            border:
                Border.all(color: AppColors.accent.withOpacity(0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.info_outline_rounded,
                  color: AppColors.accent, size: 20),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Choose a strong password with at least 8 characters, including letters and numbers.',
                  style: TextStyle(
                      color: AppColors.accent.withOpacity(0.8),
                      fontSize: 12,
                      height: 1.4),
                ),
              ),
            ],
          ),
        ),
        Form(
          key: _formKey,
          child: Column(
            children: [
              _PasswordField(
                controller: _oldCtrl,
                label: 'Current Password',
                show: _showOld,
                onToggle: () =>
                    setState(() => _showOld = !_showOld),
                validator: (v) => (v?.isEmpty ?? true)
                    ? 'Enter current password'
                    : null,
              ),
              const SizedBox(height: 14),
              _PasswordField(
                controller: _newCtrl,
                label: 'New Password',
                show: _showNew,
                onToggle: () =>
                    setState(() => _showNew = !_showNew),
                validator: (v) {
                  if (v == null || v.isEmpty)
                    return 'Enter new password';
                  if (v.length < 8)
                    return 'Minimum 8 characters';
                  return null;
                },
              ),
              const SizedBox(height: 14),
              _PasswordField(
                controller: _confirmCtrl,
                label: 'Confirm New Password',
                show: _showConfirm,
                onToggle: () =>
                    setState(() => _showConfirm = !_showConfirm),
                validator: (v) => v != _newCtrl.text
                    ? 'Passwords do not match'
                    : null,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.ink,
                    foregroundColor: Colors.white,
                    padding:
                        const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14)),
                    elevation: 0,
                  ),
                  child: _loading
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2))
                      : const Text('Update Password',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PasswordField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final bool show;
  final VoidCallback onToggle;
  final String? Function(String?)? validator;
  const _PasswordField({
    required this.controller,
    required this.label,
    required this.show,
    required this.onToggle,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      obscureText: !show,
      validator: validator,
      style: const TextStyle(
          color: AppColors.ink, fontWeight: FontWeight.w500),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.muted, fontSize: 13),
        filled: true,
        fillColor: Colors.white,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.border)),
        enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.border)),
        focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide:
                const BorderSide(color: AppColors.accent, width: 1.5)),
        errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: AppColors.danger)),
        suffixIcon: IconButton(
          icon: Icon(
              show ? Icons.visibility_off_rounded : Icons.visibility_rounded,
              color: AppColors.muted,
              size: 18),
          onPressed: onToggle,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  HELP & SUPPORT SCREEN
// ─────────────────────────────────────────────
class HelpSupportScreen extends StatelessWidget {
  const HelpSupportScreen({super.key});

  static const _faqs = [
    (
      q: 'How is attendance percentage calculated?',
      a:
          'Attendance is calculated as (classes attended / total classes held) × 100. A minimum of 75% is required.'
    ),
    (
      q: 'What happens if my attendance falls below 75%?',
      a:
          'You may be barred from sitting in examinations. Contact your HOD immediately for a condone application.'
    ),
    (
      q: 'How do I download study materials?',
      a:
          'Go to the Materials tab, select your subject, and tap the download icon next to any file.'
    ),
    (
      q: 'How do I register for an event?',
      a:
          'Open the Events tab, find the event you want, and tap "Register Now". You\'ll receive a WhatsApp group link on success.'
    ),
    (
      q: 'How do I change my password?',
      a:
          'Go to Profile → Change Password, enter your current password and set a new one.'
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return _DetailScaffold(
      title: 'Help & Support',
      children: [
        // contact card
        Container(
          margin: const EdgeInsets.only(bottom: 24),
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppColors.ink,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Need help?',
                  style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16)),
              const SizedBox(height: 6),
              Text('Contact the IT helpdesk or your department coordinator.',
                  style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 13,
                      height: 1.4)),
              const SizedBox(height: 16),
              Row(
                children: [
                  _ContactPill(
                      icon: Icons.email_rounded,
                      label: 'Email',
                      color: AppColors.accent),
                  const SizedBox(width: 10),
                  _ContactPill(
                      icon: Icons.phone_rounded,
                      label: 'Call',
                      color: AppColors.success),
                ],
              ),
            ],
          ),
        ),

        const _SectionDivider(label: 'FAQs'),
        ..._faqs.map((faq) => _FaqTile(q: faq.q, a: faq.a)),
      ],
    );
  }
}

class _ContactPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _ContactPill(
      {required this.icon, required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(20)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w700,
                    fontSize: 13)),
          ],
        ),
      );
}

class _FaqTile extends StatefulWidget {
  final String q, a;
  const _FaqTile({required this.q, required this.a});
  @override
  State<_FaqTile> createState() => _FaqTileState();
}

class _FaqTileState extends State<_FaqTile> {
  bool _open = false;
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: _open
                  ? AppColors.accent.withOpacity(0.4)
                  : AppColors.border)),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding:
              const EdgeInsets.fromLTRB(16, 0, 16, 14),
          onExpansionChanged: (v) => setState(() => _open = v),
          title: Text(widget.q,
              style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                  color: AppColors.ink)),
          trailing: Icon(
              _open
                  ? Icons.keyboard_arrow_up_rounded
                  : Icons.keyboard_arrow_down_rounded,
              color: AppColors.muted),
          children: [
            Text(widget.a,
                style: const TextStyle(
                    fontSize: 13,
                    color: AppColors.muted,
                    height: 1.55)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
//  SECTION DIVIDER (used in detail screens)
// ─────────────────────────────────────────────
class _SectionDivider extends StatelessWidget {
  final String label;
  const _SectionDivider({required this.label});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10, top: 4),
        child: Text(label.toUpperCase(),
            style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 11,
                color: AppColors.muted,
                letterSpacing: 1.5)),
      );
}