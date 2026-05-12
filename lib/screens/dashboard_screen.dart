import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../app_theme.dart';
import '../models/review_model.dart';
import '../models/user_model.dart';
import '../services/auth_service.dart';
import '../services/hive_boxes.dart';
import '../services/review_service.dart';
import '../widgets/review_tile.dart';
import 'add_edit_review_screen.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  String _greeting() {
    final int h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 18) return 'Good afternoon';
    return 'Good evening';
  }

  Future<void> _openAdd(BuildContext context) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => const AddEditReviewScreen()),
    );
  }

  Future<void> _openEdit(BuildContext context, ReviewModel review) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => AddEditReviewScreen(review: review),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Box<UserModel>>(
      valueListenable: Hive.box<UserModel>(HiveBoxes.users).listenable(),
      builder: (BuildContext context, Box<UserModel> __, ___) {
        return ValueListenableBuilder<Box<ReviewModel>>(
          valueListenable:
              Hive.box<ReviewModel>(HiveBoxes.reviews).listenable(),
          builder: (BuildContext context, Box<ReviewModel> _, __) {
            final UserModel? user = AuthService.getCurrentUser();
            final List<ReviewModel> recent = ReviewService.getRecent(limit: 5);
            final int total = ReviewService.countAll();
            final double avg = ReviewService.getAverageRating();
            final String? topKey = ReviewService.topCategoryKey();
            final AppCategory? topCat =
                topKey == null ? null : AppTheme.categoryByKey(topKey);
            final int withPhotos = ReviewService.getAllReviews()
                .where((ReviewModel r) => r.imagePath != null)
                .length;

            return RefreshIndicator(
              onRefresh: () async {},
              child: ListView(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 88),
                children: <Widget>[
                  _welcomeCard(context, user, total),
                  const SizedBox(height: 12),
                  _statsGrid(total, avg, topCat, withPhotos),
                  const SizedBox(height: 12),
                  _recentSection(context, recent),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _welcomeCard(BuildContext context, UserModel? user, int total) {
    return Card(
      margin: EdgeInsets.zero,
      color: AppTheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    _greeting(),
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    user?.displayName ?? 'You',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    total == 0
                        ? 'No reviews yet — create your first one!'
                        : '$total ${total == 1 ? 'review' : 'reviews'} in your notebook',
                    style: const TextStyle(color: Colors.white, fontSize: 13),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: const BoxDecoration(
                color: Colors.white24,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.restaurant_menu,
                color: Colors.white,
                size: 32,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statsGrid(int total, double avg, AppCategory? topCat, int withPhotos) {
    final List<_StatTile> tiles = <_StatTile>[
      _StatTile(
        icon: Icons.list_alt,
        color: AppTheme.primary,
        label: 'Total reviews',
        value: '$total',
      ),
      _StatTile(
        icon: Icons.star_rounded,
        color: AppTheme.star,
        label: 'Avg rating',
        value: total == 0 ? '—' : avg.toStringAsFixed(1),
      ),
      _StatTile(
        icon: topCat?.icon ?? Icons.category_outlined,
        color: topCat?.color ?? AppTheme.textSecondary,
        label: 'Top category',
        value: topCat?.label ?? '—',
      ),
      _StatTile(
        icon: Icons.photo_library,
        color: const Color(0xFF388E3C),
        label: 'With photos',
        value: '$withPhotos',
      ),
    ];

    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.7,
      children: tiles,
    );
  }

  Widget _recentSection(BuildContext context, List<ReviewModel> recent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
          child: Row(
            children: <Widget>[
              const Text(
                'Recent',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.textPrimary,
                ),
              ),
              const Spacer(),
              if (recent.isNotEmpty)
                const Icon(
                  Icons.history,
                  size: 18,
                  color: AppTheme.textSecondary,
                ),
            ],
          ),
        ),
        if (recent.isEmpty)
          _emptyState(context)
        else
          ...recent.map(
            (ReviewModel r) => Padding(
              padding: const EdgeInsets.only(bottom: 0),
              child: ReviewTile(
                review: r,
                compact: true,
                onTap: () => _openEdit(context, r),
              ),
            ),
          ),
      ],
    );
  }

  Widget _emptyState(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: <Widget>[
            const Icon(
              Icons.fastfood_outlined,
              size: 48,
              color: AppTheme.textSecondary,
            ),
            const SizedBox(height: 12),
            const Text(
              'No reviews yet',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Start by adding your first restaurant',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 12),
            ElevatedButton.icon(
              onPressed: () => _openAdd(context),
              icon: const Icon(Icons.add),
              label: const Text('Add review'),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String label;
  final String value;

  const _StatTile({
    required this.icon,
    required this.color,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: <Widget>[
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppTheme.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
