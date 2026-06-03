import 'dart:io';

import 'package:blog_app_flutter/core/usecase/usecase.dart';
import 'package:blog_app_flutter/features/blog/domain/entity/blog.dart';
import 'package:blog_app_flutter/features/blog/domain/entity/get_all_blogs.dart';
import 'package:blog_app_flutter/features/blog/domain/usecases/upload_blog.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'blog_event.dart';
part 'blog_state.dart';

class BlogBloc extends Bloc<BlogEvent, BlogState> {
  final UploadBlog _uploadBlog;
  final GetAllBlogs _getAllBlogs;

  BlogBloc({required UploadBlog uploadBlog, required GetAllBlogs getAllBlogs,})
    : _uploadBlog = uploadBlog,
    _getAllBlogs = getAllBlogs,
      super(BlogInitial()) {
    on<BlogEvent>((event, emit) => emit(BlogLoading()));
    on<BlogUpload>(_onBlogUpload);
    on<BlogfetchAllBlogs>(_onFetchAllBlogs);
  }

  void _onFetchAllBlogs(
    BlogfetchAllBlogs event,
    Emitter<BlogState> emit,
  ) async {
    final res = await _getAllBlogs(NoParams());

    res.fold(
      (l) => emit(BlogFailure(message: l.message)),
      (r) => emit(BlogsDisplaySuccess(r)),
    );
  }

  void _onBlogUpload(BlogUpload event, Emitter<BlogState> emit) async {
    // emit(BlogLoading());
    final res = await _uploadBlog(
      UploadBlogParams(
        posterId: event.posterId,
        title: event.title,
        content: event.content,
        topics: event.topics,
        image: event.image,
      ),
    );
    res.fold(
      (l) => emit(BlogFailure(message: l.message)),
      (r) => emit(BlogUploadSuccess()),
    );
  }

  
}
