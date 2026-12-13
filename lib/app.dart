import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/l10n/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'core/utils/app_error_mapper.dart';
import 'providers/app_providers.dart';
import 'providers/settings_provider.dart';
import 'ui/auth/auth_screen.dart';
import 'ui/home/home_shell.dart';
import 'ui/onboarding/group_setup_screen.dart';
import 'ui/widgets/ux_feedback_widgets.dart';

class SakanSplitApp extends ConsumerWidget {
  const SakanSplitApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider);

    return MaterialApp(
      title: 'SakanSplit',
      debugShowCheckedModeBanner: false,
      locale: settings.locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: AppTheme.light(settings.isArabic),
      darkTheme: AppTheme.dark(settings.isArabic),
      themeMode: settings.themeMode,
      home: const _RootGate(),
    );
  }
}

class _RootGate extends ConsumerWidget {
  const _RootGate();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final firebaseReady = ref.watch(firebaseReadyProvider);
    if (!firebaseReady) {
      return const _FirebaseSetupGuideScreen();
    }

    final s = AppStrings.of(context);
    final authAsync = ref.watch(authStateProvider);
    return authAsync.when(
      loading: () => const Scaffold(
        body: SafeArea(child: DashboardSkeleton()),
      ),
      error: (err, _) => Scaffold(
        body: ErrorStateCard(
          message: AppErrorMapper.toUserMessage(err, isArabic: s.isArabic),
          onRetry: () => ref.invalidate(authStateProvider),
        ),
      ),
      data: (user) {
        if (user == null) {
          return const AuthScreen();
        }
        final groupsAsync = ref.watch(userGroupsProvider);
        return groupsAsync.when(
          loading: () => const Scaffold(
            body: SafeArea(child: DashboardSkeleton()),
          ),
          error: (err, _) => Scaffold(
            body: ErrorStateCard(
              message: AppErrorMapper.toUserMessage(err, isArabic: s.isArabic),
              onRetry: () => ref.invalidate(userGroupsProvider),
            ),
          ),
          data: (groups) {
            final activeGroup = ref.watch(activeGroupProvider);
            if (groups.isEmpty || activeGroup == null) {
              return GroupSetupScreen(user: user);
            }
            return HomeShell(user: user, group: activeGroup);
          },
        );
      },
    );
  }
}

class _FirebaseSetupGuideScreen extends ConsumerWidget {
  const _FirebaseSetupGuideScreen();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = AppStrings.of(context);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.appName),
        actions: [
          TextButton.icon(
            onPressed: () => ref.read(settingsProvider.notifier).toggleLocale(),
            icon: const Icon(Icons.translate_rounded, size: 18),
            label: Text(s.language),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.cloud_off_rounded,
                      size: 54, color: theme.colorScheme.primary),
                  const SizedBox(height: 16),
                  Text(
                    s.firebaseNotConnectedTitle,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge
                        ?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    s.firebaseNotConnectedBody,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
