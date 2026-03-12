import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/services/api_service.dart';
import 'package:intl/intl.dart';
import 'package:frontend/screens/student/student_dashboard.dart'; // for AppColors

class StudentMaterialsScreen extends StatefulWidget {
  const StudentMaterialsScreen({super.key});

  @override
  State<StudentMaterialsScreen> createState() => _StudentMaterialsScreenState();
}

class _StudentMaterialsScreenState extends State<StudentMaterialsScreen> {
  List<dynamic> _materials = [];
  bool _isLoading = true;
  String _selectedFilter = 'All';
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  final _filters = ['All', 'Notes', 'Assignments', 'Past Papers'];

  @override
  void initState() {
    super.initState();
    _fetchMaterials();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _fetchMaterials() async {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    try {
      final response = await ApiService.get(
          '/student/materials?semester=${user!['current_semester']}&department=${user['department']}');
      if (mounted) setState(() { _materials = response; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  List<dynamic> get _filtered {
    var list = _materials;
    if (_selectedFilter != 'All') {
      list = list.where((m) {
        final t = (m['type'] ?? '').toString().toLowerCase();
        if (_selectedFilter == 'Notes') return t == 'note';
        if (_selectedFilter == 'Assignments') return t == 'assignment';
        return t == 'paper' || t == 'past_paper' || t == 'lastyear' || t == 'pastpaper';
      }).toList();
    }
    if (_searchQuery.isNotEmpty) {
      list = list.where((m) =>
        (m['subject_name'] ?? '').toString().toLowerCase().contains(_searchQuery.toLowerCase()) ||
        (m['title'] ?? '').toString().toLowerCase().contains(_searchQuery.toLowerCase())
      ).toList();
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filtered;
    final subjects = filtered.map((m) => (m['subject_name'] ?? 'Unknown').toString()).toSet().toList();

    // Recent materials (last 3)
    final recent = [..._materials]..sort((a, b) {
      try { return DateTime.parse(b['created_at']).compareTo(DateTime.parse(a['created_at'])); }
      catch (_) { return 0; }
    });
    final recentSlice = recent.take(3).toList();

    return Scaffold(
      backgroundColor: AppColors.paper,
      body: CustomScrollView(
        slivers: [
          // Header
          SliverToBoxAdapter(
            child: Container(
              color: Colors.white,
              padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 16, 24, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Study Materials',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24,
                          color: AppColors.ink, letterSpacing: -0.5)),
                  const SizedBox(height: 14),

                  // Search bar
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: AppColors.paper,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.search_rounded, color: AppColors.muted, size: 18),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: _searchCtrl,
                            onChanged: (v) => setState(() => _searchQuery = v),
                            decoration: const InputDecoration.collapsed(
                                hintText: 'Search subjects or files...',
                                hintStyle: TextStyle(color: AppColors.muted, fontSize: 14)),
                            style: const TextStyle(fontSize: 14, color: AppColors.ink),
                          ),
                        ),
                        if (_searchQuery.isNotEmpty)
                          GestureDetector(
                            onTap: () { _searchCtrl.clear(); setState(() => _searchQuery = ''); },
                            child: const Icon(Icons.close_rounded, color: AppColors.muted, size: 18),
                          ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Filter chips
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _filters.map((f) {
                        final active = _selectedFilter == f;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: GestureDetector(
                            onTap: () => setState(() => _selectedFilter = f),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 200),
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                              decoration: BoxDecoration(
                                color: active ? AppColors.ink : Colors.white,
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                    color: active ? AppColors.ink : AppColors.border, width: 1.5),
                              ),
                              child: Text(f,
                                  style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      color: active ? Colors.white : AppColors.muted)),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),

          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2)),
            )
          else ...[

            // Recently Added section (only on All + no search)
            if (_selectedFilter == 'All' && _searchQuery.isEmpty && recentSlice.isNotEmpty) ...[
              const _SectionLabel(label: 'Recently Added'),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 0),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) => _FileCard(item: recentSlice[i]),
                    childCount: recentSlice.length,
                  ),
                ),
              ),
            ],

            if (subjects.isEmpty)
              SliverFillRemaining(
                child: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 72, height: 72,
                        decoration: BoxDecoration(color: AppColors.border, shape: BoxShape.circle),
                        child: const Icon(Icons.folder_off_rounded, color: AppColors.muted, size: 32),
                      ),
                      const SizedBox(height: 14),
                      const Text('No materials found',
                          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.ink)),
                    ],
                  ),
                ),
              )
            else ...[
              const _SectionLabel(label: 'By Subject'),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 40),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (ctx, i) {
                      final subject = subjects[i];
                      final items = filtered.where((m) => (m['subject_name'] ?? '') == subject).toList();
                      final notes = items.where((m) => (m['type'] ?? '').toString().toLowerCase() == 'note').length;
                      final assignments = items.where((m) => (m['type'] ?? '').toString().toLowerCase() == 'assignment').length;
                      final papers = items.where((m) {
                        final t = (m['type'] ?? '').toString().toLowerCase();
                        return t == 'paper' || t == 'past_paper' || t == 'lastyear';
                      }).length;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: GestureDetector(
                          onTap: () => Navigator.push(ctx, MaterialPageRoute(
                              builder: (_) => SubjectMaterialsPage(
                                  subject: subject,
                                  materials: _materials.where((m) => (m['subject_name'] ?? '') == subject).toList()))),
                          child: Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: AppColors.border),
                              boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8)],
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 46, height: 46,
                                  decoration: BoxDecoration(
                                    color: AppColors.accent.withOpacity(0.08),
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: const Icon(Icons.menu_book_rounded, color: AppColors.accent, size: 22),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(subject,
                                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, color: AppColors.ink)),
                                      const SizedBox(height: 4),
                                      Text('${items.length} item${items.length == 1 ? '' : 's'}',
                                          style: const TextStyle(fontSize: 12, color: AppColors.muted)),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 6,
                                        children: [
                                          if (notes > 0) _TypeChip(label: '$notes Notes', color: AppColors.accent),
                                          if (assignments > 0) _TypeChip(label: '$assignments Assign.', color: AppColors.accent2),
                                          if (papers > 0) _TypeChip(label: '$papers Papers', color: AppColors.success),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const Icon(Icons.chevron_right_rounded, color: AppColors.muted),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                    childCount: subjects.length,
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;
  const _SectionLabel({required this.label});
  @override
  Widget build(BuildContext context) => SliverPadding(
    padding: const EdgeInsets.fromLTRB(24, 16, 24, 10),
    sliver: SliverToBoxAdapter(
      child: Text(label.toUpperCase(),
          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: AppColors.muted, letterSpacing: 1.5)),
    ),
  );
}

class _TypeChip extends StatelessWidget {
  final String label; final Color color;
  const _TypeChip({required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(6)),
    child: Text(label, style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: color)),
  );
}

class _FileCard extends StatelessWidget {
  final dynamic item;
  const _FileCard({required this.item});

  @override
  Widget build(BuildContext context) {
    String dateStr = '';
    try {
      if (item['created_at'] != null) {
        dateStr = DateFormat.yMMMd().format(DateTime.parse(item['created_at'].toString()));
      }
    } catch (_) {}

    final type = (item['type'] ?? '').toString().toLowerCase();
    Color typeColor = AppColors.accent;
    if (type == 'assignment') typeColor = AppColors.accent2;
    if (type == 'paper' || type == 'past_paper') typeColor = AppColors.success;

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: AppColors.border),
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 6)],
        ),
        child: Row(
          children: [
            Container(
              width: 42, height: 42,
              decoration: BoxDecoration(color: typeColor.withOpacity(0.1), borderRadius: BorderRadius.circular(12)),
              child: Icon(Icons.insert_drive_file_rounded, color: typeColor, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item['title'] ?? 'Untitled',
                      style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: AppColors.ink),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 3),
                  Text('${item['subject_name'] ?? ''} • $dateStr',
                      style: const TextStyle(fontSize: 11, color: AppColors.muted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Download started...'), behavior: SnackBarBehavior.floating,
                      backgroundColor: AppColors.ink)),
              child: Container(
                width: 36, height: 36,
                decoration: BoxDecoration(
                  color: AppColors.accent.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.download_rounded, color: AppColors.accent, size: 18),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────── Subject Materials Page ───────────────────
class SubjectMaterialsPage extends StatelessWidget {
  final String subject;
  final List<dynamic> materials;
  const SubjectMaterialsPage({super.key, required this.subject, required this.materials});

  @override
  Widget build(BuildContext context) {
    final notes = materials.where((m) => (m['type'] ?? '').toString().toLowerCase() == 'note').toList();
    final assignments = materials.where((m) => (m['type'] ?? '').toString().toLowerCase() == 'assignment').toList();
    final papers = materials.where((m) {
      final t = (m['type'] ?? '').toString().toLowerCase();
      return t == 'paper' || t == 'past_paper' || t == 'lastyear';
    }).toList();

    return Scaffold(
      backgroundColor: AppColors.paper,
      appBar: AppBar(
        backgroundColor: AppColors.ink,
        foregroundColor: Colors.white,
        title: Text(subject, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17)),
        centerTitle: true,
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
            child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        elevation: 0,
      ),
      body: materials.isEmpty
          ? const Center(child: Text('No materials.', style: TextStyle(color: AppColors.muted)))
          : ListView(
              padding: const EdgeInsets.all(24),
              children: [
                if (notes.isNotEmpty) ...[
                  _SubSectionHeader(label: 'Notes', count: notes.length, color: AppColors.accent),
                  ...notes.map((item) => _FileCard(item: item)),
                  const SizedBox(height: 8),
                ],
                if (assignments.isNotEmpty) ...[
                  _SubSectionHeader(label: 'Assignments', count: assignments.length, color: AppColors.accent2),
                  ...assignments.map((item) => _FileCard(item: item)),
                  const SizedBox(height: 8),
                ],
                if (papers.isNotEmpty) ...[
                  _SubSectionHeader(label: 'Past Papers', count: papers.length, color: AppColors.success),
                  ...papers.map((item) => _FileCard(item: item)),
                ],
                const SizedBox(height: 40),
              ],
            ),
    );
  }
}

class _SubSectionHeader extends StatelessWidget {
  final String label; final int count; final Color color;
  const _SubSectionHeader({required this.label, required this.count, required this.color});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Row(
      children: [
        Container(
          width: 4, height: 16,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 10),
        Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14, color: AppColors.ink)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(8)),
          child: Text('$count', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 11, color: color)),
        ),
      ],
    ),
  );
}