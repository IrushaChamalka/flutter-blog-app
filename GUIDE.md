# Go Router — A Learning Guide for This Blog App

> Goal of this doc: understand **why** go_router exists, **when** to reach for it,
> and **where** each piece lives — then apply it to this project with clean,
> readable code. Read it top to bottom once; keep it as a reference after.

---

## Part 1 — The Concept (the "why")

### What navigation is

Every Flutter app keeps a **stack of screens**. Opening a screen *pushes* it on
top; pressing back *pops* it off. Think of a stack of plates:

```
        ┌─────────────┐  ← top  (what the user sees)
        │ BlogViewer  │
        ├─────────────┤
        │  BlogPage   │
        ├─────────────┤
        │  LoginPage  │  ← bottom (first screen)
        └─────────────┘
```

### How this app navigates today (imperative)

Right now we navigate by **giving direct commands** from inside widgets:

```dart
Navigator.push(context, BlogViewerPage.route(blog));   // "push this exact screen now"
Navigator.pushAndRemoveUntil(context, LoginPage.route(), (r) => false); // "wipe the stack"
```

This is called **imperative navigation** — *you* tell the navigator the exact
operation, step by step. It works, but it has problems that grow with the app:

- **Navigation logic is scattered** across every page. To answer "where can the
  user go from here?" you have to read every widget.
- **Auth rules are duplicated.** Notice this app repeats the same idea in 4 places:
  "if logged in go to BlogPage, if logged out go to LoginPage" lives in
  `main.dart`, `login_page.dart`, `signup_page.dart`, and `blog_page.dart`.
- **No URLs.** You can't deep-link to a specific blog, and the back button on
  web/Android doesn't map to anything meaningful.
- **Passing data is loose.** `BlogViewerPage.route(blog)` works, but there's no
  single place that describes "what a blog route needs."

### What go_router changes (declarative)

go_router flips it around. Instead of commanding *operations*, you **declare a
map** of all the places the app can be, each with a URL-like path:

```
/login        → LoginPage
/signup       → SignUpPage
/             → BlogPage
/add-blog     → AddNewBlogPage
/blog         → BlogViewerPage
```

Then in widgets you just say "take me to `/signup`" and go_router figures out the
stack operations for you. **You describe the destinations once, in one file.**

#### The one feature that makes it worth it: `redirect`

`redirect` is a single function that runs **before every navigation** and can
say "actually, send them somewhere else." This is where the whole app's auth rule
lives — *once*:

```dart
redirect: (context, state) {
  final isLoggedIn = appUserBloc.state is AppUserLoggedIn;
  // not logged in + trying to see a real page → bounce to login
  if (!isLoggedIn && !goingToAuth) return AppRoutes.login;
  // logged in + sitting on login/signup → bounce to home
  if (isLoggedIn && goingToAuth) return AppRoutes.blogs;
  return null; // null = "allow it, no redirect"
}
```

All four duplicated auth checks in this app collapse into this one place.

### When SHOULD you use go_router?

| Use go_router when…                                  | Stick with `Navigator` when…              |
| ---------------------------------------------------- | ----------------------------------------- |
| You have auth-gated screens (login walls)            | App is 1–2 screens, no auth               |
| You want deep links / web URLs                       | You never need URLs                       |
| Navigation logic is getting copy-pasted              | A single throwaway prototype              |
| You want one place that defines all routes           | You truly only push one dialog            |

This app ticks the first three boxes — it's a good fit. **The biggest win here is
killing the duplicated auth logic**, not the URLs.

---

## Part 2 — The Pieces (the "where")

We add a small `router/` folder under `core/`. Four new files, each with one job:

```
lib/core/router/
├── app_route_constants.dart     # the list of path strings (no typos, one source)
├── go_router_refresh_stream.dart# adapter: lets the router listen to AppUserBloc
└── app_router.dart              # the route map + the redirect (the brain)
```

Why split into files? **Readability.** Each file answers one question:
- *"What paths exist?"* → constants
- *"How does the router know auth changed?"* → refresh stream
- *"What screen is at each path, and what are the rules?"* → router

### Why a "refresh stream"?

The router needs to re-check the auth rule **the moment login/logout happens**.
`AppUserBloc` announces changes through a `.stream`. But go_router's
`refreshListenable` wants a `Listenable`, not a `Stream`. The
`GoRouterRefreshStream` is a tiny translator between the two. That's its whole job.

```
AppUserBloc emits new state ──▶ GoRouterRefreshStream notifies ──▶ redirect re-runs
```

This is the bridge between your **state management (Bloc)** and your
**navigation (go_router)**. They stay decoupled — the Bloc doesn't know the
router exists.

---

## Part 3 — Applying It (the "how", step by step)

> Do these in order. After each step the app still compiles, so you can test as
> you go.

### Step 1 — Add the package

```yaml
# pubspec.yaml → dependencies:
  go_router: ^14.6.2
```
```bash
flutter pub get
```

**Why:** brings in the library. Nothing else changes yet.

---

### Step 2 — Define your path strings

Create `lib/core/router/app_route_constants.dart`:

```dart
/// All navigation paths in one place. Using constants (not raw strings
/// scattered around) means no typos and easy renaming later.
abstract class AppRoutes {
  static const login = '/login';
  static const signup = '/signup';
  static const blogs = '/';          // home / blog list
  static const addBlog = '/add-blog';
  static const blogViewer = '/blog'; // single blog, data passed via `extra`
}
```

**Why:** A typo like `'/lgoin'` is a runtime crash. A typo on `AppRoutes.lgoin`
is a *compile error* — the editor catches it instantly. This is a readability and
safety win for almost zero effort.

---

### Step 3 — Add the Bloc→Listenable bridge

Create `lib/core/router/go_router_refresh_stream.dart`:

```dart
import 'dart:async';
import 'package:flutter/foundation.dart';

/// Turns a Bloc/Cubit `stream` into a `Listenable` so GoRouter can
/// re-run its `redirect` every time the auth state changes.
class GoRouterRefreshStream extends ChangeNotifier {
  GoRouterRefreshStream(Stream<dynamic> stream) {
    notifyListeners(); // check once on startup
    _subscription = stream
        .asBroadcastStream()
        .listen((_) => notifyListeners()); // ...and on every later change
  }

  late final StreamSubscription<dynamic> _subscription;

  @override
  void dispose() {
    _subscription.cancel();
    super.dispose();
  }
}
```

**Why:** Without this, the router wouldn't know the user just logged in/out, and
the screen wouldn't change until the next manual navigation. This is the piece
that makes auth feel instant.

---

### Step 4 — Write the router (the brain)

Create `lib/core/router/app_router.dart`:

```dart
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

/// Builds the app's router. Takes [AppUserBloc] so the auth guard can
/// read the current login state and react when it changes.
GoRouter createAppRouter(AppUserBloc appUserBloc) {
  return GoRouter(
    initialLocation: AppRoutes.blogs,

    // Re-run `redirect` whenever the login state changes.
    refreshListenable: GoRouterRefreshStream(appUserBloc.stream),

    // The single auth rule for the whole app.
    redirect: (context, state) {
      final isLoggedIn = appUserBloc.state is AppUserLoggedIn;
      final goingToAuth = state.matchedLocation == AppRoutes.login ||
          state.matchedLocation == AppRoutes.signup;

      if (!isLoggedIn && !goingToAuth) return AppRoutes.login; // wall
      if (isLoggedIn && goingToAuth) return AppRoutes.blogs;   // skip login
      return null;                                             // allow
    },

    // The map of paths → screens.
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
          // Nested child → full path becomes '/add-blog'.
          GoRoute(
            path: 'add-blog',
            builder: (context, state) => const AddNewBlogPage(),
          ),
        ],
      ),
      GoRoute(
        path: AppRoutes.blogViewer,
        builder: (context, state) {
          // BlogViewer needs a Blog object; we pass it via `extra`.
          final blog = state.extra as Blog;
          return BlogViewerPage(blog: blog);
        },
      ),
    ],
  );
}
```

**Why each part:**
- `initialLocation` — where the app *tries* to start. The `redirect` may override
  it (e.g. send a logged-out user to `/login`).
- `refreshListenable` — the live wire to `AppUserBloc` (Step 3).
- `redirect` — the auth rule, written once.
- `routes` — the destination map. Nesting `add-blog` under `/` documents that
  "add blog" is a sub-screen of the blog list.

---

### Step 5 — Plug the router into the app

Edit `lib/main.dart`. Replace the `home:` + `BlocSelector` with the router.

**Before:**
```dart
return MaterialApp(
  // ...
  home: BlocSelector<AppUserBloc, AppUserState, bool>(
    selector: (state) => state is AppUserLoggedIn,
    builder: (context, isLoggedIn) =>
        isLoggedIn ? const BlogPage() : const LoginPage(),
  ),
);
```

**After:**
```dart
class _MyAppState extends State<MyApp> {
  late final GoRouter _router;

  @override
  void initState() {
    super.initState();
    context.read<AuthBloc>().add(AuthIsCurrentUserLoggedIn());
    // Build once. AppUserBloc comes from the MultiBlocProvider above MyApp.
    _router = createAppRouter(context.read<AppUserBloc>());
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(   // note: .router
      debugShowCheckedModeBanner: false,
      title: 'Blog App',
      theme: AppTheme.darkTheme,
      routerConfig: _router,
    );
  }
}
```

**Why:** `MaterialApp.router` hands navigation control to go_router. The
"logged in? show this : show that" decision moves *out* of the UI and *into* the
router's `redirect` — that's the cleanup payoff.

> Build the router in `initState`, **not** in `build`. `build` can run many times;
> you want exactly one router instance for the app's life.

---

### Step 6 — Replace the scattered `Navigator` calls

Now the fun part — deleting code. Swap each call site, then remove the now-unused
`static route()` helpers from each page.

| File | Remove / change | Replace with | Why |
|------|-----------------|--------------|-----|
| `login_page.dart` | `pushAndRemoveUntil(BlogPage…)` on `AuthSuccess` | *(delete it)* | redirect navigates automatically when `AppUserBloc` emits `AppUserLoggedIn` |
| `login_page.dart` | `Navigator.push(SignUpPage.route())` | `context.push(AppRoutes.signup)` | go to signup, keep login underneath |
| `signup_page.dart` | `pushAndRemoveUntil(BlogPage…)` on success | *(delete it)* | same as above |
| `signup_page.dart` | `Navigator.push(LoginPage.route())` | `context.pop()` | signup sits on top of login; just pop back |
| `blog_page.dart` | the whole `BlocListener<AppUserBloc>` → `pushAndRemoveUntil(LoginPage)` | *(delete it)* | redirect handles logout routing |
| `blog_page.dart` | `Navigator.push(AddNewBlogPage.route())` | `context.push(AppRoutes.addBlog)` | drill into a sub-screen |
| `add_new_blog_page.dart` | `pushAndRemoveUntil(BlogPage…)` on success | `context.go(AppRoutes.blogs)` | reset stack back to the list |
| `blog_card.dart` | `Navigator.push(BlogViewerPage.route(blog))` | `context.push(AppRoutes.blogViewer, extra: blog)` | open a blog, pass the object |

**Why this is the goal, not a chore:** every "delete it" row is duplicated auth
logic disappearing. After this step, the answer to "how does login routing work?"
is *one* function in `app_router.dart`.

---

## Part 4 — The Mental Model (tie it together)

### `go` vs `push` — the one rule to remember

```dart
context.push('/blog');  // ADD on top  → back button returns to previous screen
context.go('/');        // REPLACE all → no back; use after login, logout, "done"
```

- Use **`push`** for drilling deeper (open a blog, open signup). The user expects
  "back" to work.
- Use **`go`** when the previous screens shouldn't exist anymore (just created a
  blog → back to the list; logged out → login).

### The full login flow, end to end

```
User taps "Sign In"
  │
  ▼
context.read<AuthBloc>().add(AuthLogin(...))
  │
  ▼
AuthBloc succeeds → _appUserBloc.add(AppUserUpdate(user))
  │
  ▼
AppUserBloc emits AppUserLoggedIn
  │
  ▼
GoRouterRefreshStream notifies the router
  │
  ▼
redirect re-runs: "logged in + on /login? → go to /"
  │
  ▼
BlogPage shows. No Navigator call written anywhere. ✨
```

That last line is the whole point: **navigation became a consequence of state**,
not a manual command. State is the single source of truth; the router reacts.

---

## Part 5 — Things to Know Before You Ship

1. **`extra` is not deep-link safe.** Passing the `Blog` object via `extra`
   matches today's behavior, but a cold link to `/blog` would arrive with
   `extra == null` and crash the `as Blog` cast. If you later want real shareable
   blog links, change the route to `/blog/:id` and refetch the blog by id inside
   the builder. For now, `extra` is the simplest faithful migration.

2. **Build the router once.** Already covered, but it's the #1 beginner mistake —
   rebuilding it in `build()` resets navigation state.

3. **The Bloc stays ignorant of the router.** `AppUserBloc` only emits state.
   The router listens. Keep that direction — it's what keeps both testable.

4. **Delete dead code.** After Step 6, search the project for `MaterialPageRoute`
   and `static route(` — every remaining one is leftover and should go. A clean
   migration leaves no `Navigator.push` for full-screen navigation behind.

---

## TL;DR

- **Why:** one place for all routes + one `redirect` for all auth = no more
  duplicated login logic, plus real URLs.
- **When:** the moment auth-gating or deep links appear (this app qualifies).
- **Where:** `lib/core/router/` — constants, refresh-stream bridge, router.
- **How:** declare paths → write `redirect` → `MaterialApp.router` → replace
  `Navigator.*` with `context.go/push`.
- **The payoff:** navigation becomes a *reaction to Bloc state*, not a pile of
  manual commands.
