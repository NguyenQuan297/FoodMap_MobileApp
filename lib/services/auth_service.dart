import 'package:hive/hive.dart';
import '../models/user_model.dart';
import 'hive_boxes.dart';

class AuthResult {
  final bool ok;
  final String? error;
  final UserModel? user;

  const AuthResult.success(this.user) : ok = true, error = null;
  const AuthResult.failure(this.error) : ok = false, user = null;
}

class AuthService {
  AuthService._();

  static Box<UserModel> get _users => Hive.box<UserModel>(HiveBoxes.users);
  static Box get _session => Hive.box(HiveBoxes.session);

  static final RegExp _emailRe = RegExp(r'^[\w\.\-]+@[\w\-]+(\.[\w\-]+)+$');

  static AuthResult login(String email, String password) {
    final String e = email.trim().toLowerCase();
    if (e.isEmpty || password.isEmpty) {
      return const AuthResult.failure('Please enter email and password');
    }
    if (!_emailRe.hasMatch(e)) {
      return const AuthResult.failure('Invalid email');
    }

    final UserModel? user = _users.get(e);
    if (user == null) {
      return const AuthResult.failure('Account does not exist');
    }
    if (user.password != password) {
      return const AuthResult.failure('Wrong password');
    }

    _session.put(HiveBoxes.sessionKeyEmail, e);
    return AuthResult.success(user);
  }

  static AuthResult register(String email, String password, String displayName) {
    final String e = email.trim().toLowerCase();
    final String name = displayName.trim();

    if (e.isEmpty || password.isEmpty || name.isEmpty) {
      return const AuthResult.failure('Please fill in all fields');
    }
    if (!_emailRe.hasMatch(e)) {
      return const AuthResult.failure('Invalid email');
    }
    if (password.length < 6) {
      return const AuthResult.failure('Password must be at least 6 characters');
    }
    if (_users.containsKey(e)) {
      return const AuthResult.failure('Email already registered');
    }

    final UserModel user = UserModel(
      email: e,
      password: password,
      displayName: name,
      createdAt: DateTime.now(),
    );
    _users.put(e, user);
    return AuthResult.success(user);
  }

  static void logout() {
    _session.delete(HiveBoxes.sessionKeyEmail);
  }

  static UserModel? getCurrentUser() {
    final String? email = _session.get(HiveBoxes.sessionKeyEmail) as String?;
    if (email == null) return null;
    return _users.get(email);
  }

  static bool isLoggedIn() {
    return _session.containsKey(HiveBoxes.sessionKeyEmail);
  }

  static bool updateProfile({String? displayName, String? avatarPath}) {
    final UserModel? user = getCurrentUser();
    if (user == null) return false;
    if (displayName != null && displayName.trim().isNotEmpty) {
      user.displayName = displayName.trim();
    }
    if (avatarPath != null) {
      user.avatarPath = avatarPath;
    }
    user.save();
    return true;
  }

  static bool changePassword(String oldPassword, String newPassword) {
    final UserModel? user = getCurrentUser();
    if (user == null) return false;
    if (user.password != oldPassword) return false;
    if (newPassword.length < 6) return false;
    user.password = newPassword;
    user.save();
    return true;
  }
}
