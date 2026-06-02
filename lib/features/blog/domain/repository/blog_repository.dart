import 'dart:io';
import 'package:blog_app_flutter/core/error/failures.dart';
import 'package:blog_app_flutter/features/blog/domain/entity/blog.dart';
import 'package:fpdart/fpdart.dart';

abstract interface class BlogRepository {
  Future<Either<Failures, Blog>> uploadBlog({
    required File image,
    required String title,
    required String content,
    required String posterId,
    required List<String> topics,
  });

  Future<Either<Failures, List<Blog>>> getAllBlogs();
}