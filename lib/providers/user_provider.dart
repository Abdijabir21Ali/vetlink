import 'package:flutter/material.dart';

import '../services/auth_service.dart';

class UserProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  String? _role;
  String? _fullName;
  String? _email;
  String? _phone;
  bool _isLoading = false;

  String? get role => _role;
  String? get fullName => _fullName;
  String? get email => _email;
  String? get phone => _phone;
  bool get isLoading => _isLoading;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<Map<String, dynamic>> login(String email, String password) async {
    _setLoading(true);
    final result = await _authService.login(email: email, password: password);
    if (result['success']) {
      _role = result['role'];
      await loadUserData();
    }
    _setLoading(false);
    return result;
  }

  Future<Map<String, dynamic>> register({
    required String fullName,
    required String email,
    required String phone,
    required String password,
    required String role,
  }) async {
    _setLoading(true);
    final result = await _authService.register(
      fullName: fullName,
      email: email,
      phone: phone,
      password: password,
      role: role,
    );
    _setLoading(false);
    return result;
  }

  Future<void> loadUserData() async {
    final data = await _authService.getUserData();
    if (data != null) {
      _role = data['role'];
      _fullName = data['fullName'];
      _email = data['email'];
      _phone = data['phone'];
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _setLoading(true);
    await _authService.logout();
    _role = null;
    _fullName = null;
    _email = null;
    _phone = null;
    _setLoading(false);
    notifyListeners();
  }
}
