import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pdfrx/pdfrx.dart';

import 'app.dart';
import 'data/providers/auth_provider.dart';
import 'data/providers/tag_providers.dart';
import 'data/providers/sync_key_provider.dart';
import 'domain/providers/sync_provider.dart';

/// Seeds system data on first frame, then shows the app shell.
class AppBootstrap extends ConsumerStatefulWidget {
  const AppBootstrap({super.key});

  @override
  ConsumerState<AppBootstrap> createState() => _AppBootstrapState();
}

class _AppBootstrapState extends ConsumerState<AppBootstrap> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await pdfrxFlutterInitialize();
      await ref.read(seedSystemTagsProvider)();
      await ref.read(authStateProvider.notifier).checkLoginStatus();
      if (ref.read(authStateProvider).status == AuthStatus.loggedIn) {
        await ref.read(syncStateProvider.notifier).refreshPendingCount();
        if (ref.read(syncKeyServiceProvider).isUnlocked) {
          await ref.read(syncStateProvider.notifier).pull();
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) => const PersonalBillingApp();
}
