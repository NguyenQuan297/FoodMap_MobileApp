import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

import '../app_theme.dart';
import '../models/review_model.dart';
import '../services/auth_service.dart';
import '../services/hive_boxes.dart';
import '../services/review_service.dart';
import '../services/settings_service.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _pickThemeMode(BuildContext context) async {
    final ThemeMode current = SettingsService.getThemeMode();
    final ThemeMode? picked = await showDialog<ThemeMode>(
      context: context,
      builder: (BuildContext ctx) {
        return SimpleDialog(
          title: const Text('Theme'),
          children: <Widget>[
            _themeOption(ctx, ThemeMode.light, current, 'Light', Icons.light_mode),
            _themeOption(ctx, ThemeMode.dark, current, 'Dark', Icons.dark_mode),
            _themeOption(
              ctx,
              ThemeMode.system,
              current,
              'Follow system',
              Icons.brightness_auto,
            ),
          ],
        );
      },
    );

    if (picked != null && picked != current) {
      await SettingsService.setThemeMode(picked);
    }
  }

  Widget _themeOption(
    BuildContext ctx,
    ThemeMode mode,
    ThemeMode current,
    String label,
    IconData icon,
  ) {
    final bool selected = mode == current;
    return SimpleDialogOption(
      onPressed: () => Navigator.of(ctx).pop(mode),
      child: Row(
        children: <Widget>[
          Icon(icon, color: selected ? AppTheme.primary : null),
          const SizedBox(width: 12),
          Text(
            label,
            style: TextStyle(
              fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
              color: selected ? AppTheme.primary : null,
            ),
          ),
          if (selected) ...<Widget>[
            const Spacer(),
            const Icon(Icons.check, color: AppTheme.primary, size: 18),
          ],
        ],
      ),
    );
  }

  String _themeLabel() {
    switch (SettingsService.getThemeMode()) {
      case ThemeMode.dark:
        return 'Dark';
      case ThemeMode.system:
        return 'Follow system';
      case ThemeMode.light:
        return 'Light';
    }
  }

  Future<void> _exportData(BuildContext context) async {
    final List<ReviewModel> reviews = ReviewService.getAllReviews();
    final List<Map<String, dynamic>> jsonList = reviews.map((ReviewModel r) {
      return <String, dynamic>{
        'id': r.id,
        'title': r.title,
        'restaurant': r.restaurant,
        'rating': r.rating,
        'description': r.description,
        'category': r.category,
        'address': r.address,
        'imagePath': r.imagePath,
        'createdAt': r.createdAt.toIso8601String(),
        'updatedAt': r.updatedAt.toIso8601String(),
      };
    }).toList();

    final String pretty =
        const JsonEncoder.withIndent('  ').convert(<String, dynamic>{
      'exportedAt': DateTime.now().toIso8601String(),
      'user': AuthService.getCurrentUser()?.email,
      'count': reviews.length,
      'reviews': jsonList,
    });

    if (!context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          title: Text('Export data (${reviews.length} reviews)'),
          content: SizedBox(
            width: double.maxFinite,
            child: SingleChildScrollView(
              child: SelectableText(
                pretty,
                style: const TextStyle(fontFamily: 'monospace', fontSize: 12),
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Close'),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: pretty));
                if (!ctx.mounted) return;
                Navigator.of(ctx).pop();
                ScaffoldMessenger.of(ctx).showSnackBar(
                  const SnackBar(
                    content: Text('Copied to clipboard'),
                    backgroundColor: AppTheme.primary,
                  ),
                );
              },
              icon: const Icon(Icons.copy),
              label: const Text('Copy'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final int total = ReviewService.countAll();
    if (total == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No reviews to delete')),
      );
      return;
    }

    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          title: const Text('Clear all reviews?'),
          content: Text(
            'This will permanently delete $total ${total == 1 ? 'review' : 'reviews'}. This action cannot be undone.',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: TextButton.styleFrom(foregroundColor: AppTheme.error),
              child: const Text('Clear all'),
            ),
          ],
        );
      },
    );

    if (ok != true || !context.mounted) return;
    final int deleted = ReviewService.clearAll();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Deleted $deleted ${deleted == 1 ? 'review' : 'reviews'}'),
        backgroundColor: AppTheme.primary,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ValueListenableBuilder<Box<dynamic>>(
        valueListenable: Hive.box(HiveBoxes.settings).listenable(),
        builder: (BuildContext context, Box<dynamic> _, __) {
          return ListView(
            padding: const EdgeInsets.symmetric(vertical: 8),
            children: <Widget>[
              _sectionTitle('Appearance'),
              ListTile(
                leading: const Icon(Icons.palette_outlined),
                title: const Text('Theme'),
                subtitle: Text(_themeLabel()),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _pickThemeMode(context),
              ),
              const Divider(height: 1),

              _sectionTitle('Preferences'),
              SwitchListTile(
                secondary: const Icon(Icons.notifications_outlined),
                title: const Text('Notifications'),
                subtitle: const Text(
                  'Review reminders (not active in this build)',
                ),
                value: SettingsService.getNotifications(),
                onChanged: (bool v) => SettingsService.setNotifications(v),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.save_alt),
                title: const Text('Auto-save photos to device'),
                subtitle: const Text(
                  'Copy photos to phone gallery (not active)',
                ),
                value: SettingsService.getAutoSavePhotos(),
                onChanged: (bool v) => SettingsService.setAutoSavePhotos(v),
              ),
              const Divider(height: 1),

              _sectionTitle('Data'),
              ListTile(
                leading: const Icon(Icons.upload_file_outlined),
                title: const Text('Export data'),
                subtitle: const Text('Export reviews as JSON'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => _exportData(context),
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_forever_outlined,
                  color: AppTheme.error,
                ),
                title: const Text(
                  'Clear all data',
                  style: TextStyle(color: AppTheme.error),
                ),
                subtitle: const Text('Permanently delete every review'),
                onTap: () => _confirmClearAll(context),
              ),
              const Divider(height: 1),

              _sectionTitle('Account'),
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Email'),
                subtitle: Text(
                  AuthService.getCurrentUser()?.email ?? '—',
                ),
              ),
              ListTile(
                leading: const Icon(Icons.calendar_today_outlined),
                title: const Text('Member since'),
                subtitle: Text(
                  AuthService.getCurrentUser() == null
                      ? '—'
                      : DateFormat('dd MMM yyyy')
                          .format(AuthService.getCurrentUser()!.createdAt),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _sectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Text(
        text.toUpperCase(),
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: AppTheme.primary,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
