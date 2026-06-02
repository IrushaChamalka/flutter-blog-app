import 'dart:io';

import 'package:blog_app_flutter/core/error/exceptions.dart';
import 'package:blog_app_flutter/features/blog/data/model/blog_model.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

abstract class BlogRemoteDataSource {
  Future<String> uploadBlogImage({
    required File image,
    required BlogModel blog,
  });
  Future<List<BlogModel>> getAllBlogs();

  Future<BlogModel> uploadBlog(BlogModel blog);
}

class BlogRemoteDataSourceImpl implements BlogRemoteDataSource {
  final SupabaseClient supabaseClient;

  BlogRemoteDataSourceImpl({required this.supabaseClient});

  @override
  Future<String> uploadBlogImage({
    required File image,
    required BlogModel blog,
  }) async {
    try {
      await supabaseClient.storage.from('blog_image').upload(blog.id, image);

      final publicUrl = supabaseClient.storage
          .from('blog_image')
          .getPublicUrl(blog.id);
      // ignore: avoid_print
      print('Uploaded blog image URL: $publicUrl');
      return publicUrl;
    } on StorageException catch (e) {
      throw ServerExceptions(e.message);
    } catch (e) {
      throw ServerExceptions(e.toString());
    }
  }

  @override
  Future<BlogModel> uploadBlog(BlogModel blog) async {
    try {
      final blogData = await supabaseClient
          .from('blogs')
          .insert(blog.toJson())
          .select();

      return BlogModel.fromJson(blogData.first);
    } on PostgrestException catch (e) {
      throw ServerExceptions(e.message);
    } catch (e) {
      throw ServerExceptions(e.toString());
    }
  }

  @override
  Future<List<BlogModel>> getAllBlogs() async {
    try {
      final blogs = await supabaseClient
          .from('blogs')
          .select('* ,profiles (name)');
      return blogs.map((blog) => BlogModel.fromJson(blog).copyWith(
        posterName: blog['profiles']['name']
      )).toList();
    } catch (e) {
      throw ServerExceptions(e.toString());
    }
  }
}
