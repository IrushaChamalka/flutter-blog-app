import 'dart:io';

import 'package:blog_app_flutter/core/error/exceptions.dart';
import 'package:blog_app_flutter/core/error/failures.dart';
import 'package:blog_app_flutter/core/network/internet_connection.dart';
import 'package:blog_app_flutter/features/blog/data/datasources/blog_remote_data_source.dart';
import 'package:blog_app_flutter/features/blog/data/model/blog_model.dart';
import 'package:blog_app_flutter/features/blog/domain/entity/blog.dart';
import 'package:blog_app_flutter/features/blog/domain/repository/blog_repository.dart';
import 'package:fpdart/fpdart.dart';
import 'package:uuid/uuid.dart';

class BlogRepositoryImpl implements BlogRepository {
  final BlogRemoteDataSource blogRemoteDataSource;
  final ConnectionChecker connectionChecker;

  BlogRepositoryImpl({
    required this.blogRemoteDataSource,
    required this.connectionChecker,
  });
  @override
  Future<Either<Failures, List<Blog>>> getAllBlogs() async{
    try{
      if (!await connectionChecker.isConnected) {
        return left(Failures('No internet connection'));
      }
      final blogs = await blogRemoteDataSource.getAllBlogs();
      return right(blogs);
    }on ServerExceptions catch (e){
      return left(Failures(e.message));
    }
  }

  @override
  Future<Either<Failures, Blog>> uploadBlog({
    required File image,
    required String title,
    required String content,
    required String posterId,
    required List<String> topics,
  }) async {
    try {
      if (!await connectionChecker.isConnected) {
        return left(Failures('No internet connection'));
      }
      BlogModel blogModel = BlogModel(
        id: const Uuid().v1(),
        posterId: posterId,
        title: title,
        content: content,
        imageUrl: '',
        topics: topics,
        createdAt: DateTime.now(),
      );

      final imageUrl = await blogRemoteDataSource.uploadBlogImage(
        image: image,
        blog: blogModel,
      );

      blogModel = blogModel.copyWith(imageUrl: imageUrl);

      final uploadedBlog = await blogRemoteDataSource.uploadBlog(blogModel);
      return right(uploadedBlog);
    } on ServerExceptions catch (e) {
      return left(Failures(e.message));
    }
  }
}
