import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/routes/app_router.dart';
import 'core/theme/app_theme.dart';

/// Entry point. ProviderScope wraps the whole app so that any widget,
/// on any screen, can access any Riverpod provider (auth, dashboard,
/// customers, etc.) — this is what makes state shared and reactive
/// across the entire Clean Architecture feature structure.
void main() {
  runApp(const ProviderScope(child: AsaanKataApp()));
}

class AsaanKataApp extends ConsumerWidget {
  const AsaanKataApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'AsaanKata',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,
      routerConfig: router,
    );
  }
}