import 'package:flutter/material.dart';

import '../app_theme.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const String _version = '1.0.0';

  static const List<_FeatureItem> _features = <_FeatureItem>[
    _FeatureItem(Icons.add_a_photo, 'Create reviews with camera or gallery photos'),
    _FeatureItem(Icons.star_rounded, '5-star ratings + 8 food categories'),
    _FeatureItem(Icons.list_alt, 'List + filter by date, category, keyword'),
    _FeatureItem(Icons.dashboard, 'Stats overview dashboard'),
    _FeatureItem(Icons.cloud_off, 'Fully offline — no server needed'),
    _FeatureItem(Icons.person, 'Local sign-in / sign-up'),
  ];

  static const List<_TechItem> _tech = <_TechItem>[
    _TechItem('Flutter', 'Cross-platform UI framework'),
    _TechItem('Hive', 'Local NoSQL database (binary file storage)'),
    _TechItem('image_picker', 'Camera and gallery picker'),
    _TechItem('permission_handler', 'Runtime permission management'),
    _TechItem('path_provider', 'Access to app documents folder'),
    _TechItem('uuid', 'Generates unique IDs for each review'),
    _TechItem('intl', 'Date and time formatting'),
  ];

  static const List<_PermItem> _permissions = <_PermItem>[
    _PermItem(
      Icons.camera_alt,
      'Camera',
      'Take photos of food and avatar',
    ),
    _PermItem(
      Icons.photo_library,
      'Photo gallery',
      'Pick existing photos from your phone',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 24, 16, 32),
        children: <Widget>[
          _buildHeader(),
          const SizedBox(height: 28),
          _section('Features', _features.map((_FeatureItem f) {
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(f.icon, color: AppTheme.primary, size: 22),
              title: Text(
                f.label,
                style: const TextStyle(fontSize: 14),
              ),
            );
          }).toList()),
          const SizedBox(height: 16),
          _section('Tech stack', _tech.map((_TechItem t) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    margin: const EdgeInsets.only(top: 2),
                    decoration: BoxDecoration(
                      color: AppTheme.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      t.name,
                      style: const TextStyle(
                        color: AppTheme.primary,
                        fontWeight: FontWeight.w600,
                        fontSize: 12,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(
                        t.description,
                        style: const TextStyle(
                          fontSize: 13,
                          color: AppTheme.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList()),
          const SizedBox(height: 16),
          _section('Permissions', _permissions.map((_PermItem p) {
            return ListTile(
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: Icon(p.icon, color: AppTheme.textSecondary),
              title: Text(p.title),
              subtitle: Text(p.description),
            );
          }).toList()),
          const SizedBox(height: 24),
          const Center(
            child: Text(
              'Made with ❤ using Flutter',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Column(
      children: <Widget>[
        Container(
          height: 96,
          width: 96,
          decoration: const BoxDecoration(
            color: AppTheme.primary,
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.restaurant_menu,
            size: 56,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'FoodMap',
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: AppTheme.primary,
            letterSpacing: -0.5,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Version $_version',
          style: TextStyle(color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 12),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            'A personal food review notebook — capture, rate, and save reviews permanently on your device.',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.textSecondary, fontSize: 14),
          ),
        ),
      ],
    );
  }

  Widget _section(String title, List<Widget> children) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text(
                title,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
            ),
            ...children,
          ],
        ),
      ),
    );
  }
}

class _FeatureItem {
  final IconData icon;
  final String label;
  const _FeatureItem(this.icon, this.label);
}

class _TechItem {
  final String name;
  final String description;
  const _TechItem(this.name, this.description);
}

class _PermItem {
  final IconData icon;
  final String title;
  final String description;
  const _PermItem(this.icon, this.title, this.description);
}
