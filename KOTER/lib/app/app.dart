import 'package:flutter/material.dart';

import 'routes/app_router.dart';
import 'theme/koter_theme.dart';

class KoterApp extends StatelessWidget {
  const KoterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'KOTER — Konser Ternate',
      debugShowCheckedModeBanner: false,
      theme: KoterTheme.dark,
      routerConfig: appRouter,
    );
  }
}
