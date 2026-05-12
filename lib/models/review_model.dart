import 'package:hive/hive.dart';

part 'review_model.g.dart';

@HiveType(typeId: 0)
class ReviewModel extends HiveObject {
  @HiveField(0)
  String id;

  @HiveField(1)
  String title;

  @HiveField(2)
  String restaurant;

  @HiveField(3)
  int rating;

  @HiveField(4)
  String description;

  @HiveField(5)
  String category;

  @HiveField(6)
  String? imagePath;

  @HiveField(7)
  String address;

  @HiveField(8)
  DateTime createdAt;

  @HiveField(9)
  DateTime updatedAt;

  @HiveField(10)
  String ownerEmail;

  @HiveField(11)
  double? latitude;

  @HiveField(12)
  double? longitude;

  ReviewModel({
    required this.id,
    required this.title,
    required this.restaurant,
    required this.rating,
    required this.description,
    required this.category,
    this.imagePath,
    required this.address,
    required this.createdAt,
    required this.updatedAt,
    required this.ownerEmail,
    this.latitude,
    this.longitude,
  });

  bool get hasLocation => latitude != null && longitude != null;
}
