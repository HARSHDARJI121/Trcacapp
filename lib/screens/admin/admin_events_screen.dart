import 'dart:io';
import 'package:flutter/material.dart';
import 'package:frontend/services/event_service.dart';
import 'package:frontend/screens/admin/create_event_screen.dart';

class AdminEventsScreen extends StatefulWidget {
  const AdminEventsScreen({super.key});

  @override
  State<AdminEventsScreen> createState() => _AdminEventsScreenState();
}

class _AdminEventsScreenState extends State<AdminEventsScreen> {
  List<dynamic> _events = [];
  bool _isLoading = true;

  // ─── THEME ──────────────────────────────────────────────────────────────────
  static const _navy = Color(0xFF0A0F5C);
  static const _navyLight = Color(0xFF1A237E);
  static const _blue = Color(0xFF1565C0);
  static const _accent = Color(0xFF00B0FF);
  static const _bg = Color(0xFFF4F6FB);
  static const _surface = Colors.white;
  static const _green = Color(0xFF00C853);
  static const _red = Color(0xFFFF1744);

  @override
  void initState() {
    super.initState();
    _fetchEvents();
  }

  Future<void> _fetchEvents() async {
    try {
      final events = await EventService.getAllEvents();
      if (mounted) setState(() { _events = events; _isLoading = false; });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteEvent(int id) async {
    final confirm = await _showDeleteDialog();
    if (!confirm) return;
    try {
      await EventService.deleteEvent(id);
      _fetchEvents();
      if (!mounted) return;
      _showToast('Event deleted successfully', _red, Icons.delete_rounded);
    } catch (e) {
      _showToast('Error: $e', _red, Icons.error_rounded);
    }
  }

  Future<bool> _showDeleteDialog() async {
    return await showDialog<bool>(
      context: context,
      barrierColor: Colors.black54,
      builder: (ctx) => Dialog(
        backgroundColor: Colors.transparent,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 30, offset: const Offset(0, 10))],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(color: _red.withOpacity(0.1), shape: BoxShape.circle),
                child: const Icon(Icons.delete_forever_rounded, color: _red, size: 32),
              ),
              const SizedBox(height: 16),
              const Text('Delete Event?',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: _navy)),
              const SizedBox(height: 8),
              Text('This action cannot be undone.',
                  style: TextStyle(color: Colors.grey[500], fontSize: 13)),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx, false),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF4F6FB),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFE8EAF0)),
                        ),
                        child: const Center(
                          child: Text('Cancel',
                              style: TextStyle(fontWeight: FontWeight.w700, color: _navy, fontSize: 14)),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: GestureDetector(
                      onTap: () => Navigator.pop(ctx, true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(colors: [_red, Color(0xFFB71C1C)]),
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [BoxShadow(color: _red.withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 4))],
                        ),
                        child: const Center(
                          child: Text('Delete',
                              style: TextStyle(fontWeight: FontWeight.w700, color: Colors.white, fontSize: 14)),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    ) ?? false;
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

  String _formatMonth(String dateStr) {
    const months = ['JAN','FEB','MAR','APR','MAY','JUN','JUL','AUG','SEP','OCT','NOV','DEC'];
    try {
      final m = int.parse(dateStr.substring(5, 7));
      return months[m - 1];
    } catch (_) { return ''; }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: Column(
        children: [
          _buildHeader(),
          Expanded(
            child: _isLoading
                ? _buildLoader()
                : _events.isEmpty
                    ? _buildEmpty()
                    : RefreshIndicator(
                        color: _navy,
                        onRefresh: _fetchEvents,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 20, 16, 100),
                          itemCount: _events.length,
                          itemBuilder: (_, i) => Padding(
                            padding: const EdgeInsets.only(bottom: 16),
                            child: _buildEventCard(_events[i]),
                          ),
                        ),
                      ),
          ),
        ],
      ),
      floatingActionButton: _buildFAB(),
    );
  }

  // ─── HEADER ─────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_navy, _navyLight, Color(0xFF283593)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: [BoxShadow(color: Color(0x400A0F5C), blurRadius: 24, offset: Offset(0, 8))],
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
          child: Row(
            children: [
              Container(
                width: 44, height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(color: Colors.white.withOpacity(0.2)),
                ),
                child: const Icon(Icons.event_rounded, color: Colors.white, size: 22),
              ),
              const SizedBox(width: 14),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('Events',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800,
                          fontSize: 20, letterSpacing: -0.3)),
                  Text('${_events.length} scheduled',
                      style: const TextStyle(color: Colors.white54, fontSize: 12, fontWeight: FontWeight.w500)),
                ],
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.2)),
                ),
                child: Row(
                  children: [
                    Container(width: 6, height: 6,
                        decoration: const BoxDecoration(color: _green, shape: BoxShape.circle)),
                    const SizedBox(width: 6),
                    const Text('Live', style: TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── EVENT CARD ─────────────────────────────────────────────────────────────
  Widget _buildEventCard(Map<String, dynamic> event) {
    final hasImage = event['image_url'] != null && (event['image_url'] as String).isNotEmpty;
    final hasLocalImage = event['local_image_path'] != null && (event['local_image_path'] as String).isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: _navy.withOpacity(0.07), blurRadius: 20, offset: const Offset(0, 6)),
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 8, offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Image Banner ──
          if (hasImage || hasLocalImage)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              child: Stack(
                children: [
                  // Image
                  SizedBox(
                    width: double.infinity,
                    height: 180,
                    child: hasLocalImage
                        ? Image.file(File(event['local_image_path']), fit: BoxFit.cover)
                        : Image.network(
                            event['image_url'],
                            fit: BoxFit.cover,
                            loadingBuilder: (_, child, progress) => progress == null
                                ? child
                                : Container(
                                    height: 180,
                                    color: const Color(0xFFF4F6FB),
                                    child: const Center(
                                      child: CircularProgressIndicator(color: _navy, strokeWidth: 2),
                                    ),
                                  ),
                            errorBuilder: (_, __, ___) => _imagePlaceholder(),
                          ),
                  ),
                  // Gradient overlay
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.transparent, Colors.black.withOpacity(0.55)],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ),
                  // Date badge on image
                  Positioned(
                    top: 12, left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.95),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 8)],
                      ),
                      child: Column(
                        children: [
                          Text(
                            (event['date'] as String).substring(8, 10),
                            style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18, color: _navy, height: 1),
                          ),
                          Text(
                            _formatMonth(event['date'] as String),
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 10, color: _blue),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Delete button on image
                  Positioned(
                    top: 12, right: 12,
                    child: GestureDetector(
                      onTap: () => _deleteEvent(event['id']),
                      child: Container(
                        width: 36, height: 36,
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.92),
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.15), blurRadius: 8)],
                        ),
                        child: const Icon(Icons.delete_rounded, color: _red, size: 18),
                      ),
                    ),
                  ),
                  // Title on image bottom
                  Positioned(
                    bottom: 14, left: 14, right: 14,
                    child: Text(
                      event['title'] ?? '',
                      style: const TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w800,
                          fontSize: 17, letterSpacing: -0.2,
                          shadows: [Shadow(color: Colors.black54, blurRadius: 8)]),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            )
          else
            // ── No image: top accent strip + date badge ──
            Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(colors: [_navy, _blue]),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.white.withOpacity(0.25)),
                    ),
                    child: Column(
                      children: [
                        Text(
                          (event['date'] as String).substring(8, 10),
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20, color: Colors.white, height: 1),
                        ),
                        Text(
                          _formatMonth(event['date'] as String),
                          style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 10, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      event['title'] ?? '',
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800,
                          fontSize: 16, letterSpacing: -0.2),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  GestureDetector(
                    onTap: () => _deleteEvent(event['id']),
                    child: Container(
                      width: 36, height: 36,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.white.withOpacity(0.2)),
                      ),
                      child: const Icon(Icons.delete_rounded, color: Colors.white70, size: 18),
                    ),
                  ),
                ],
              ),
            ),

          // ── Card Body ──
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Show title below if image exists (already shown on image)
                if (!hasImage && !hasLocalImage) ...[
                  // title already in header above
                ],
                // Time & Venue row
                Row(
                  children: [
                    _metaChip(Icons.access_time_rounded, event['time'] ?? 'TBA', _accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _metaChip(Icons.location_on_rounded, event['venue'] ?? 'TBA', const Color(0xFF7C4DFF)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Container(height: 1, color: const Color(0xFFF0F2F8)),
                const SizedBox(height: 10),
                // Organizer & Dept row
                Row(
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 28, height: 28,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(colors: [_navy, _blue]),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.person_rounded, color: Colors.white, size: 14),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Organizer',
                                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600,
                                        color: Colors.grey)),
                                Text(event['organizer_name'] ?? 'Unassigned',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _navy),
                                    overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 32, color: const Color(0xFFF0F2F8)),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 28, height: 28,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                  colors: [Color(0xFF7C4DFF), Color(0xFF512DA8)]),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.account_balance_rounded,
                                color: Colors.white, size: 14),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Department',
                                    style: TextStyle(fontSize: 9, fontWeight: FontWeight.w600,
                                        color: Colors.grey)),
                                Text(event['department'] ?? 'All',
                                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _navy),
                                    overflow: TextOverflow.ellipsis),
                              ],
                            ),
                          ),
                        ],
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

  Widget _metaChip(IconData icon, String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: color),
          const SizedBox(width: 5),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: color)),
        ],
      ),
    );
  }

  Widget _imagePlaceholder() {
    return Container(
      height: 180,
      color: const Color(0xFFF4F6FB),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.broken_image_rounded, size: 40, color: Colors.grey[300]),
          const SizedBox(height: 8),
          Text('Image unavailable', style: TextStyle(color: Colors.grey[400], fontSize: 12)),
        ],
      ),
    );
  }

  Widget _buildFAB() {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [_navy, _blue]),
        borderRadius: BorderRadius.circular(18),
        boxShadow: [BoxShadow(color: _navy.withOpacity(0.4), blurRadius: 16, offset: const Offset(0, 6))],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () async {
            final result = await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CreateEventScreen()),
            );
            if (result == true) _fetchEvents();
          },
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add_rounded, color: Colors.white, size: 20),
                SizedBox(width: 8),
                Text('New Event',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14)),
              ],
            ),
          ),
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
              boxShadow: [BoxShadow(color: _navy.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 6))],
            ),
            child: const CircularProgressIndicator(color: _navy, strokeWidth: 3, strokeCap: StrokeCap.round),
          ),
          const SizedBox(height: 16),
          Text('Loading events...', style: TextStyle(color: Colors.grey[500], fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              gradient: RadialGradient(
                  colors: [_blue.withOpacity(0.1), _blue.withOpacity(0.03)]),
              shape: BoxShape.circle,
              border: Border.all(color: _blue.withOpacity(0.15), width: 2),
            ),
            child: Icon(Icons.event_busy_rounded, size: 48, color: _blue.withOpacity(0.4)),
          ),
          const SizedBox(height: 16),
          const Text('No events scheduled',
              style: TextStyle(color: _navy, fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('Tap + to create your first event',
              style: TextStyle(color: Colors.grey[400], fontSize: 13)),
        ],
      ),
    );
  }
}