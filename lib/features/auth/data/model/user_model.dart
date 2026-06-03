import 'package:blog_app_flutter/core/common/entity/user.dart';

class UserModel extends User {
  const UserModel({required super.id, required super.email, required super.name});


  factory UserModel.fromJson(Map<String,dynamic> map) {
    return UserModel(
      email: map['email'] ?? '',
      id: map['id'] ?? '',
      name: map['name'] ?? ''
    );
  }

  UserModel copyWith({
    String? id,
    String? email,
    String? name,
  }) {
    return UserModel(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
    );
  }

}
