import 'package:blog_app_flutter/core/common/bloc/app_user/app_user_bloc.dart'; // was AppUserCubit
import 'package:blog_app_flutter/core/theme/theme.dart';
import 'package:blog_app_flutter/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:blog_app_flutter/features/auth/presentation/pages/login_page.dart';
import 'package:blog_app_flutter/features/blog/presentation/bloc/blog_bloc.dart';
import 'package:blog_app_flutter/features/blog/presentation/pages/blog_page.dart';
import 'package:blog_app_flutter/init_dependencies.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initDependencies();

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => servicesLocator<AuthBloc>()),
        BlocProvider(create: (_) => servicesLocator<AppUserBloc>()), // was AppUserCubit
        BlocProvider(create: (_) => servicesLocator<BlogBloc>()),
      ],
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(AuthIsCurrentUserLoggedIn());
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Blog App',
      theme: AppTheme.darkTheme,
      home: BlocSelector<AppUserBloc, AppUserState, bool>( // was AppUserCubit
        selector: (state) {
          return state is AppUserLoggedIn;
        },
        builder: (context, isLoggedIn) {
          return isLoggedIn ? const BlogPage() : const LoginPage();
        },
      ),
    );
  }
}
