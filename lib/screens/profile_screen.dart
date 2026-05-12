import 'dart:io';

import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

import '../app_theme.dart';
import '../models/review_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/hive_boxes.dart';
import '../services/review_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();

  Future<String?> _persistImage(XFile picked) async {
    final Directory dir = await getApplicationDocumentsDirectory();
    final String avatarsDir = '${dir.path}/avatars';
    await Directory(avatarsDir).create(recursive: true);
    final String filename =
        'avatar_${DateTime.now().millisecondsSinceEpoch}${_extOf(picked.path)}';
    final String dest = '$avatarsDir/$filename';
    await File(picked.path).copy(dest);
    return dest;
  }

  String _extOf(String path) {
    final int dot = path.lastIndexOf('.');
    if (dot == -1) return '.jpg';
    return path.substring(dot);
  }

  Future<void> _pickAvatar() async {
    final _AvatarAction? action = await showModalBottomSheet<_AvatarAction>(
      context: context,
      builder: (BuildContext ctx) {
        final bool hasAvatar =
            AuthService.getCurrentUser()?.avatarPath != null;
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Take photo'),
                onTap: () => Navigator.of(ctx).pop(_AvatarAction.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from gallery'),
                onTap: () => Navigator.of(ctx).pop(_AvatarAction.gallery),
              ),
              if (hasAvatar)
                ListTile(
                  leading: const Icon(
                    Icons.delete_outline,
                    color: AppTheme.error,
                  ),
                  title: const Text(
                    'Remove avatar',
                    style: TextStyle(color: AppTheme.error),
                  ),
                  onTap: () => Navigator.of(ctx).pop(_AvatarAction.delete),
                ),
            ],
          ),
        );
      },
    );

    if (action == null || !mounted) return;

    if (action == _AvatarAction.delete) {
      final UserModel? user = AuthService.getCurrentUser();
      if (user != null) {
        user.avatarPath = null;
        user.save();
      }
      return;
    }

    final ImageSource source = action == _AvatarAction.camera
        ? ImageSource.camera
        : ImageSource.gallery;

    if (source == ImageSource.camera) {
      final PermissionStatus status = await Permission.camera.request();
      if (!status.isGranted) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Camera permission required'),
            backgroundColor: AppTheme.error,
          ),
        );
        return;
      }
    }

    final XFile? picked = await _picker.pickImage(
      source: source,
      maxWidth: 800,
      imageQuality: 85,
    );
    if (picked == null || !mounted) return;

    final String? saved = await _persistImage(picked);
    if (saved == null || !mounted) return;
    AuthService.updateProfile(avatarPath: saved);
  }

  Future<void> _editName(UserModel user) async {
    final TextEditingController ctrl =
        TextEditingController(text: user.displayName);
    final String? newName = await showDialog<String>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          title: const Text('Change display name'),
          content: TextField(
            controller: ctrl,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: const InputDecoration(labelText: 'Full name'),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );

    if (newName == null || newName.isEmpty || newName == user.displayName) return;
    AuthService.updateProfile(displayName: newName);
    setState(() {});
  }

  Future<void> _changePassword() async {
    final TextEditingController oldCtrl = TextEditingController();
    final TextEditingController newCtrl = TextEditingController();
    final TextEditingController confirmCtrl = TextEditingController();
    final GlobalKey<FormState> formKey = GlobalKey<FormState>();

    final bool? saved = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          title: const Text('Change password'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TextFormField(
                  controller: oldCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Current password'),
                  validator: (String? v) =>
                      (v == null || v.isEmpty) ? 'Enter current password' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: newCtrl,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'New password'),
                  validator: (String? v) {
                    if (v == null || v.length < 6) return 'Min 6 characters';
                    return null;
                  },
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: confirmCtrl,
                  obscureText: true,
                  decoration:
                      const InputDecoration(labelText: 'Confirm new password'),
                  validator: (String? v) =>
                      v != newCtrl.text ? "Doesn't match" : null,
                ),
              ],
            ),
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () {
                if (!formKey.currentState!.validate()) return;
                final bool ok = AuthService.changePassword(
                  oldCtrl.text,
                  newCtrl.text,
                );
                Navigator.of(ctx).pop(ok);
              },
              child: const Text('Change'),
            ),
          ],
        );
      },
    );

    if (saved == null || !mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(saved ? 'Password changed' : 'Current password is wrong'),
        backgroundColor: saved ? AppTheme.primary : AppTheme.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Box<UserModel>>(
      valueListenable: Hive.box<UserModel>(HiveBoxes.users).listenable(),
      builder: (BuildContext context, Box<UserModel> _, __) {
        final UserModel? user = AuthService.getCurrentUser();
        if (user == null) {
          return const Center(child: Text('Not signed in'));
        }

        return ValueListenableBuilder<Box<ReviewModel>>(
          valueListenable:
              Hive.box<ReviewModel>(HiveBoxes.reviews).listenable(),
          builder: (BuildContext context, Box<ReviewModel> __, ___) {
            final int total = ReviewService.countAll();
            final double avg = ReviewService.getAverageRating();
            final String? topKey = ReviewService.topCategoryKey();
            final AppCategory? topCat =
                topKey == null ? null : AppTheme.categoryByKey(topKey);
            final int withPhotos = ReviewService.getAllReviews()
                .where((ReviewModel r) => r.imagePath != null)
                .length;
            final String memberSince =
                DateFormat('MMM yyyy').format(user.createdAt);

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
              children: <Widget>[
                _buildHeader(user, memberSince),
                const SizedBox(height: 24),
                _statsSection(total, avg, topCat, withPhotos),
                const SizedBox(height: 24),
                _actionsSection(),
              ],
            );
          },
        );
      },
    );
  }

  Widget _buildHeader(UserModel user, String memberSince) {
    final String? avatarPath = user.avatarPath;
    return Column(
      children: <Widget>[
        Stack(
          children: <Widget>[
            CircleAvatar(
              radius: 52,
              backgroundColor: AppTheme.primary.withValues(alpha: 0.15),
              backgroundImage:
                  avatarPath != null ? FileImage(File(avatarPath)) : null,
              child: avatarPath == null
                  ? const Icon(
                      Icons.person,
                      size: 56,
                      color: AppTheme.primary,
                    )
                  : null,
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Material(
                color: AppTheme.primary,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: _pickAvatar,
                  child: const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(
                      Icons.camera_alt,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        InkWell(
          onTap: () => _editName(user),
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  user.displayName,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: AppTheme.textPrimary,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.edit,
                  size: 16,
                  color: AppTheme.textSecondary,
                ),
              ],
            ),
          ),
        ),
        Text(
          user.email,
          style: const TextStyle(color: AppTheme.textSecondary),
        ),
        const SizedBox(height: 4),
        Text(
          'Member since $memberSince',
          style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
        ),
      ],
    );
  }

  Widget _statsSection(
    int total,
    double avg,
    AppCategory? topCat,
    int withPhotos,
  ) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        child: Row(
          children: <Widget>[
            _statCol(value: '$total', label: 'Reviews'),
            _divider(),
            _statCol(
              value: total == 0 ? '—' : avg.toStringAsFixed(1),
              label: 'Avg rating',
            ),
            _divider(),
            _statCol(value: '$withPhotos', label: 'With photos'),
            _divider(),
            _statCol(value: topCat?.label ?? '—', label: 'Top category'),
          ],
        ),
      ),
    );
  }

  Widget _statCol({required String value, required String label}) {
    return Expanded(
      child: Column(
        children: <Widget>[
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.textPrimary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _divider() {
    return Container(width: 1, height: 32, color: const Color(0xFFEEEEEE));
  }

  Widget _actionsSection() {
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: <Widget>[
          ListTile(
            leading: const Icon(Icons.lock_outline),
            title: const Text('Change password'),
            trailing: const Icon(Icons.chevron_right),
            onTap: _changePassword,
          ),
        ],
      ),
    );
  }
}

enum _AvatarAction { camera, gallery, delete }
