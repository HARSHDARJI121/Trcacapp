import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/services/event_service.dart';
import 'package:frontend/screens/student/student_dashboard.dart'; // for AppColors

class StudentEventsScreen extends StatefulWidget {
  const StudentEventsScreen({super.key});

  @override
  State<StudentEventsScreen> createState() => _StudentEventsScreenState();
}

class _StudentEventsScreenState extends State<StudentEventsScreen>
    with SingleTickerProviderStateMixin {
  List<dynamic> _events = [];
  bool _isLoading = true;
  final Set<int> _registeredEventIds = {};
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 600));
    _fetchEvents();
  }

  @override
  void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _fetchEvents() async {
    try {
      final events = await EventService.getAllEvents();
      if (mounted) {
        setState(() { _events = events; _isLoading = false; });
        _ctrl.forward();
        // Check registration status for all events
        await _checkRegistrationStatus();
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _checkRegistrationStatus() async {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user == null) return;

    try {
      // Check registration status for each event
      for (final event in _events) {
        try {
          final registrations = await EventService.getRegistrations(event['id']);
          final isRegistered = registrations.any((reg) => reg['user_id'] == user['id']);
          if (isRegistered) {
            _registeredEventIds.add(event['id'] as int);
          }
        } catch (e) {
          // Skip if can't check this event
          continue;
        }
      }
      if (mounted) setState(() {});
    } catch (e) {
      // Registration status check failed, continue without it
    }
  }

  Future<void> _register(int eventId, String eventTitle) async {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user == null) return;

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator(color: AppColors.accent)),
    );

    try {
      final response = await EventService.register({
        'event_id': eventId,
        'user_id': user['id'],
        'name': user['name'],
        'email': user['email'],
        'phone': user['phone_number'] ?? '',
        'department': user['department'] ?? '',
      });
      if (!mounted) return;
      Navigator.pop(context); // close loader

      // Success sheet
      showModalBottomSheet(
        context: context,
        backgroundColor: Colors.transparent,
        isScrollControlled: true,
        builder: (ctx) => _SuccessSheet(
          eventTitle: eventTitle,
          whatsappLink: response['whatsapp_link'] ?? '',
          onClose: () => Navigator.pop(ctx),
        ),
      );
      setState(() => _registeredEventIds.add(eventId));
    } catch (e) {
      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
          backgroundColor: AppColors.danger,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
    }
  }

  static const _eventColors = [
    [Color(0xFF0D0D14), Color(0xFF1e1e3a)],
    [Color(0xFF0a2e1a), Color(0xFF0d3d22)],
    [Color(0xFF2a1a0a), Color(0xFF3d2a0d)],
    [Color(0xFF1a0a2e), Color(0xFF2a0d3d)],
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.paper,
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Container(
              color: Colors.white,
              padding: EdgeInsets.fromLTRB(24, MediaQuery.of(context).padding.top + 16, 24, 20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('Events',
                            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 24,
                                color: AppColors.ink, letterSpacing: -0.5)),
                        const SizedBox(height: 2),
                        Text('${_events.length} upcoming events',
                            style: const TextStyle(fontSize: 13, color: AppColors.muted)),
                      ],
                    ),
                  ),
                  if (!_isLoading)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text('${_registeredEventIds.length} Registered',
                          style: const TextStyle(color: AppColors.accent, fontWeight: FontWeight.w700, fontSize: 12)),
                    ),
                ],
              ),
            ),
          ),

          if (_isLoading)
            const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator(color: AppColors.accent, strokeWidth: 2)),
            )
          else if (_events.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 72, height: 72,
                      decoration: BoxDecoration(color: AppColors.border, shape: BoxShape.circle),
                      child: const Icon(Icons.celebration_rounded, color: AppColors.muted, size: 32),
                    ),
                    const SizedBox(height: 14),
                    const Text('No upcoming events',
                        style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.ink)),
                    const SizedBox(height: 6),
                    const Text('Check back later for new events.',
                        style: TextStyle(fontSize: 13, color: AppColors.muted)),
                  ],
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 80),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (ctx, i) {
                    final event = _events[i];
                    final isRegistered = _registeredEventIds.contains(event['id'] as int);
                    final gradColors = _eventColors[i % _eventColors.length];

                    return FadeTransition(
                      opacity: _ctrl,
                      child: SlideTransition(
                        position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
                            .animate(CurvedAnimation(
                                parent: _ctrl,
                                curve: Interval(i * 0.1 < 0.9 ? i * 0.1 : 0.9, 1, curve: Curves.easeOut))),
                        child: Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _EventCard(
                            event: event,
                            isRegistered: isRegistered,
                            gradColors: gradColors,
                            onRegister: () => _register(event['id'] as int, event['title'] ?? 'Event'),
                          ),
                        ),
                      ),
                    );
                  },
                  childCount: _events.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EventCard extends StatelessWidget {
  final dynamic event;
  final bool isRegistered;
  final List<Color> gradColors;
  final VoidCallback onRegister;
  const _EventCard({required this.event, required this.isRegistered, required this.gradColors, required this.onRegister});

  String _formatDate(String? raw) {
    if (raw == null) return '';
    try { return raw.substring(0, 10); } catch (_) { return raw; }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 16, offset: const Offset(0, 4))],
      ),
      clipBehavior: Clip.hardEdge,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Banner
          Container(
            height: 80,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                  begin: Alignment.topLeft, end: Alignment.bottomRight, colors: gradColors),
            ),
            child: Stack(
              children: [
                // BG decorative circles
                Positioned(
                  top: -20, right: -20,
                  child: Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), shape: BoxShape.circle),
                  ),
                ),
                Positioned(
                  bottom: -30, left: 60,
                  child: Container(
                    width: 80, height: 80,
                    decoration: BoxDecoration(color: Colors.white.withOpacity(0.04), shape: BoxShape.circle),
                  ),
                ),
                // Status badge
                if (isRegistered)
                  Positioned(
                    top: 10, right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                          color: AppColors.success, borderRadius: BorderRadius.circular(20)),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.check_circle_rounded, color: Colors.white, size: 12),
                          SizedBox(width: 4),
                          Text('REGISTERED', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: 0.5)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Body
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.accent.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: const Text('UPCOMING',
                          style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800,
                              color: AppColors.accent, letterSpacing: 1)),
                    ),
                    const Spacer(),
                    const Icon(Icons.bookmark_border_rounded, color: AppColors.muted, size: 18),
                  ],
                ),
                const SizedBox(height: 8),
                Text(event['title'] ?? '',
                    style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17,
                        color: AppColors.ink, letterSpacing: -0.3)),
                const SizedBox(height: 6),
                Text(event['description'] ?? '',
                    style: const TextStyle(fontSize: 13, color: AppColors.muted, height: 1.5),
                    maxLines: 2, overflow: TextOverflow.ellipsis),
                const SizedBox(height: 14),

                // Detail pills
                Wrap(
                  spacing: 8, runSpacing: 6,
                  children: [
                    _DetailPill(icon: Icons.calendar_today_rounded, label: _formatDate(event['date']?.toString())),
                    _DetailPill(icon: Icons.access_time_rounded, label: event['time']?.toString() ?? ''),
                    _DetailPill(icon: Icons.location_on_rounded, label: event['venue']?.toString() ?? ''),
                  ],
                ),
                const SizedBox(height: 16),

                // Register button
                SizedBox(
                  width: double.infinity,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    child: ElevatedButton(
                      onPressed: isRegistered ? null : onRegister,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isRegistered ? AppColors.border : AppColors.ink,
                        disabledBackgroundColor: AppColors.border,
                        foregroundColor: Colors.white,
                        disabledForegroundColor: AppColors.muted,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(isRegistered ? Icons.check_rounded : Icons.arrow_forward_rounded, size: 16),
                          const SizedBox(width: 8),
                          Text(isRegistered ? 'Registered' : 'Register Now',
                              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14, letterSpacing: 0.3)),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailPill extends StatelessWidget {
  final IconData icon; final String label;
  const _DetailPill({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(color: AppColors.paper, borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.border)),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: AppColors.muted),
        const SizedBox(width: 5),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted, fontWeight: FontWeight.w500)),
      ],
    ),
  );
}

// ─────────────────── Success Bottom Sheet ───────────────────
class _SuccessSheet extends StatelessWidget {
  final String eventTitle, whatsappLink;
  final VoidCallback onClose;
  const _SuccessSheet({required this.eventTitle, required this.whatsappLink, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72, height: 72,
            decoration: BoxDecoration(color: AppColors.success.withOpacity(0.1), shape: BoxShape.circle),
            child: const Icon(Icons.check_circle_rounded, color: AppColors.success, size: 36),
          ),
          const SizedBox(height: 16),
          const Text('Registered!',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22, color: AppColors.ink)),
          const SizedBox(height: 6),
          Text('You\'re signed up for $eventTitle',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: AppColors.muted)),
          const SizedBox(height: 20),
          if (whatsappLink.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF25D366).withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFF25D366).withOpacity(0.2)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.chat_rounded, color: Color(0xFF25D366), size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('WhatsApp Group',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: AppColors.ink)),
                        const SizedBox(height: 2),
                        SelectableText(whatsappLink,
                            style: const TextStyle(color: Color(0xFF25D366), fontSize: 12)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: onClose,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.ink,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                padding: const EdgeInsets.symmetric(vertical: 14),
                elevation: 0,
              ),
              child: const Text('Done', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
            ),
          ),
        ],
      ),
    );
  }
}