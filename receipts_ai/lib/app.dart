import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/app_theme.dart';
import 'presentation/auth/auth_gate.dart';

class ReceiptsApp extends ConsumerWidget {
  const ReceiptsApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp(
      title: 'Receipts AI',
      theme: AppTheme.light(),
      debugShowCheckedModeBanner: false,
      home: const AuthGate(),
    );
  }
}
