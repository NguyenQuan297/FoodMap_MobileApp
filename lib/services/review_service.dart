import 'package:hive/hive.dart';
import 'package:uuid/uuid.dart';
import '../models/review_model.dart';
import 'auth_service.dart';
import 'hive_boxes.dart';

class ReviewService {
  ReviewService._();

  static const Uuid _uuid = Uuid();
  static Box<ReviewModel> get _box => Hive.box<ReviewModel>(HiveBoxes.reviews);

  static String? _ownerEmail() => AuthService.getCurrentUser()?.email;

  static ReviewModel? addReview({
    required String title,
    required String restaurant,
    required int rating,
    required String description,
    required String category,
    required String address,
    String? imagePath,
    double? latitude,
    double? longitude,
  }) {
    final String? owner = _ownerEmail();
    if (owner == null) return null;

    final DateTime now = DateTime.now();
    final ReviewModel review = ReviewModel(
      id: _uuid.v4(),
      title: title.trim(),
      restaurant: restaurant.trim(),
      rating: rating.clamp(1, 5),
      description: description.trim(),
      category: category,
      imagePath: imagePath,
      address: address.trim(),
      createdAt: now,
      updatedAt: now,
      ownerEmail: owner,
      latitude: latitude,
      longitude: longitude,
    );
    _box.put(review.id, review);
    return review;
  }

  static bool updateReview(
    String id, {
    String? title,
    String? restaurant,
    int? rating,
    String? description,
    String? category,
    String? address,
    String? imagePath,
    bool clearImage = false,
    double? latitude,
    double? longitude,
    bool clearLocation = false,
  }) {
    final ReviewModel? review = _box.get(id);
    if (review == null) return false;
    if (review.ownerEmail != _ownerEmail()) return false;

    if (title != null) review.title = title.trim();
    if (restaurant != null) review.restaurant = restaurant.trim();
    if (rating != null) review.rating = rating.clamp(1, 5);
    if (description != null) review.description = description.trim();
    if (category != null) review.category = category;
    if (address != null) review.address = address.trim();
    if (clearImage) {
      review.imagePath = null;
    } else if (imagePath != null) {
      review.imagePath = imagePath;
    }
    if (clearLocation) {
      review.latitude = null;
      review.longitude = null;
    } else {
      if (latitude != null) review.latitude = latitude;
      if (longitude != null) review.longitude = longitude;
    }
    review.updatedAt = DateTime.now();
    review.save();
    return true;
  }

  static bool deleteReview(String id) {
    final ReviewModel? review = _box.get(id);
    if (review == null) return false;
    if (review.ownerEmail != _ownerEmail()) return false;
    _box.delete(id);
    return true;
  }

  static ReviewModel? getById(String id) {
    final ReviewModel? r = _box.get(id);
    if (r == null) return null;
    if (r.ownerEmail != _ownerEmail()) return null;
    return r;
  }

  static List<ReviewModel> getAllReviews() {
    final String? owner = _ownerEmail();
    if (owner == null) return <ReviewModel>[];
    final List<ReviewModel> all = _box.values
        .where((ReviewModel r) => r.ownerEmail == owner)
        .toList();
    all.sort((ReviewModel a, ReviewModel b) => b.createdAt.compareTo(a.createdAt));
    return all;
  }

  static List<ReviewModel> getFiltered({
    String? category,
    DateTime? startDate,
    DateTime? endDate,
    int? minRating,
    String? searchText,
  }) {
    Iterable<ReviewModel> q = getAllReviews();

    if (category != null && category.isNotEmpty) {
      q = q.where((ReviewModel r) => r.category == category);
    }
    if (startDate != null) {
      final DateTime s = DateTime(startDate.year, startDate.month, startDate.day);
      q = q.where((ReviewModel r) => !r.createdAt.isBefore(s));
    }
    if (endDate != null) {
      final DateTime e = DateTime(endDate.year, endDate.month, endDate.day, 23, 59, 59);
      q = q.where((ReviewModel r) => !r.createdAt.isAfter(e));
    }
    if (minRating != null) {
      q = q.where((ReviewModel r) => r.rating >= minRating);
    }
    if (searchText != null && searchText.trim().isNotEmpty) {
      final String needle = searchText.trim().toLowerCase();
      q = q.where((ReviewModel r) =>
          r.title.toLowerCase().contains(needle) ||
          r.restaurant.toLowerCase().contains(needle) ||
          r.description.toLowerCase().contains(needle));
    }
    return q.toList();
  }

  static List<ReviewModel> getWithLocation() {
    return getAllReviews()
        .where((ReviewModel r) => r.hasLocation)
        .toList();
  }

  static List<ReviewModel> getRecent({int limit = 5}) {
    final List<ReviewModel> all = getAllReviews();
    if (all.length <= limit) return all;
    return all.sublist(0, limit);
  }

  static int countAll() => getAllReviews().length;

  static Map<String, int> countByCategory() {
    final Map<String, int> result = <String, int>{};
    for (final ReviewModel r in getAllReviews()) {
      result[r.category] = (result[r.category] ?? 0) + 1;
    }
    return result;
  }

  static String? topCategoryKey() {
    final Map<String, int> counts = countByCategory();
    if (counts.isEmpty) return null;
    String topKey = counts.keys.first;
    int topCount = counts[topKey]!;
    counts.forEach((String k, int v) {
      if (v > topCount) {
        topKey = k;
        topCount = v;
      }
    });
    return topKey;
  }

  static double getAverageRating() {
    final List<ReviewModel> all = getAllReviews();
    if (all.isEmpty) return 0.0;
    final int sum = all.fold<int>(0, (int acc, ReviewModel r) => acc + r.rating);
    return sum / all.length;
  }

  static int clearAll() {
    final String? owner = _ownerEmail();
    if (owner == null) return 0;
    final List<String> ids = _box.values
        .where((ReviewModel r) => r.ownerEmail == owner)
        .map((ReviewModel r) => r.id)
        .toList();
    for (final String id in ids) {
      _box.delete(id);
    }
    return ids.length;
  }
}
