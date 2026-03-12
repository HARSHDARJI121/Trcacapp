import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/services/api_service.dart';
import 'package:intl/intl.dart';
import 'package:frontend/screens/student/student_dashboard.dart'; // for AppColors

class StudentAttendanceScreen extends StatefulWidget {
  final int subjectId;
  final String subjectName;
  const StudentAttendanceScreen({super.key, required this.subjectId, required this.subjectName});

  @override
  State<StudentAttendanceScreen> createState() => _StudentAttendanceScreenState();
}

class _StudentAttendanceScreenState extends State<StudentAttendanceScreen>
    with SingleTickerProviderStateMixin {
  List<dynamic> _records = [];
  bool _isLoading = true;
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
    _fetchDetailedAttendance();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _fetchDetailedAttendance() async {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    try {
      final response = await ApiService.get(
          '/student/attendance/detailed?student_id=${user!['id']}&subject_id=${widget.subjectId}');
      setState(() {
        _records = response;
        _isLoading = false;
      });
      _ctrl.forward();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.danger));
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final presentCount = _records.where((r) => r['status'] == 'present').length;
    final totalCount = _records.length;
    final pct = totalCount == 0 ? 0 : (presentCount / totalCount * 100).round();
    final color = pct >= 75 ? AppColors.success : pct >= 65 ? AppColors.warn : AppColors.danger;

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: CustomScrollView(
        slivers: [
          // ── App Bar ──
          SliverAppBar(
            expandedHeight: 220,
            pinned: true,
            backgroundColor: AppColors.ink,
            leading: IconButton(
              icon: Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 16),
              ),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              collapseMode: CollapseMode.parallax,
              background: Container(
                color: AppColors.ink,
                padding: const EdgeInsets.fromLTRB(24, 80, 24, 24),
                child: Stack(
                  children: [
                    Positioned(
                      top: -20, right: -20,
                      child: Container(
                        width: 140, height: 140,
                        decoration: BoxDecoration(
                          color: color.withOpacity(0.08),
                          shape: BoxShape.circle,
                        ),
                      ),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.15),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text('ATTENDANCE DETAIL',
                              style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.5)),
                        ),
                        const SizedBox(height: 10),
                        Text(widget.subjectName,
                            style: const TextStyle(
                                color: Colors.white, fontWeight: FontWeight.w800, fontSize: 22, letterSpacing: -0.5)),
                        const Spacer(),
                        Row(
                          children: [
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('$pct%',
                                    style: TextStyle(
                                        color: color, fontWeight: FontWeight.w800, fontSize: 36, letterSpacing: -2)),
                                Text('Attendance Rate',
                                    style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
                              ],
                            ),
                            const Spacer(),
                            _SmallStatBox(value: '$presentCount', label: 'Present'),
                            const SizedBox(width: 10),
                            _SmallStatBox(value: '${totalCount - presentCount}', label: 'Absent', isRed: true),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              title: Text(widget.subjectName,
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
            ),
          ),

          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2)),
            )
          else if (_records.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 80, height: 80,
                      decoration: BoxDecoration(color: AppColors.border, shape: BoxShape.circle),
                      child: const Icon(Icons.event_busy_rounded, color: AppColors.muted, size: 36),
                    ),
                    const SizedBox(height: 16),
                    const Text('No records found',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.ink)),
                    const SizedBox(height: 6),
                    const Text('Attendance records will appear here.',
                        style: TextStyle(fontSize: 13, color: AppColors.muted)),
                  ],
                ),
              ),
            )
          else ...[
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 10),
              sliver: SliverToBoxAdapter(
                child: Text('${_records.length} Records',
                    style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11,
                        color: AppColors.muted, letterSpacing: 1.5)),
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (ctx, i) {
                  final r = _records[i];
                  final date = DateTime.tryParse(r['session_date'].toString()) ?? DateTime.now();
                  final isPresent = r['status'] == 'present';

                  return FadeTransition(
                    opacity: _ctrl,
                    child: SlideTransition(
                      position: Tween<Offset>(begin: const Offset(0.05, 0), end: Offset.zero)
                          .animate(CurvedAnimation(
                              parent: _ctrl,
                              curve: Interval(i * 0.05 < 1 ? i * 0.05 : 0.9, 1, curve: Curves.easeOut))),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(24, 0, 24, 10),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: AppColors.border),
                            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)],
                          ),
                          child: Row(
                            children: [
                              // Date box
                              Container(
                                width: 50, height: 58,
                                decoration: BoxDecoration(
                                  color: AppColors.paper,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: AppColors.border),
                                ),
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(DateFormat('dd').format(date),
                                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20, color: AppColors.ink)),
                                    Text(DateFormat('MMM').format(date).toUpperCase(),
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 10, color: AppColors.muted)),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('${r['start_time']} – ${r['end_time']}',
                                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.ink)),
                                    const SizedBox(height: 3),
                                    Text(r['type'].toString().toUpperCase(),
                                        style: const TextStyle(fontSize: 10, color: AppColors.muted, letterSpacing: 1.2, fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                decoration: BoxDecoration(
                                  color: isPresent ? AppColors.success.withOpacity(0.1) : AppColors.danger.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(isPresent ? Icons.check_circle_rounded : Icons.cancel_rounded,
                                        size: 14,
                                        color: isPresent ? AppColors.success : AppColors.danger),
                                    const SizedBox(width: 5),
                                    Text(isPresent ? 'Present' : 'Absent',
                                        style: TextStyle(
                                            fontWeight: FontWeight.w700,
                                            fontSize: 12,
                                            color: isPresent ? AppColors.success : AppColors.danger)),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
                childCount: _records.length,
              ),
            ),
          ],

          const SliverToBoxAdapter(child: SizedBox(height: 40)),
        ],
      ),
    );
  }
}

class _SmallStatBox extends StatelessWidget {
  final String value, label;
  final bool isRed;
  const _SmallStatBox({required this.value, required this.label, this.isRed = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.12)),
      ),
      child: Column(
        children: [
          Text(value,
              style: TextStyle(
                  color: isRed ? AppColors.danger : AppColors.accent3,
                  fontWeight: FontWeight.w800,
                  fontSize: 20)),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 11)),
        ],
      ),
    );
  }
}