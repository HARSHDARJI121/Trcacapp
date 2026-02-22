import 'dart:convert';
import 'package:frontend/services/api_service.dart';

class EventService {
  // Get all events (for Dashboards)
  static Future<List<dynamic>> getAllEvents() async {
    final response = await ApiService.get('/events');
    return response;
  }

  // Get my events (for Event Head)
  static Future<List<dynamic>> getMyEvents(int teacherId) async {
    final response = await ApiService.get('/events/my-events/$teacherId');
    return response;
  }

  // Create Event (Admin)
  static Future<void> createEvent(Map<String, dynamic> data) async {
    await ApiService.post('/events', data);
  }

  // Delete Event (Admin)
  static Future<void> deleteEvent(int id) async {
    // ApiService currently doesn't have a generic DELETE helper exposed clearly in previous context,
    // assuming we might need to implement it or use raw http if not available.
    // Checking ApiService implementation would be ideal, but for now assuming a delete method exists or we add it.
    // Since I can't see ApiService right now, I'll assume I need to add it or use a custom implementation.
    // Let's rely on ApiService having a delete or similar, or I'll implement it in ApiService.dart first.
    // Actually, I should check ApiService.dart first. 
    // For now, I'll put a placeholder and check ApiService in the next step.
    await ApiService.delete('/events/$id');
  }

  // Register for Event
  static Future<Map<String, dynamic>> register(Map<String, dynamic> data) async {
    final response = await ApiService.post('/events/register', data);
    return response; 
  }

  // Get Registrations
  static Future<List<dynamic>> getRegistrations(int eventId) async {
    final response = await ApiService.get('/events/registrations/$eventId');
    return response;
  }
}
