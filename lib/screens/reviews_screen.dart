import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';

import '../app_theme.dart';
import '../models/review_model.dart';
import '../services/hive_boxes.dart';
import '../services/review_service.dart';
import '../widgets/review_map.dart';
import '../widgets/review_tile.dart';
import 'add_edit_review_screen.dart';

class ReviewsScreen extends StatefulWidget {
  const ReviewsScreen({super.key});

  @override
  State<ReviewsScreen> createState() => _ReviewsScreenState();
}

class _ReviewsScreenState extends State<ReviewsScreen> {
  String? _selectedCategory;
  DateTimeRange? _dateRange;
  String _searchText = '';
  bool _mapView = false;
  final TextEditingController _searchCtrl = TextEditingController();

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange() async {
    final DateTime now = DateTime.now();
    final DateTimeRange? picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      initialDateRange: _dateRange,
      builder: (BuildContext ctx, Widget? child) {
        return Theme(
          data: Theme.of(ctx).copyWith(
            colorScheme: Theme.of(ctx).colorScheme.copyWith(
                  primary: AppTheme.primary,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _dateRange = picked);
    }
  }

  void _clearFilters() {
    setState(() {
      _selectedCategory = null;
      _dateRange = null;
      _searchText = '';
      _searchCtrl.clear();
    });
  }

  Future<void> _confirmDelete(ReviewModel review) async {
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) {
        return AlertDialog(
          title: const Text('Delete review?'),
          content: Text(
            'Permanently delete the review for "${review.restaurant.isEmpty ? review.title : review.restaurant}"?',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              style: TextButton.styleFrom(foregroundColor: AppTheme.error),
              child: const Text('Delete'),
            ),
          ],
        );
      },
    );

    if (ok != true || !mounted) return;
    final bool deleted = ReviewService.deleteReview(review.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(deleted ? 'Review deleted' : 'Could not delete'),
        backgroundColor: deleted ? AppTheme.primary : AppTheme.error,
      ),
    );
  }

  Future<void> _openEdit(ReviewModel r) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(builder: (_) => AddEditReviewScreen(review: r)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Box<ReviewModel>>(
      valueListenable: Hive.box<ReviewModel>(HiveBoxes.reviews).listenable(),
      builder: (BuildContext context, Box<ReviewModel> _, __) {
        final List<ReviewModel> items = ReviewService.getFiltered(
          category: _selectedCategory,
          startDate: _dateRange?.start,
          endDate: _dateRange?.end,
          searchText: _searchText.isEmpty ? null : _searchText,
        );
        final bool hasFilters = _selectedCategory != null ||
            _dateRange != null ||
            _searchText.isNotEmpty;

        return Column(
          children: <Widget>[
            _buildSearchBar(),
            if (!_mapView) _buildFilterRow(hasFilters),
            const Divider(height: 1),
            Expanded(
              child: _mapView
                  ? ReviewMap(
                      reviews: items,
                      onMarkerEdit: _openEdit,
                    )
                  : items.isEmpty
                      ? _buildEmpty(hasFilters)
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(0, 8, 0, 88),
                          itemCount: items.length,
                          itemBuilder: (BuildContext _, int i) {
                            final ReviewModel r = items[i];
                            return Dismissible(
                              key: ValueKey<String>(r.id),
                              direction: DismissDirection.endToStart,
                              confirmDismiss: (_) async {
                                await _confirmDelete(r);
                                return false;
                              },
                              background: Container(
                                alignment: Alignment.centerRight,
                                padding: const EdgeInsets.only(right: 24),
                                margin: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.error.withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(14),
                                ),
                                child: const Icon(
                                  Icons.delete,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                              child: ReviewTile(
                                review: r,
                                onTap: () => _openEdit(r),
                                onDelete: () => _confirmDelete(r),
                              ),
                            );
                          },
                        ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
      child: Row(
        children: <Widget>[
          Expanded(
            child: TextField(
              controller: _searchCtrl,
              onChanged: (String v) => setState(() => _searchText = v),
              decoration: InputDecoration(
                hintText: 'Search by restaurant, description...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchText.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchText = '');
                        },
                      ),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: () => setState(() => _mapView = !_mapView),
            tooltip: _mapView ? 'List view' : 'Map view',
            icon: Icon(
              _mapView ? Icons.list : Icons.map_outlined,
              color: AppTheme.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterRow(bool hasFilters) {
    final String dateLabel = _dateRange == null
        ? 'Any time'
        : '${DateFormat('dd/MM').format(_dateRange!.start)} – ${DateFormat('dd/MM').format(_dateRange!.end)}';

    return SizedBox(
      height: 46,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        children: <Widget>[
          ActionChip(
            avatar: const Icon(Icons.calendar_today, size: 16),
            label: Text(dateLabel),
            backgroundColor: _dateRange == null
                ? Colors.grey.shade100
                : AppTheme.primary.withValues(alpha: 0.15),
            onPressed: _pickDateRange,
          ),
          const SizedBox(width: 6),
          if (hasFilters)
            ActionChip(
              avatar: const Icon(
                Icons.clear,
                size: 16,
                color: AppTheme.error,
              ),
              label: const Text(
                'Clear filters',
                style: TextStyle(color: AppTheme.error),
              ),
              backgroundColor: AppTheme.error.withValues(alpha: 0.08),
              onPressed: _clearFilters,
            ),
          if (hasFilters) const SizedBox(width: 12),
          FilterChip(
            label: const Text('All'),
            selected: _selectedCategory == null,
            onSelected: (_) => setState(() => _selectedCategory = null),
          ),
          const SizedBox(width: 6),
          ...AppTheme.categories.map((AppCategory c) {
            final bool selected = _selectedCategory == c.key;
            return Padding(
              padding: const EdgeInsets.only(right: 6),
              child: FilterChip(
                avatar: Icon(c.icon, size: 16, color: selected ? c.color : null),
                label: Text(c.label),
                selected: selected,
                selectedColor: c.color.withValues(alpha: 0.18),
                onSelected: (bool s) =>
                    setState(() => _selectedCategory = s ? c.key : null),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildEmpty(bool hasFilters) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              hasFilters ? Icons.filter_alt_off : Icons.restaurant_outlined,
              size: 64,
              color: AppTheme.textSecondary,
            ),
            const SizedBox(height: 12),
            Text(
              hasFilters
                  ? 'No reviews match the filters'
                  : 'No reviews yet',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              hasFilters
                  ? 'Try removing some filters'
                  : 'Tap the Add button below to create your first review',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 13,
              ),
            ),
            if (hasFilters) ...<Widget>[
              const SizedBox(height: 12),
              TextButton.icon(
                onPressed: _clearFilters,
                icon: const Icon(Icons.clear),
                label: const Text('Clear filters'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
