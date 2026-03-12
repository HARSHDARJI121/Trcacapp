import 'package:flutter/material.dart';
import 'package:frontend/services/api_service.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> {
  final TextEditingController _searchController = TextEditingController();

  // Data
  List<dynamic> _pendingUsers = [];
  List<dynamic> _allUsers = [];
  List<String> _departments = [];
  bool _isLoadingPending = true;
  bool _isLoadingAll = true;
  bool _isLoadingDepartments = true;

  // Filters
  String? _selectedDepartment;
  int? _selectedSemester;
  String? _appliedDepartment;
  int? _appliedSemester;

  @override
  void initState() {
    super.initState();
    _fetchPending();
    _fetchDepartments();
    _fetchAllUsers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _fetchPending() async {
    try {
      final response = await ApiService.get('/admin/pending-users');
      if (mounted) {
        setState(() {
          _pendingUsers = response as List;
          _isLoadingPending = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingPending = false);
    }
  }

  Future<void> _fetchAllUsers() async {
    try {
      final response = await ApiService.get('/admin/users');
      if (mounted) {
        setState(() {
          _allUsers = response as List;
          _isLoadingAll = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoadingAll = false);
    }
  }

  Future<void> _fetchDepartments() async {
    try {
      debugPrint("🔄 Fetching departments...");
      final List<String> response = await ApiService.getDepartments();
      debugPrint("✅ Departments fetched: $response");
      if (!mounted) return;
      setState(() {
        _departments = response;
        _isLoadingDepartments = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoadingDepartments = false);
      debugPrint("❌ Department Fetch Error: $e");
    }
  }

  Future<void> _refreshAll() async {
    setState(() {
      _isLoadingPending = true;
      _isLoadingDepartments = true;
      _isLoadingAll = true;
    });
    await _fetchPending();
    await _fetchDepartments();
    await _fetchAllUsers();
  }

  Future<void> _updateStatus(int id, bool approve) async {
    try {
      final endpoint = approve ? '/admin/approve-user/$id' : '/admin/reject-user/$id';
      await ApiService.put(endpoint);
      await _refreshAll();
      if (!mounted) return;
      _showToast(
        approve ? '✓ User approved successfully' : '✗ User rejected',
        approve ? const Color(0xFF00C853) : const Color(0xFFFF1744),
        approve ? Icons.check_circle_rounded : Icons.cancel_rounded,
      );
    } catch (e) {
      if (!mounted) return;
      _showToast('Error: $e', const Color(0xFFFF1744), Icons.error_rounded);
    }
  }

  void _showToast(String message, Color color, IconData icon) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(icon, color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(child: Text(message, style: const TextStyle(fontWeight: FontWeight.w600))),
          ],
        ),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.all(16),
        elevation: 8,
      ),
    );
  }

  List<dynamic> _getFilteredStudents() {
    return _allUsers.where((u) {
      if (u['role'] != 'student') return false;
      if (_appliedDepartment != null && u['department'] != _appliedDepartment) return false;
      if (_appliedSemester != null && u['current_semester'] != _appliedSemester) return false;
      final q = _searchController.text.toLowerCase();
      return q.isEmpty ||
          (u['name'] ?? '').toLowerCase().contains(q) ||
          (u['email'] ?? '').toLowerCase().contains(q);
    }).toList();
  }

  List<dynamic> _getFilteredTeachers() {
    return _allUsers.where((u) {
      if (u['role'] != 'teacher') return false;
      if (_appliedDepartment != null && u['department'] != _appliedDepartment) return false;
      final q = _searchController.text.toLowerCase();
      return q.isEmpty ||
          (u['name'] ?? '').toLowerCase().contains(q) ||
          (u['email'] ?? '').toLowerCase().contains(q);
    }).toList();
  }

  // ─── THEME COLORS ───────────────────────────────────────────────────────────
  static const _navy = Color(0xFF0A0F5C);
  static const _navyLight = Color(0xFF1A237E);
  static const _blue = Color(0xFF1565C0);
  static const _accent = Color(0xFF00B0FF);
  static const _orange = Color(0xFFFF6D00);
  static const _orangeLight = Color(0xFFFF8F00);
  static const _bg = Color(0xFFF4F6FB);
  static const _surface = Colors.white;
  static const _green = Color(0xFF00C853);
  static const _red = Color(0xFFFF1744);
  static const _amber = Color(0xFFFFAB00);

  @override
  Widget build(BuildContext context) {
    // ✅ FIX: Use DefaultTabController — no manual TabController needed
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: _bg,
        body: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: TabBarView(
                children: [
                  _buildPendingTab(),
                  _buildApprovedTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── PREMIUM HEADER ─────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_navy, _navyLight, Color(0xFF283593)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [
          BoxShadow(color: Color(0x400A0F5C), blurRadius: 24, offset: Offset(0, 8)),
        ],
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Title row
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: Colors.white.withOpacity(0.2)),
                    ),
                    child: const Icon(Icons.admin_panel_settings_rounded, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 14),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('User Management',
                          style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 20,
                              letterSpacing: -0.3)),
                      Text('Admin Dashboard',
                          style: TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.w500)),
                    ],
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: _green.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: _green.withOpacity(0.5)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(width: 6, height: 6,
                            decoration: const BoxDecoration(color: _green, shape: BoxShape.circle)),
                        const SizedBox(width: 5),
                        const Text('Live', style: TextStyle(color: _green, fontSize: 11, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            // Stats row
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  _headerStat('Total Users', '${_allUsers.length}', Icons.people_rounded, _accent),
                  const SizedBox(width: 10),
                  _headerStat('Pending', '${_pendingUsers.length}', Icons.pending_rounded, _amber),
                  const SizedBox(width: 10),
                  _headerStat('Departments', '${_departments.length}', Icons.account_balance_rounded, const Color(0xFFB39DDB)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // ✅ TabBar — controlled by DefaultTabController above
            TabBar(
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white38,
              indicatorColor: _accent,
              indicatorWeight: 3,
              indicatorSize: TabBarIndicatorSize.label,
              labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, letterSpacing: 0.3),
              unselectedLabelStyle: const TextStyle(fontWeight: FontWeight.w500, fontSize: 13),
              tabs: [
                Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.pending_rounded, size: 16),
                      const SizedBox(width: 6),
                      const Text('Pending'),
                      if (_pendingUsers.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: _red, borderRadius: BorderRadius.circular(8)),
                          child: Text('${_pendingUsers.length}',
                              style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800)),
                        ),
                      ],
                    ],
                  ),
                ),
                const Tab(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.verified_user_rounded, size: 16),
                      SizedBox(width: 6),
                      Text('Approved'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _headerStat(String label, String value, IconData icon, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.09),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withOpacity(0.13)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(color: color.withOpacity(0.18), borderRadius: BorderRadius.circular(8)),
              child: Icon(icon, color: color, size: 14),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(value, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                  Text(label,
                      style: const TextStyle(color: Colors.white54, fontSize: 9, fontWeight: FontWeight.w500),
                      overflow: TextOverflow.ellipsis),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ─── PENDING TAB ────────────────────────────────────────────────────────────
  Widget _buildPendingTab() {
    if (_isLoadingPending) return _buildLoader();

    final pending = _pendingUsers;

    return RefreshIndicator(
      color: _navy,
      onRefresh: _refreshAll,
      child: pending.isEmpty
          ? ListView(
              children: [
                SizedBox(height: MediaQuery.of(context).size.height * 0.25),
                _buildEmpty('All caught up!', 'No pending approvals right now',
                    Icons.check_circle_rounded, _green),
              ],
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 16),
              itemCount: pending.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: _buildPendingCard(pending[i]),
              ),
            ),
    );
  }

  Widget _buildPendingCard(Map<String, dynamic> user) {
    final isTeacher = user['role'] == 'teacher';
    final accent = isTeacher ? _orange : _blue;

    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: _amber.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(color: _amber.withOpacity(0.08), blurRadius: 20, offset: const Offset(0, 6)),
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          Container(
            height: 4,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: [_amber.withOpacity(0.6), _amber]),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [BoxShadow(color: accent.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 4))],
                      ),
                      child: _roleAvatar(isTeacher, size: 52),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(user['name'] ?? '',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w800, fontSize: 16, color: _navy, letterSpacing: -0.2)),
                          const SizedBox(height: 3),
                          Text(user['email'] ?? '',
                              style: TextStyle(color: Colors.grey[500], fontSize: 12),
                              overflow: TextOverflow.ellipsis),
                          const SizedBox(height: 7),
                          _roleBadge(isTeacher),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                            colors: [_amber.withOpacity(0.15), _amber.withOpacity(0.25)]),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _amber.withOpacity(0.6)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: const [
                          Icon(Icons.schedule_rounded, size: 11, color: _amber),
                          SizedBox(width: 4),
                          Text('Pending',
                              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: _amber)),
                        ],
                      ),
                    ),
                  ],
                ),
                if (user['department'] != null ||
                    user['roll_no'] != null ||
                    user['phone_number'] != null) ...[
                  const SizedBox(height: 14),
                  Container(height: 1, color: const Color(0xFFF0F0F0)),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      if (user['department'] != null)
                        _infoChip(Icons.business_rounded, user['department']),
                      if (user['roll_no'] != null)
                        _infoChip(Icons.badge_rounded, 'Roll: ${user['roll_no']}'),
                      if (user['current_semester'] != null)
                        _infoChip(Icons.calendar_today_rounded, 'Sem: ${user['current_semester']}'),
                      if (user['phone_number'] != null)
                        _infoChip(Icons.phone_rounded, user['phone_number']),
                    ],
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _premiumButton(
                        label: 'Approve',
                        icon: Icons.check_rounded,
                        onTap: () => _updateStatus(user['id'], true),
                        gradient: const LinearGradient(colors: [Color(0xFF00C853), Color(0xFF1B5E20)]),
                        shadowColor: _green,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _outlineButton(
                        label: 'Reject',
                        icon: Icons.close_rounded,
                        onTap: () => _updateStatus(user['id'], false),
                        color: _red,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── APPROVED TAB ───────────────────────────────────────────────────────────
  Widget _buildApprovedTab() {
    if (_isLoadingAll || _isLoadingDepartments) return _buildLoader();

    final students = _getFilteredStudents();
    final teachers = _getFilteredTeachers();

    return Column(
      children: [
        // Filter Panel
        Container(
          decoration: const BoxDecoration(
            color: _surface,
            boxShadow: [BoxShadow(color: Color(0x0A000000), blurRadius: 12, offset: Offset(0, 4))],
          ),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                child: Container(
                  decoration: BoxDecoration(
                    color: _bg,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: const Color(0xFFE8EAF0)),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(fontSize: 14, color: _navy, fontWeight: FontWeight.w500),
                    decoration: InputDecoration(
                      hintText: 'Search name, email...',
                      hintStyle: TextStyle(color: Colors.grey[400], fontSize: 13),
                      prefixIcon: Icon(Icons.search_rounded, color: Colors.grey[400], size: 20),
                      suffixIcon: _searchController.text.isNotEmpty
                          ? IconButton(
                              icon: Icon(Icons.clear_rounded, color: Colors.grey[400], size: 18),
                              onPressed: () => setState(() => _searchController.clear()))
                          : null,
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Row(
                  children: [
                    Expanded(
                      child: _styledDropdown<String>(
                        value: _selectedDepartment,
                        hint: 'Department',
                        icon: Icons.account_balance_rounded,
                        onChanged: (v) => setState(() => _selectedDepartment = v),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('All Departments')),
                          ..._departments.map((d) =>
                              DropdownMenuItem(value: d, child: Text(d, overflow: TextOverflow.ellipsis))),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _styledDropdown<int>(
                        value: _selectedSemester,
                        hint: 'Semester',
                        icon: Icons.calendar_today_rounded,
                        onChanged: (v) => setState(() => _selectedSemester = v),
                        items: [
                          const DropdownMenuItem(value: null, child: Text('All Semesters')),
                          ...List.generate(6, (i) => i + 1).map((s) =>
                              DropdownMenuItem(value: s, child: Text('Semester $s'))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                child: Row(
                  children: [
                    Expanded(
                      flex: 2,
                      child: _premiumButton(
                        label: 'Apply Filter',
                        icon: Icons.filter_list_rounded,
                        onTap: () => setState(() {
                          _appliedDepartment = _selectedDepartment;
                          _appliedSemester = _selectedSemester;
                        }),
                        gradient: const LinearGradient(colors: [_navy, _blue]),
                        shadowColor: _navy,
                        compact: true,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 1,
                      child: _outlineButton(
                        label: 'Clear',
                        icon: Icons.refresh_rounded,
                        onTap: () => setState(() {
                          _selectedDepartment = null;
                          _selectedSemester = null;
                          _appliedDepartment = null;
                          _appliedSemester = null;
                          _searchController.clear();
                        }),
                        color: Colors.grey.shade600,
                        compact: true,
                      ),
                    ),
                  ],
                ),
              ),
              if (_appliedDepartment != null || _appliedSemester != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                  child: Row(
                    children: [
                      const Icon(Icons.tune_rounded, size: 13, color: _blue),
                      const SizedBox(width: 5),
                      const Text('Active: ',
                          style: TextStyle(fontSize: 11, color: _blue, fontWeight: FontWeight.w700)),
                      if (_appliedDepartment != null) _activeFilterChip(_appliedDepartment!),
                      if (_appliedSemester != null) ...[
                        const SizedBox(width: 6),
                        _activeFilterChip('Sem $_appliedSemester'),
                      ],
                    ],
                  ),
                ),
            ],
          ),
        ),

        // Split Panel
        Expanded(
          child: RefreshIndicator(
            color: _navy,
            onRefresh: _refreshAll,
            child: Row(
              children: [
                // Students column
                Expanded(
                  child: Column(
                    children: [
                      _columnHeader(
                        label: 'Students',
                        count: students.length,
                        icon: Icons.school_rounded,
                        gradientColors: const [Color(0xFF1565C0), Color(0xFF0D47A1)],
                      ),
                      Expanded(
                        child: students.isEmpty
                            ? _buildEmpty('No students', 'Adjust filters', Icons.school_rounded, _blue)
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(12, 12, 6, 16),
                                itemCount: students.length,
                                itemBuilder: (_, i) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: _buildUserCard(students[i], 'student'),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
                // Gradient divider
                Container(
                  width: 1,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: [Colors.transparent, Color(0xFFDDE1EC), Colors.transparent],
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                    ),
                  ),
                ),
                // Teachers column
                Expanded(
                  child: Column(
                    children: [
                      _columnHeader(
                        label: 'Teachers',
                        count: teachers.length,
                        icon: Icons.history_edu_rounded,
                        gradientColors: const [Color(0xFFE65100), Color(0xFFBF360C)],
                      ),
                      Expanded(
                        child: teachers.isEmpty
                            ? _buildEmpty('No teachers', 'Adjust filters', Icons.history_edu_rounded, _orange)
                            : ListView.builder(
                                padding: const EdgeInsets.fromLTRB(6, 12, 12, 16),
                                itemCount: teachers.length,
                                itemBuilder: (_, i) => Padding(
                                  padding: const EdgeInsets.only(bottom: 8),
                                  child: _buildUserCard(teachers[i], 'teacher'),
                                ),
                              ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _columnHeader({
    required String label,
    required int count,
    required IconData icon,
    required List<Color> gradientColors,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
            colors: gradientColors, begin: Alignment.centerLeft, end: Alignment.centerRight),
        boxShadow: [
          BoxShadow(color: gradientColors[0].withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 3))
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(9)),
            child: Icon(icon, color: Colors.white, size: 15),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(label,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 14),
                overflow: TextOverflow.ellipsis),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: Colors.white.withOpacity(0.3)),
            ),
            child: Text('$count',
                style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w800)),
          ),
        ],
      ),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user, String role) {
    final isTeacher = role == 'teacher';
    final accent = isTeacher ? _orange : _blue;

    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: accent.withOpacity(0.08)),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        children: [
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(color: accent.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3))
              ],
            ),
            child: _roleAvatar(isTeacher, size: 40),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(user['name'] ?? '',
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: _navy),
                          overflow: TextOverflow.ellipsis),
                    ),
                    Container(
                        width: 7,
                        height: 7,
                        decoration: const BoxDecoration(color: _green, shape: BoxShape.circle)),
                  ],
                ),
                const SizedBox(height: 2),
                Text(user['email'] ?? '',
                    style: TextStyle(color: Colors.grey[500], fontSize: 10),
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 5),
                Wrap(
                  spacing: 4,
                  runSpacing: 3,
                  children: [
                    if (user['department'] != null) _infoChip(Icons.business_rounded, user['department']),
                    if (user['roll_no'] != null && !isTeacher)
                      _infoChip(Icons.badge_rounded, user['roll_no']),
                    if (user['current_semester'] != null && !isTeacher)
                      _infoChip(Icons.calendar_today_rounded, 'S${user['current_semester']}'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── SHARED HELPERS ─────────────────────────────────────────────────────────

  Widget _roleAvatar(bool isTeacher, {double size = 48}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isTeacher
              ? [const Color(0xFFFF8F00), const Color(0xFFE65100)]
              : [const Color(0xFF1565C0), const Color(0xFF0A0F5C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(
          isTeacher ? Icons.history_edu_rounded : Icons.school_rounded,
          color: Colors.white,
          size: size * 0.46),
    );
  }

  Widget _roleBadge(bool isTeacher) {
    final color = isTeacher ? _orange : _blue;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(isTeacher ? Icons.history_edu_rounded : Icons.school_rounded, size: 10, color: color),
          const SizedBox(width: 4),
          Text(isTeacher ? 'Teacher' : 'Student',
              style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
        ],
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
          color: const Color(0xFFF4F6FB),
          borderRadius: BorderRadius.circular(7),
          border: Border.all(color: const Color(0xFFE8EAF0))),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 9, color: const Color(0xFF8C9BC0)),
          const SizedBox(width: 3),
          Text(label,
              style: const TextStyle(
                  fontSize: 9, fontWeight: FontWeight.w600, color: Color(0xFF5C6890))),
        ],
      ),
    );
  }

  Widget _activeFilterChip(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: _blue.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _blue.withOpacity(0.3)),
      ),
      child: Text(label,
          style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _blue)),
    );
  }

  Widget _styledDropdown<T>({
    required T? value,
    required String hint,
    required IconData icon,
    required ValueChanged<T?> onChanged,
    required List<DropdownMenuItem<T>> items,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE8EAF0)),
      ),
      child: DropdownButtonFormField<T>(
        value: value,
        onChanged: onChanged,
        isExpanded: true,
        icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 18),
        style: const TextStyle(color: _navy, fontSize: 12, fontWeight: FontWeight.w600),
        decoration: InputDecoration(
          prefixIcon: Icon(icon, size: 16, color: const Color(0xFF8C9BC0)),
          hintText: hint,
          hintStyle: TextStyle(color: Colors.grey[400], fontSize: 12),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
        ),
        dropdownColor: Colors.white,
        borderRadius: BorderRadius.circular(16),
        items: items,
      ),
    );
  }

  Widget _premiumButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    required LinearGradient gradient,
    required Color shadowColor,
    bool compact = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: compact ? 11 : 13),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(color: shadowColor.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 4))
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: Colors.white),
            const SizedBox(width: 6),
            Text(label,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _outlineButton({
    required String label,
    required IconData icon,
    required VoidCallback onTap,
    required Color color,
    bool compact = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: EdgeInsets.symmetric(vertical: compact ? 11 : 13),
        decoration: BoxDecoration(
          color: color.withOpacity(0.05),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.5)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(label,
                style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildLoader() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: _surface,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(color: _navy.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 6))
              ],
            ),
            child: const CircularProgressIndicator(
              color: _navy, strokeWidth: 3, strokeCap: StrokeCap.round),
          ),
          const SizedBox(height: 16),
          Text('Loading...', style: TextStyle(color: Colors.grey[500], fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildEmpty(String title, String subtitle, IconData icon, Color color) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              gradient: RadialGradient(
                  colors: [color.withOpacity(0.12), color.withOpacity(0.04)]),
              shape: BoxShape.circle,
              border: Border.all(color: color.withOpacity(0.15), width: 2),
            ),
            child: Icon(icon, size: 42, color: color.withOpacity(0.6)),
          ),
          const SizedBox(height: 14),
          Text(title,
              style: TextStyle(color: Colors.grey[700], fontSize: 15, fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(subtitle, style: TextStyle(color: Colors.grey[400], fontSize: 12)),
          const SizedBox(height: 6),
          Text('Pull to refresh', style: TextStyle(color: Colors.grey[300], fontSize: 11)),
        ],
      ),
    );
  }
}