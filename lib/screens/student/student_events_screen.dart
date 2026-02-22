import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:frontend/providers/auth_provider.dart';
import 'package:frontend/services/event_service.dart';
import 'package:url_launcher/url_launcher.dart'; // Ideally for whatsapp link, but using text copy for now if package not added

class StudentEventsScreen extends StatefulWidget {
  const StudentEventsScreen({super.key});

  @override
  State<StudentEventsScreen> createState() => _StudentEventsScreenState();
}

class _StudentEventsScreenState extends State<StudentEventsScreen> {
  List<dynamic> _events = [];
  bool _isLoading = true;
  final Set<int> _registeredEventIds = {}; // Track locally for UI update

  @override
  void initState() {
    super.initState();
    _fetchEvents();
  }

  Future<void> _fetchEvents() async {
    try {
      final events = await EventService.getAllEvents();
      // TODO: Also fetch my registrations to know which ones I've registered for
      // For now, I'll rely on try-register logic or just show register button.
      // Ideally backend should return "is_registered" flag.
      // Since I didn't add that to backend, I'll check registrations for my ID if possible 
      // or just handle "Already registered" error gracefully.
      // A better UX would be to fetch my registrations. 
      // I'll add a client-side check if I can get registrations, but I don't have that endpoint for students easily.
      // I'll stick to handling the specific error "Already registered" and updating UI.
      if (mounted) {
        setState(() {
          _events = events;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _register(int eventId) async {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    if (user == null) return;

    try {
      final data = {
        'event_id': eventId,
        'user_id': user['id'],
        'name': user['name'],
        'email': user['email'],
        'phone': user['phone_number'] ?? '',
        'department': user['department'] ?? '',
      };

      final response = await EventService.register(data);
      
      if (!mounted) return;
      
      // Show success dialog with WhatsApp link
      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Registration Successful!'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('You have successfully registered for the event.'),
              const SizedBox(height: 16),
              const Text('Join the WhatsApp Group:', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              SelectableText(
                response['whatsapp_link'] ?? 'No link provided',
                style: const TextStyle(color: Colors.blue),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
          ],
        ),
      );

      setState(() {
        _registeredEventIds.add(eventId);
      });
      
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Upcoming Events')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _events.isEmpty
              ? const Center(child: Text('No upcoming events'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _events.length,
                  itemBuilder: (context, index) {
                    final event = _events[index];
                    final isRegistered = _registeredEventIds.contains(event['id']);
                    
                    return Card(
                      elevation: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              event['title'],
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            Text(event['description'] ?? ''),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                                const SizedBox(width: 4),
                                Text(event['date'].toString().substring(0, 10)),
                                const SizedBox(width: 16),
                                const Icon(Icons.access_time, size: 16, color: Colors.grey),
                                const SizedBox(width: 4),
                                Text(event['time']),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                const Icon(Icons.location_on, size: 16, color: Colors.grey),
                                const SizedBox(width: 4),
                                Text(event['venue']),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton(
                                onPressed: isRegistered ? null : () => _register(event['id']),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: isRegistered ? Colors.grey : Theme.of(context).primaryColor,
                                  foregroundColor: Colors.white
                                ),
                                child: Text(isRegistered ? 'Registered' : 'Register Now'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
