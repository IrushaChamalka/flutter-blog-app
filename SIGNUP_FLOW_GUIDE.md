# Signup Flow Guide

A simple walkthrough of how the signup feature is wired together — from the button tap to the user saved in the Supabase database.

This app uses **Clean Architecture** + **BLoC** + **GetIt** (dependency injection) + **Supabase** + **fpdart** (for error handling with `Either`).

---

## The Big Picture

The code is split into 3 layers. Data flows **down** through them, and the result flows **back up**.

```
┌──────────────────────────────────────────────────────────────┐
│  PRESENTATION  (what the user sees + state management)         │
│    signup_page.dart  →  AuthBloc  →  AuthState                 │
└───────────────────────────┬────────────────────────────────────┘
                            │  calls
┌───────────────────────────▼────────────────────────────────────┐
│  DOMAIN  (pure business rules — no Flutter, no Supabase)        │
│    UserSignUp (usecase)  →  AuthRepository (abstract contract)  │
│    User (entity)                                                │
└───────────────────────────┬────────────────────────────────────┘
                            │  implemented by
┌───────────────────────────▼────────────────────────────────────┐
│  DATA  (talks to the outside world — Supabase)                 │
│    AuthRepositoryImpl  →  AuthRemoteDataSource  →  Supabase     │
│    UserModel (entity + JSON conversion)                         │
└──────────────────────────────────────────────────────────────┘
```

**Why split like this?** Each layer only knows about the layer directly below it, and only through an *interface* (abstract class). So you could swap Supabase for Firebase by changing only the **data** layer — nothing above it would notice.

---

## The Flow, Step by Step

### 1. User taps "Sign Up"
**File:** [signup_page.dart](lib/features/auth/presentation/pages/signup_page.dart)

The form validates, then fires an **event** into the BLoC:

```dart
if (formKey.currentState!.validate()) {
  context.read<AuthBloc>().add(
    AuthSignUp(
      name: nameController.text.trim(),
      email: emailCntroller.text.trim(),
      password: passwordController.text.trim(),
    ),
  );
}
```

The page does **not** know about Supabase or databases. It just says "a signup was requested" and hands off the data.

---

### 2. The BLoC receives the event
**Files:** [auth_bloc.dart](lib/features/auth/presentation/bloc/auth_bloc.dart), [auth_event.dart](lib/features/auth/presentation/bloc/auth_event.dart), [auth_state.dart](lib/features/auth/presentation/bloc/auth_state.dart)

The `AuthBloc` listens for `AuthSignUp` events. When one arrives, it calls the **usecase** and decides which **state** to emit based on the result:

```dart
on<AuthSignUp>((event, emit) async {
  final res = await _userSignUp(
    UserSignupParams(name: event.name, email: event.email, password: event.password),
  );

  res.fold(
    (failure) => emit(AuthFailure(failure.message)),  // something went wrong
    (user)    => emit(AuthSuccess(user)),             // success! user created
  );
});
```

- **Event in** (`AuthSignUp`) → **State out** (`AuthSuccess` or `AuthFailure`).
- `res` is an `Either<Failures, User>`. `.fold` runs the left function on failure, the right one on success.
- The UI can later listen to these states to show a loading spinner, error message, or navigate away.

---

### 3. The Usecase (business action)
**File:** [user_signup.dart](lib/features/auth/domain/usecases/user_signup.dart)

A usecase represents **one single action** the app can do. It's tiny — it just forwards the request to the repository:

```dart
class UserSignUp implements UseCase<User, UserSignupParams> {
  final AuthRepository authRepository;
  UserSignUp({required this.authRepository});

  @override
  Future<Either<Failures, User>> call(UserSignupParams params) async {
    return await authRepository.signUpWithEmailAndPassword(
      name: params.name,
      email: params.email,
      password: params.password,
    );
  }
}
```

It depends on `AuthRepository` — an **abstract interface**, not the real implementation. This keeps the domain layer pure and testable.

> The `call()` method lets you invoke the object like a function: `_userSignUp(params)`.

---

### 4. The Repository contract
**File:** [auth_repository.dart](lib/features/auth/domain/repository/auth_repository.dart)

This is just a **promise** of what auth can do — no actual code:

```dart
abstract interface class AuthRepository {
  Future<Either<Failures, User>> signUpWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
  });
}
```

The domain layer defines *what* it needs. The data layer provides the *how*.

---

### 5. The Repository implementation (error handling lives here)
**File:** [auth_repository_impl.dart](lib/features/auth/data/repository/auth_repository_impl.dart)

This implements the contract. Its job: call the data source and **convert exceptions into `Either`** values so layers above never have to use try/catch:

```dart
@override
Future<Either<Failures, User>> signUpWithEmailAndPassword(...) async {
  try {
    final user = await authRemoteDataSource.signUpWithEmailAndPassword(
      name: name, email: email, password: password,
    );
    return Right(user);                      // success → Right
  } on ServerExceptions catch (e) {
    return Left(Failures(e.message));        // error → Left
  }
}
```

- `Right(user)` = success.
- `Left(Failures(...))` = failure.

This is where the messy `try/catch` world is translated into the clean `Either` world.

---

### 6. The Remote Data Source (talks to Supabase)
**File:** [auth_remote_datasource.dart](lib/features/auth/data/datasources/auth_remote_datasource.dart)

This is the only place that actually knows about Supabase:

```dart
@override
Future<UserModel> signUpWithEmailAndPassword(...) async {
  try {
    final response = await supabaseClient.auth.signUp(
      password: password,
      email: email,
      data: {'name': name},          // extra metadata stored on the user
    );

    if (response.user == null) {
      throw ServerExceptions('Failed to sign up: user is null');
    } else {
      return UserModel.fromJson(response.user!.toJson());
    }
  } catch (e) {
    throw ServerExceptions('Failed to sign up: ${e.toString()}');
  }
}
```

**This is the line that saves the user in the database:** `supabaseClient.auth.signUp(...)`. Supabase creates the auth record and returns the new user. We then convert Supabase's JSON into our own `UserModel`.

It throws `ServerExceptions` on failure — which the repository (step 5) catches and turns into a `Failures`.

---

### 7. The Model & Entity
**Files:** [user_model.dart](lib/features/auth/data/model/user_model.dart), [user.dart](lib/features/auth/domain/entity/user.dart)

- **`User`** (entity, domain layer) — the pure object the app cares about: `id`, `email`, `name`.
- **`UserModel`** (model, data layer) — extends `User` and adds `fromJson` to translate Supabase's response into a `User`.

```dart
factory UserModel.fromJson(Map<String, dynamic> map) {
  return UserModel(
    email: map['email'] ?? '',
    id:    map['id']    ?? '',
    name:  map['name']  ?? '',
  );
}
```

The domain layer only ever sees a `User`. It doesn't know JSON exists.

---

## How everything gets connected (Dependency Injection)

**Files:** [init_dependencies.dart](lib/init_dependencies.dart), [main.dart](lib/main.dart)

Notice each class *needs* the layer below it (the Bloc needs the usecase, the usecase needs the repository, etc.). Who creates them and wires them together? **GetIt** — a service locator set up at app startup.

```dart
Future<void> initDependencies() async {
  _initAuth();
  final supabase = await Supabase.initialize(url: ..., anonKey: ...);
  servicesLocator.registerLazySingleton(() => supabase.client);
}

void _initAuth() {
  servicesLocator.registerFactory<AuthRemoteDataSource>(
    () => AuthRemoteDataSourceImpl(servicesLocator()),          // gets SupabaseClient
  );
  servicesLocator.registerFactory<AuthRepository>(
    () => AuthRepositoryImpl(authRemoteDataSource: servicesLocator()),  // gets data source
  );
  servicesLocator.registerFactory(
    () => UserSignUp(authRepository: servicesLocator()),        // gets repository
  );
  servicesLocator.registerFactory(
    () => AuthBloc(userSignUp: servicesLocator()),             // gets usecase
  );
}
```

`servicesLocator()` automatically fetches whatever dependency that class asked for. The chain assembles itself:

```
SupabaseClient → AuthRemoteDataSourceImpl → AuthRepositoryImpl → UserSignUp → AuthBloc
```

Then in [main.dart](lib/main.dart), the `AuthBloc` is pulled out of GetIt and provided to the widget tree so any page can call `context.read<AuthBloc>()`:

```dart
runApp(MultiBlocProvider(
  providers: [
    BlocProvider(create: (_) => servicesLocator<AuthBloc>()),
  ],
  child: const MyApp(),
));
```

---

## End-to-End Summary

```
User taps button
   │  AuthSignUp event
   ▼
AuthBloc                      (presentation)
   │  calls usecase
   ▼
UserSignUp                    (domain — the action)
   │  calls repository interface
   ▼
AuthRepository (abstract)     (domain — the contract)
   │  implemented by
   ▼
AuthRepositoryImpl            (data — try/catch → Either)
   │  calls data source
   ▼
AuthRemoteDataSource          (data — supabaseClient.auth.signUp)
   │
   ▼
🗄️  USER SAVED IN SUPABASE DATABASE
   │  returns user JSON
   ▼
UserModel.fromJson → User     (data → domain object)
   │  flows all the way back up as Right(user)
   ▼
AuthBloc emits AuthSuccess(user)  ✅
```

**One sentence:** The page fires an event → the Bloc calls a usecase → the usecase calls the repository → the repository implementation calls the data source → the data source calls Supabase to save the user → the result travels back up as either `AuthSuccess` or `AuthFailure`.

---

## Key Concepts Cheat Sheet

| Term | What it is |
|------|-----------|
| **Entity** (`User`) | Plain business object, no dependencies. |
| **Model** (`UserModel`) | Entity + JSON conversion (data layer). |
| **Usecase** (`UserSignUp`) | One single app action. |
| **Repository** | Interface (domain) + implementation (data) that bridges to the outside world. |
| **Data Source** | The class that actually talks to Supabase. |
| **BLoC** | Turns **events** (user actions) into **states** (UI updates). |
| **`Either<Failures, User>`** | Holds *either* an error (`Left`) *or* a success (`Right`) — clean error handling without try/catch leaking upward. |
| **GetIt** | Service locator that creates and wires all the objects together. |

---

## What's still TODO

- `loginWithEmailAndPassword` is **not yet implemented** (throws `UnimplementedError` in both [auth_repository_impl.dart](lib/features/auth/data/repository/auth_repository_impl.dart) and [auth_remote_datasource.dart](lib/features/auth/data/datasources/auth_remote_datasource.dart)).
- The UI currently doesn't react to `AuthSuccess`/`AuthFailure` yet (no `BlocConsumer`/`BlocListener` showing a snackbar or navigating). The state is emitted but not consumed on screen.
- An `AuthLoading` state exists but isn't emitted before calling the usecase.
