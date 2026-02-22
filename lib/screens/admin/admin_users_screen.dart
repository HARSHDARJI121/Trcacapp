import 'package:flutter/material.dart';
import 'package:frontend/services/api_service.dart';

class AdminUsersScreen extends StatefulWidget {
  const AdminUsersScreen({super.key});

  @override
  State<AdminUsersScreen> createState() => _AdminUsersScreenState();
}

class _AdminUsersScreenState extends State<AdminUsersScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final TextEditingController _searchController = TextEditingController();

  // Separate lists: pending vs approved
  List<dynamic> _pendingUsers = [];
  List<dynamic> _allUsers = [];
  bool _isLoadingPending = true;
  bool _isLoadingAll = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _fetchPending();
    _fetchAllUsers();
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  /// Fetch pending (unapproved) users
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

  /// Fetch all approved users
  /// Update your backend: GET /admin/users → returns all users (both teachers & students, approved)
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

  Future<void> _refreshAll() async {
    setState(() {
      _isLoadingPending = true;
      _isLoadingAll = true;
    });
    await _fetchPending();
    await _fetchAllUsers();
  }

  Future<void> _updateStatus(int id, bool approve) async {
    try {
      final endpoint = approve ? '/admin/approve-user/$id' : '/admin/reject-user/$id';
      await ApiService.put(endpoint);
      await _refreshAll();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(approve ? '✓ User approved successfully' : 'User rejected'),
        backgroundColor: approve ? const Color(0xFF2E7D32) : Colors.red,
      ));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  List<dynamic> _filter(List<dynamic> source, String role) {
    final q = _searchController.text.toLowerCase();
    return source.where((u) {
      final matchRole = u['role'] == role;
      final matchQuery = q.isEmpty ||
          (u['name'] ?? '').toLowerCase().contains(q) ||
          (u['email'] ?? '').toLowerCase().contains(q) ||
          (u['department'] ?? '').toLowerCase().contains(q);
      return matchRole && matchQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F8),
      body: NestedScrollView(
        headerSliverBuilder: (context, _) => [
          SliverAppBar(
            backgroundColor: const Color(0xFFF0F2F8),
            floating: true,
            pinned: true,
            elevation: 0,
            title: const Text('User Management', style: TextStyle(color: Color(0xFF0A0F5C), fontWeight: FontWeight.w900, fontSize: 22)),
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(100),
              child: Column(
                children: [
                  // Search bar
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: TextField(
                      controller: _searchController,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search by name, email, department...',
                        hintStyle: const TextStyle(color: Colors.grey, fontSize: 13),
                        prefixIcon: const Icon(Icons.search_rounded, color: Colors.grey),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(icon: const Icon(Icons.clear_rounded, color: Colors.grey), onPressed: () => setState(() => _searchController.clear()))
                            : null,
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                    ),
                  ),
                  // Tab bar
                  TabBar(
                    controller: _tabController,
                    labelColor: const Color(0xFF0A0F5C),
                    unselectedLabelColor: Colors.grey,
                    indicatorColor: const Color(0xFF0A0F5C),
                    indicatorWeight: 3,
                    labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    tabs: [
                      Tab(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text('Pending'),
                            if (_pendingUsers.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                decoration: BoxDecoration(color: const Color(0xFFC62828), borderRadius: BorderRadius.circular(10)),
                                child: Text('${_pendingUsers.length}', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w800)),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const Tab(text: 'Teachers'),
                      const Tab(text: 'Students'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
        body: RefreshIndicator(
          color: const Color(0xFF0A0F5C),
          onRefresh: _refreshAll,
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildPendingTab(),
              _buildApprovedTab('teacher'),
              _buildApprovedTab('student'),
            ],
          ),
        ),
      ),
    );
  }

  // ─── PENDING TAB ────────────────────────────────────────────────────────────
  Widget _buildPendingTab() {
    if (_isLoadingPending) return const Center(child: CircularProgressIndicator());

    final pending = _pendingUsers.where((u) {
      final q = _searchController.text.toLowerCase();
      return q.isEmpty ||
          (u['name'] ?? '').toLowerCase().contains(q) ||
          (u['email'] ?? '').toLowerCase().contains(q);
    }).toList();

    if (pending.isEmpty) {
      return _buildEmpty('No pending approvals', Icons.check_circle_rounded, const Color(0xFF558B2F));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: pending.length,
      itemBuilder: (_, i) => _buildPendingCard(pending[i]),
    );
  }

  Widget _buildPendingCard(Map<String, dynamic> user) {
    final isTeacher = user['role'] == 'teacher';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFFCC02).withOpacity(0.4), width: 1.5),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _roleAvatar(isTeacher, size: 50),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(user['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16, color: Color(0xFF0A0F5C))),
                    const SizedBox(height: 2),
                    Text(user['email'] ?? '', style: const TextStyle(color: Colors.grey, fontSize: 12), overflow: TextOverflow.ellipsis),
                    const SizedBox(height: 6),
                    _roleBadge(isTeacher),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFF8E1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFFFCC02)),
                ),
                child: const Text('Pending', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: Color(0xFFE65100))),
              ),
            ],
          ),
          if (user['department'] != null || user['roll_no'] != null || user['phone_number'] != null) ...[
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                if (user['department'] != null) _infoChip(Icons.business_rounded, user['department']),
                if (user['roll_no'] != null) _infoChip(Icons.badge_rounded, 'Roll: ${user['roll_no']}'),
                if (user['current_semester'] != null) _infoChip(Icons.calendar_today_rounded, 'Sem: ${user['current_semester']}'),
                if (user['phone_number'] != null) _infoChip(Icons.phone_rounded, user['phone_number']),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () => _updateStatus(user['id'], true),
                  icon: const Icon(Icons.check_rounded, size: 16),
                  label: const Text('Approve', style: TextStyle(fontWeight: FontWeight.w700)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF2E7D32),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _updateStatus(user['id'], false),
                  icon: const Icon(Icons.close_rounded, size: 16),
                  label: const Text('Reject', style: TextStyle(fontWeight: FontWeight.w700)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFC62828),
                    side: const BorderSide(color: Color(0xFFC62828)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── APPROVED USERS TAB ─────────────────────────────────────────────────────
  Widget _buildApprovedTab(String role) {
    if (_isLoadingAll) return const Center(child: CircularProgressIndicator());
    final filtered = _filter(_allUsers, role);

    if (filtered.isEmpty) {
      return _buildEmpty(
        'No ${role}s found',
        role == 'teacher' ? Icons.history_edu_rounded : Icons.school_rounded,
        role == 'teacher' ? const Color(0xFFE65100) : const Color(0xFF1565C0),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: filtered.length,
      itemBuilder: (_, i) => _buildUserCard(filtered[i], role),
    );
  }

  Widget _buildUserCard(Map<String, dynamic> user, String role) {
    final isTeacher = role == 'teacher';
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 4))],
      ),
      child: Row(
        children: [
          _roleAvatar(isTeacher, size: 52),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(user['name'] ?? '', style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15, color: Color(0xFF0A0F5C))),
                    ),
                    Container(
                      width: 8, height: 8,
                      decoration: const BoxDecoration(color: Color(0xFF69F0AE), shape: BoxShape.circle),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(user['email'] ?? '', style: const TextStyle(color: Colors.grey, fontSize: 12), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _roleBadge(isTeacher),
                    if (user['department'] != null) _infoChip(Icons.business_rounded, user['department']),
                    if (user['roll_no'] != null) _infoChip(Icons.badge_rounded, user['roll_no']),
                    if (user['current_semester'] != null) _infoChip(Icons.calendar_today_rounded, 'Sem ${user['current_semester']}'),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _roleAvatar(bool isTeacher, {double size = 48}) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isTeacher ? [const Color(0xFFFF8F00), const Color(0xFFE65100)] : [const Color(0xFF1565C0), const Color(0xFF0A0F5C)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(size * 0.3),
      ),
      child: Icon(isTeacher ? Icons.history_edu_rounded : Icons.school_rounded, color: Colors.white, size: size * 0.46),
    );
  }

  Widget _roleBadge(bool isTeacher) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isTeacher ? const Color(0xFFFFF3E0) : const Color(0xFFE3F2FD),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        isTeacher ? '👨‍🏫 Teacher' : '🎓 Student',
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: isTeacher ? Colors.orange[800] : Colors.blue[800]),
      ),
    );
  }

  Widget _infoChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(color: const Color(0xFFF5F5F5), borderRadius: BorderRadius.circular(8)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 10, color: Colors.grey[600]),
          const SizedBox(width: 4),
          Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.grey[700])),
        ],
      ),
    );
  }

  Widget _buildEmpty(String message, IconData icon, Color color) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(color: color.withOpacity(0.08), shape: BoxShape.circle),
            child: Icon(icon, size: 56, color: color.withOpacity(0.5)),
          ),
          const SizedBox(height: 16),
          Text(message, style: TextStyle(color: Colors.grey[500], fontSize: 16, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text('Pull down to refresh', style: TextStyle(color: Colors.grey[400], fontSize: 13)),
        ],
      ),
    );
  }
}