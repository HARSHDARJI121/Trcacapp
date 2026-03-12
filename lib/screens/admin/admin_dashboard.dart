import 'package:flutter/material.dart';
import 'dart:async';
import 'package:provider/provider.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/screens/auth/login_screen.dart';
import 'package:frontend/screens/admin/admin_users_screen.dart';
import 'package:frontend/screens/admin/admin_events_screen.dart';
import 'package:frontend/services/api_service.dart';
import 'package:fl_chart/fl_chart.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({super.key});

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> with TickerProviderStateMixin {
  int _currentIndex = 0;

  Map<String, dynamic> _stats = {
    'students': 0,
    'teachers': 0,
    'events': 0,
    'pending': 0,
  };
  bool _isLoading = true;

  List<dynamic> _pendingUsers = [];
  bool _pendingLoading = true;

  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;
  Timer? _statsTimer;
  Timer? _pendingTimer;

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(vsync: this, duration: const Duration(milliseconds: 700));
    _fadeAnimation = CurvedAnimation(parent: _fadeController, curve: Curves.easeOut);
    _fetchStats();
    _fetchPendingUsers();
    // Fetch stats every 30 seconds for real-time updates
    _statsTimer = Timer.periodic(const Duration(seconds: 30), (_) => _fetchStats());
    // Fetch pending users every 60 seconds
    _pendingTimer = Timer.periodic(const Duration(seconds: 60), (_) => _fetchPendingUsers());
  }

  @override
  void dispose() {
    _fadeController.dispose();
    _statsTimer?.cancel();
    _pendingTimer?.cancel();
    super.dispose();
  }

  Future<void> _fetchStats() async {
    try {
      final response = await ApiService.get('/admin/stats');
      if (mounted) {
        setState(() {
          _stats = {
            'students': response['students'] ?? 0,
            'teachers': response['teachers'] ?? 0,
            'events': response['events'] ?? 0,
            'pending': response['pendingUsers'] ?? 0,
          };
          _isLoading = false;
        });
        _fadeController.forward();
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _fetchPendingUsers() async {
    try {
      final response = await ApiService.get('/admin/pending-users');
      if (mounted) {
        setState(() {
          _pendingUsers = (response as List).take(3).toList();
          _pendingLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _pendingLoading = false);
    }
  }

  Future<void> _approveUser(int id) async {
    try {
      await ApiService.put('/admin/approve-user/$id');
      _fetchPendingUsers();
      _fetchStats();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('✓ User approved'), backgroundColor: Color(0xFF2E7D32)),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  Future<void> _rejectUser(int id) async {
    try {
      await ApiService.put('/admin/reject-user/$id');
      _fetchPendingUsers();
      _fetchStats();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('User rejected'), backgroundColor: Colors.red),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> pages = [
      _buildOverviewTab(),
      const AdminUsersScreen(),
      const AdminEventsScreen(),
      _buildSettingsTab(),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F8),
      body: IndexedStack(index: _currentIndex, children: pages),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.07), blurRadius: 24, offset: const Offset(0, -6))],
      ),
      child: NavigationBar(
        backgroundColor: Colors.white,
        elevation: 0,
        selectedIndex: _currentIndex,
        onDestinationSelected: (i) => setState(() => _currentIndex = i),
        indicatorColor: const Color(0xFF0D1B6E).withOpacity(0.1),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.grid_view_rounded), selectedIcon: Icon(Icons.grid_view_rounded, color: Color(0xFF0D1B6E)), label: 'Overview'),
          NavigationDestination(icon: Icon(Icons.people_alt_outlined), selectedIcon: Icon(Icons.people_alt, color: Color(0xFF0D1B6E)), label: 'Users'),
          NavigationDestination(icon: Icon(Icons.event_note_outlined), selectedIcon: Icon(Icons.event_note, color: Color(0xFF0D1B6E)), label: 'Events'),
          NavigationDestination(icon: Icon(Icons.manage_accounts_outlined), selectedIcon: Icon(Icons.manage_accounts, color: Color(0xFF0D1B6E)), label: 'Settings'),
        ],
      ),
    );
  }

  // ─── OVERVIEW TAB ──────────────────────────────────────────────────────────
  Widget _buildOverviewTab() {
    final user = Provider.of<AuthProvider>(context).user;
    return RefreshIndicator(
      color: const Color(0xFF0D1B6E),
      onRefresh: () async {
        await _fetchStats();
        await _fetchPendingUsers();
      },
      child: CustomScrollView(
        slivers: [
          // Hero header
          SliverToBoxAdapter(child: _buildHeader(user)),

          // Stats grid
          SliverToBoxAdapter(child: _buildStatsGrid()),

          // Stats chart
          SliverToBoxAdapter(child: _buildStatsChart()),

          // Pending approvals section
          // SliverToBoxAdapter(
          //   child: _buildSectionHeader('Pending Approvals', showViewAll: _pendingUsers.isNotEmpty, onViewAll: () => setState(() => _currentIndex = 1)),
          // // ),
          // SliverToBoxAdapter(child: _buildPendingSection()),

          // Quick actions
          SliverToBoxAdapter(child: _buildSectionHeader('Quick Actions')),
          SliverToBoxAdapter(child: _buildQuickActions()),

          const SliverToBoxAdapter(child: SizedBox(height: 32)),
        ],
      ),
    );
  }

  Widget _buildHeader(Map<String, dynamic>? user) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [Color(0xFF0A0F5C), Color(0xFF1565C0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(40)),
      ),
      padding: const EdgeInsets.fromLTRB(24, 64, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Good ${_getGreeting()}',
                    style: TextStyle(color: Colors.white.withOpacity(0.65), fontSize: 14, letterSpacing: 0.4),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    user?['name'] ?? 'Admin',
                    style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -0.8),
                  ),
                ],
              ),
              _buildAvatarBadge(user),
            ],
          ),
          const SizedBox(height: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.15),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.25)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 6, height: 6, decoration: const BoxDecoration(color: Color(0xFF69F0AE), shape: BoxShape.circle)),
                const SizedBox(width: 6),
                const Text('Live Dashboard', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarBadge(Map<String, dynamic>? user) {
    final hasPending = (_stats['pending'] ?? 0) > 0;
    return Stack(
      children: [
        Container(
          padding: const EdgeInsets.all(3),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withOpacity(0.3), width: 2),
          ),
          child: CircleAvatar(
            radius: 26,
            backgroundColor: Colors.white.withOpacity(0.2),
            child: Text(
              (user?['name'] ?? 'A')[0].toUpperCase(),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 22),
            ),
          ),
        ),
        if (hasPending)
          Positioned(
            right: 2,
            top: 2,
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: const Color(0xFFFF5252),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStatsGrid() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: _isLoading
          ? const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator()))
          : FadeTransition(
              opacity: _fadeAnimation,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      children: [
                        _buildStatTile('Students', '${_stats['students']}', Icons.school_rounded, const Color(0xFF1565C0), const Color(0xFFE3F2FD)),
                        const SizedBox(height: 12),
                        _buildStatTile('Events', '${_stats['events']}', Icons.event_available_rounded, const Color(0xFF558B2F), const Color(0xFFF1F8E9)),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      children: [
                        _buildStatTile('Teachers', '${_stats['teachers']}', Icons.cast_for_education_rounded, const Color(0xFFE65100), const Color(0xFFFFF3E0)),
                        const SizedBox(height: 12),
                        _buildStatTile(
                          'Pending',
                          '${_stats['pending']}',
                          Icons.pending_actions_rounded,
                          (_stats['pending'] ?? 0) > 0 ? const Color(0xFFC62828) : const Color(0xFF558B2F),
                          (_stats['pending'] ?? 0) > 0 ? const Color(0xFFFFEBEE) : const Color(0xFFF1F8E9),
                          badge: (_stats['pending'] ?? 0) > 0,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildStatsChart() {
    if (_isLoading) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(22),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Overview Chart', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0A0F5C))),
            const SizedBox(height: 16),
            SizedBox(
              height: 200,
              child: BarChart(
                BarChartData(
                  alignment: BarChartAlignment.spaceAround,
                  maxY: (_stats.values.reduce((a, b) => a > b ? a : b) * 1.2).toDouble(),
                  barGroups: [
                    BarChartGroupData(
                      x: 0,
                      barRods: [BarChartRodData(toY: (_stats['students'] ?? 0).toDouble(), color: const Color(0xFF1565C0))],
                    ),
                    BarChartGroupData(
                      x: 1,
                      barRods: [BarChartRodData(toY: (_stats['teachers'] ?? 0).toDouble(), color: const Color(0xFFE65100))],
                    ),
                    BarChartGroupData(
                      x: 2,
                      barRods: [BarChartRodData(toY: (_stats['events'] ?? 0).toDouble(), color: const Color(0xFF558B2F))],
                    ),
                    BarChartGroupData(
                      x: 3,
                      barRods: [BarChartRodData(toY: (_stats['pending'] ?? 0).toDouble(), color: const Color(0xFFC62828))],
                    ),
                  ],
                  titlesData: FlTitlesData(
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        getTitlesWidget: (value, meta) {
                          const titles = ['Students', 'Teachers', 'Events', 'Pending'];
                          return Text(titles[value.toInt()], style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600));
                        },
                      ),
                    ),
                    leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  ),
                  gridData: FlGridData(show: false),
                  borderData: FlBorderData(show: false),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatTile(String label, String value, IconData icon, Color color, Color bg, {bool badge = false}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(14)),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(value, style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900, color: color)),
              Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.grey)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, {bool showViewAll = false, VoidCallback? onViewAll}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF0A0F5C), letterSpacing: -0.4)),
          if (showViewAll && onViewAll != null)
            TextButton(
              onPressed: onViewAll,
              style: TextButton.styleFrom(foregroundColor: const Color(0xFF1565C0)),
              child: const Text('View All →', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
            ),
        ],
      ),
    );
  }

  Widget _buildPendingSection() {
    if (_pendingLoading) return const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()));
    if (_pendingUsers.isEmpty) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            // Container(
            //   padding: const EdgeInsets.all(12),
            //   decoration: BoxDecoration(color: const Color(0xFFF1F8E9), borderRadius: BorderRadius.circular(16)),
            //   child: const Icon(Icons.check_circle_rounded, color: Color(0xFF558B2F), size: 28),
            // ),
            const SizedBox(width: 16),
            // const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            //   Text('All caught up!', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF0A0F5C))),
            //   Text('No pending approvals', style: TextStyle(color: Colors.grey, fontSize: 13)),
            // ]),
          ],
        ),
      );
    }

    return Column(
      children: _pendingUsers.map((u) => _buildPendingCard(u)).toList(),
    );
  }

  Widget _buildPendingCard(Map<String, dynamic> user) {
    final isTeacher = user['role'] == 'teacher';
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isTeacher ? [const Color(0xFFFF8F00), const Color(0xFFE65100)] : [const Color(0xFF1565C0), const Color(0xFF0A0F5C)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(isTeacher ? Icons.history_edu_rounded : Icons.school_rounded, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(user['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF0A0F5C))),
                Text(user['email'] ?? '', style: const TextStyle(color: Colors.grey, fontSize: 12), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: isTeacher ? const Color(0xFFFFF3E0) : const Color(0xFFE3F2FD),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        isTeacher ? '👨‍🏫 Teacher' : '🎓 Student',
                        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isTeacher ? Colors.orange[800] : Colors.blue[800]),
                      ),
                    ),
                    if (user['department'] != null) ...[
                      const SizedBox(width: 6),
                      Text(user['department'], style: const TextStyle(fontSize: 10, color: Colors.grey)),
                    ],
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            children: [
              _actionBtn(Icons.check_rounded, const Color(0xFF2E7D32), const Color(0xFFF1F8E9), () => _approveUser(user['id'])),
              const SizedBox(width: 8),
              _actionBtn(Icons.close_rounded, const Color(0xFFC62828), const Color(0xFFFFEBEE), () => _rejectUser(user['id'])),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(IconData icon, Color iconColor, Color bgColor, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(color: bgColor, borderRadius: BorderRadius.circular(12)),
        child: Icon(icon, color: iconColor, size: 20),
      ),
    );
  }

  Widget _buildQuickActions() {
    final actions = [
      {'label': 'Approve\nUsers', 'icon': Icons.verified_user_rounded, 'color': const Color(0xFF1565C0), 'bg': const Color(0xFFE3F2FD)},
      {'label': 'Create\nEvent', 'icon': Icons.add_circle_rounded, 'color': const Color(0xFF6A1B9A), 'bg': const Color(0xFFF3E5F5)},
      {'label': 'View\nStudents', 'icon': Icons.school_rounded, 'color': const Color(0xFF00838F), 'bg': const Color(0xFFE0F7FA)},
      {'label': 'View\nTeachers', 'icon': Icons.history_edu_rounded, 'color': const Color(0xFFE65100), 'bg': const Color(0xFFFFF3E0)},
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: actions.map((a) {
          final idx = actions.indexOf(a);
          return Expanded(
            child: GestureDetector(
              onTap: idx <= 1 ? () => setState(() => _currentIndex = idx == 0 ? 1 : 2) : () => setState(() => _currentIndex = 1),
              child: Container(
                margin: EdgeInsets.only(right: idx < actions.length - 1 ? 10 : 0),
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))],
                ),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: a['bg'] as Color, borderRadius: BorderRadius.circular(14)),
                      child: Icon(a['icon'] as IconData, color: a['color'] as Color, size: 22),
                    ),
                    const SizedBox(height: 8),
                    Text(a['label'] as String, textAlign: TextAlign.center, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: a['color'] as Color, height: 1.3)),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  // ─── SETTINGS TAB ──────────────────────────────────────────────────────────
  Widget _buildSettingsTab() {
    final user = Provider.of<AuthProvider>(context).user;
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F8),
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            backgroundColor: const Color(0xFFF0F2F8),
            floating: true,
            title: const Text('Settings', style: TextStyle(color: Color(0xFF0A0F5C), fontWeight: FontWeight.w900, fontSize: 22)),
            elevation: 0,
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  // Profile card
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF0A0F5C), Color(0xFF1565C0)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.white.withOpacity(0.3)),
                          ),
                          child: Center(
                            child: Text(
                              (user?['name'] ?? 'A')[0].toUpperCase(),
                              style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.w900),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(user?['name'] ?? 'Admin', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800)),
                              const SizedBox(height: 2),
                              Text(user?['email'] ?? '', style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 12), overflow: TextOverflow.ellipsis),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.2),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(color: Colors.white.withOpacity(0.3)),
                                ),
                                child: const Text('Administrator', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  _settingItem(Icons.security_rounded, 'Security', 'Password & 2FA', const Color(0xFF1565C0)),
                  _settingItem(Icons.notifications_active_rounded, 'Notifications', 'Alerts & reminders', const Color(0xFF6A1B9A)),
                  _settingItem(Icons.palette_rounded, 'Appearance', 'Theme & display', const Color(0xFF00838F)),
                  _settingItem(Icons.help_center_rounded, 'Help & Support', 'FAQs and contact', const Color(0xFF558B2F)),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 56,
                    child: ElevatedButton.icon(
                      onPressed: () async {
                        await Provider.of<AuthProvider>(context, listen: false).logout();
                        if (!mounted) return;
                        Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const LoginScreen()));
                      },
                      icon: const Icon(Icons.logout_rounded),
                      label: const Text('Logout', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFFFEBEE),
                        foregroundColor: const Color(0xFFC62828),
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _settingItem(IconData icon, String title, String subtitle, Color color) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10)],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(14)),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15, color: Color(0xFF0A0F5C))),
        subtitle: Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        trailing: const Icon(Icons.chevron_right_rounded, color: Colors.grey),
        onTap: () {},
      ),
    );
  }

  String _getGreeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'morning';
    if (h < 17) return 'afternoon';
    return 'evening';
  }
}