import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:frontend/services/api_service.dart';
import 'dart:convert';

class AuthProvider with ChangeNotifier {
  bool _isAuthenticated = false;
  String? _role;
  Map<String, dynamic>? _user;

  bool get isAuthenticated => _isAuthenticated;
  String? get role => _role;
  Map<String, dynamic>? get user => _user;

  Future<void> login(String email, String password) async {
    try {
      final response = await ApiService.post('/auth/login', {
        'email': email,
        'password': password,
      });

      final token = response['token'];
      _user = response['user'];
      _role = _user?['role'];
      _isAuthenticated = true;

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('token', token);
      await prefs.setString('user', jsonEncode(_user));

      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  Future<void> signup(Map<String, dynamic> data) async {
    try {
      await ApiService.post('/auth/signup', data);
    } catch (e) {
      rethrow;
    }
  }

  Future<void> logout() async {
    _isAuthenticated = false;
    _role = null;
    _user = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    notifyListeners();
  }

  Future<void> setUser(Map<String, dynamic> userData) async {
    _user = userData;
    _role = _user?['role'];
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('user', jsonEncode(_user));
    notifyListeners();
  }

  Future<bool> tryAutoLogin() async {
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey('token')) return false;

    final userData = jsonDecode(prefs.getString('user') ?? '{}');
    _user = userData;
    _role = _user?['role'];
    _isAuthenticated = true;
    notifyListeners();
    return true;
  }
}
