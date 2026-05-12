import 'dart:io';

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../app_theme.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/hive_boxes.dart';
import 'about_screen.dart';
import 'add_edit_review_screen.dart';
import 'dashboard_screen.dart';
import 'login_screen.dart';
import 'profile_screen.dart';
import 'reviews_screen.dart';
import 'settings_screen.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _currentIndex = 0;

  static const List<String> _titles = <String>['Dashboard', 'Reviews', 'Profile'];

  static const List<Widget> _pages = <Widget>[
    DashboardScreen(),
    ReviewsScreen(),
    ProfileScreen(),
  ];

  void _selectTab(int index) {
    setState(() => _currentIndex = index);
  }

  Future<void> _openAddReview() async {
    final bool? result = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const AddEditReviewScreen()),
    );
    if (result == true && mounted) {
      setState(() {});
    }
  }

  Future<void> _confirmLogout() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          title: const Text('Sign out'),
          content: const Text('Are you sure you want to sign out of FoodMap?'),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: TextButton.styleFrom(foregroundColor: AppTheme.error),
              child: const Text('Sign out'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    AuthService.logout();
    if (!mounted) return;
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute<void>(builder: (_) => const LoginScreen()),
      (Route<dynamic> route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool showFab = _currentIndex != 2;

    return ValueListenableBuilder<Box<UserModel>>(
      valueListenable: Hive.box<UserModel>(HiveBoxes.users).listenable(),
      builder: (BuildContext context, Box<UserModel> _, __) {
        final UserModel? user = AuthService.getCurrentUser();
        return _buildScaffold(user, showFab);
      },
    );
  }

  Widget _buildScaffold(UserModel? user, bool showFab) {
    return Scaffold(
      appBar: AppBar(title: Text(_titles[_currentIndex])),
      drawer: _buildDrawer(user),
      body: IndexedStack(index: _currentIndex, children: _pages),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _selectTab,
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Dashboard',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.list_alt_outlined),
            activeIcon: Icon(Icons.list_alt),
            label: 'Reviews',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.person_outline),
            activeIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
      floatingActionButton: showFab
          ? FloatingActionButton.extended(
              onPressed: _openAddReview,
              icon: const Icon(Icons.add),
              label: const Text('Add'),
            )
          : null,
    );
  }

  Widget _buildDrawer(UserModel? user) {
    final String name = user?.displayName ?? 'Guest';
    final String email = user?.email ?? '';
    final String? avatarPath = user?.avatarPath;

    return Drawer(
      child: SafeArea(
        child: Column(
          children: <Widget>[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
              color: AppTheme.primary,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  CircleAvatar(
                    radius: 32,
                    backgroundColor: Colors.white24,
                    backgroundImage:
                        avatarPath != null ? FileImage(File(avatarPath)) : null,
                    child: avatarPath == null
                        ? const Icon(Icons.person, size: 36, color: Colors.white)
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    name,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (email.isNotEmpty)
                    Text(
                      email,
                      style: const TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                ],
              ),
            ),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: <Widget>[
                  _drawerTile(
                    icon: Icons.dashboard_outlined,
                    label: 'Dashboard',
                    selected: _currentIndex == 0,
                    onTap: () {
                      Navigator.of(context).pop();
                      _selectTab(0);
                    },
                  ),
                  _drawerTile(
                    icon: Icons.list_alt_outlined,
                    label: 'Reviews',
                    selected: _currentIndex == 1,
                    onTap: () {
                      Navigator.of(context).pop();
                      _selectTab(1);
                    },
                  ),
                  _drawerTile(
                    icon: Icons.person_outline,
                    label: 'Profile',
                    selected: _currentIndex == 2,
                    onTap: () {
                      Navigator.of(context).pop();
                      _selectTab(2);
                    },
                  ),
                  const Divider(),
                  _drawerTile(
                    icon: Icons.settings_outlined,
                    label: 'Settings',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const SettingsScreen(),
                        ),
                      );
                    },
                  ),
                  _drawerTile(
                    icon: Icons.info_outline,
                    label: 'About',
                    onTap: () {
                      Navigator.of(context).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const AboutScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(),
                  _drawerTile(
                    icon: Icons.logout,
                    label: 'Sign out',
                    color: AppTheme.error,
                    onTap: () {
                      Navigator.of(context).pop();
                      _confirmLogout();
                    },
                  ),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'FoodMap v1.0.0',
                style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerTile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    bool selected = false,
    Color? color,
  }) {
    return ListTile(
      leading: Icon(icon, color: color ?? (selected ? AppTheme.primary : null)),
      title: Text(
        label,
        style: TextStyle(
          color: color ?? (selected ? AppTheme.primary : AppTheme.textPrimary),
          fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
        ),
      ),
      selected: selected,
      onTap: onTap,
    );
  }
}
