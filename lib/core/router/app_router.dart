import 'package:blog_app_flutter/core/common/bloc/app_user/app_user_bloc.dart';
import 'package:blog_app_flutter/core/router/app_route_constants.dart';
import 'package:blog_app_flutter/core/router/go_router_refresh_stream.dart';
import 'package:blog_app_flutter/features/auth/presentation/pages/login_page.dart';
import 'package:blog_app_flutter/features/auth/presentation/pages/signup_page.dart';
import 'package:blog_app_flutter/features/blog/domain/entity/blog.dart';
import 'package:blog_app_flutter/features/blog/presentation/pages/add_new_blog_page.dart';
import 'package:blog_app_flutter/features/blog/presentation/pages/blog_page.dart';
import 'package:blog_app_flutter/features/blog/presentation/pages/blog_viewer_page.dart';
import 'package:go_router/go_router.dart';

GoRouter createAppRouter(AppUserBloc appUserBloc) {
  return GoRouter(
    initialLocation: AppRoutes.blogs,

    refreshListenable: GoRouterRefreshStream(appUserBloc.stream),

    redirect: (context, state) {
      final isLoggedIn = appUserBloc.state is AppUserLoggedIn;
      final goingToAuth =
          state.matchedLocation == AppRoutes.login ||
          state.matchedLocation == AppRoutes.signup;

      if (!isLoggedIn && !goingToAuth) return AppRoutes.login;
      if (isLoggedIn && goingToAuth) return AppRoutes.blogs;
      return null;
    },

    routes: [
      GoRoute(
        path: AppRoutes.login,
        builder: (context, state) => const LoginPage(),
      ),
      GoRoute(
        path: AppRoutes.signup,
        builder: (context, state) => const SignUpPage(),
      ),
      GoRoute(
        path: AppRoutes.blogs,
        builder: (context, state) => const BlogPage(),
        routes: [
          //nested routes
          GoRoute(
            path: 'add-blog',
            builder: (context, state) => const AddNewBlogPage(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.blogView,
        builder: (context, state) {
          final blog = state.extra as Blog; //pass Blog object via extra
          return BlogViewerPage(blog: blog);
        },
      ),
    ],
  );
}
