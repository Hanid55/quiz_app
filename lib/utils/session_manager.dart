import '../database/database_helper.dart';
import '../models/user_model.dart';

class SessionManager {
  static UserModel? _currentUser;

  static Future<void> saveSession(UserModel user) async {
    _currentUser = user;
    // Also persist in DB as active session
    await DatabaseHelper().setActiveSession(user.id!);
  }

  static Future<Map<String, dynamic>?> getSession() async {
    if (_currentUser != null) {
      return {
        'id': _currentUser!.id,
        'name': _currentUser!.name,
        'username': _currentUser!.username,
        'role': _currentUser!.role,
      };
    }
    // Try loading from DB
    final user = await DatabaseHelper().getActiveSession();
    if (user != null) {
      _currentUser = user;
      return {
        'id': user.id,
        'name': user.name,
        'username': user.username,
        'role': user.role,
      };
    }
    return null;
  }

  static Future<void> clearSession() async {
    _currentUser = null;
    await DatabaseHelper().clearActiveSession();
  }

  static Future<bool> isLoggedIn() async {
    return await getSession() != null;
  }
}