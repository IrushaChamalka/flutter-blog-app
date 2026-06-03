import 'package:blog_app_flutter/core/common/widgets/loader.dart';
import 'package:blog_app_flutter/core/router/app_route_constants.dart';
import 'package:blog_app_flutter/core/theme/app_pallete.dart';
import 'package:blog_app_flutter/core/utils/show_snack_bar.dart';
import 'package:blog_app_flutter/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:blog_app_flutter/features/blog/presentation/bloc/blog_bloc.dart';
import 'package:blog_app_flutter/features/blog/presentation/widgets/blog_card.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class BlogPage extends StatefulWidget {
  const BlogPage({super.key});

  @override
  State<BlogPage> createState() => _BlogPageState();
}

class _BlogPageState extends State<BlogPage> {
  @override
  void initState() {
    super.initState();
    context.read<BlogBloc>().add(BlogfetchAllBlogs());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
    appBar: AppBar(
      title: const Text('Blog Page'),
      actions: [
        IconButton(
          icon: const Icon(CupertinoIcons.add_circled),
          onPressed: () async {
            // Wait until AddNewBlogPage is popped, then refetch so a newly
            // created post shows up (initState only runs on first build).
            await context.push(AppRoutes.addBlog);
            if (context.mounted) {
              context.read<BlogBloc>().add(BlogfetchAllBlogs());
            }
          },
        ),
        IconButton(
          icon: const Icon(CupertinoIcons.square_arrow_right),
          onPressed: () {
            context.read<AuthBloc>().add(AuthLogout());
          },
        ),
      ],
    ),
    body: BlocConsumer<BlogBloc, BlogState>(
      listener: (context, state) {
        if (state is BlogFailure) {
          showSnackBar(context, state.message);
        }
      },
      builder: (context, state) {
        if (state is BlogLoading) {
          return const Loader();
        }
        if (state is BlogsDisplaySuccess) {
          return ListView.builder(
            itemCount: state.blogs.length,
            itemBuilder: (context, index) {
              final blog = state.blogs[index];
              return BlogCard(
                blog: blog,
                color: index % 2 == 0
                    ? AppPallete.gradient1
                    : AppPallete.gradient2,
              );
            },
          );
        }
        return const SizedBox();
      },
    ),
    );
  }
}
