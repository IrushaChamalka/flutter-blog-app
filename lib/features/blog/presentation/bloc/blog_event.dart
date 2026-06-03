part of 'blog_bloc.dart';

@immutable
sealed class BlogEvent extends Equatable {
  const BlogEvent();

  @override
  List<Object?> get props => [];
}

final class BlogUpload extends BlogEvent {
  final String title;
  final String content;
  final String posterId;
  final List<String> topics;
  final File image;

  const BlogUpload({
    required this.title,
    required this.content,
    required this.posterId,
    required this.topics,
    required this.image,
  });
}

final class BlogfetchAllBlogs extends BlogEvent {}
