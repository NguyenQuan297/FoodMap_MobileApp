import 'package:hive/hive.dart';

part 'user_model.g.dart';

@HiveType(typeId: 1)
class UserModel extends HiveObject {
  @HiveField(0)
  String email;

  @HiveField(1)
  String password;

  @HiveField(2)
  String displayName;

  @HiveField(3)
  String? avatarPath;

  @HiveField(4)
  DateTime createdAt;

  UserModel({
    required this.email,
    required this.password,
    required this.displayName,
    this.avatarPath,
    required this.createdAt,
  });
}
