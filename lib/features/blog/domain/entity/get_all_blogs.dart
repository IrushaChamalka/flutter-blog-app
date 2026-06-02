import 'package:blog_app_flutter/core/error/failures.dart';
import 'package:blog_app_flutter/core/usecase/usecase.dart';
import 'package:blog_app_flutter/features/blog/domain/entity/blog.dart';
import 'package:blog_app_flutter/features/blog/domain/repository/blog_repository.dart';
import 'package:fpdart/fpdart.dart';

class GetAllBlogs implements UseCase<List<Blog>, NoParams> {
  final BlogRepository blogRepository;

  GetAllBlogs({required this.blogRepository});
  @override
  Future<Either<Failures, List<Blog>>> call(NoParams params) async{
    return await blogRepository.getAllBlogs();
  }

}