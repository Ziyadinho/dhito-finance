import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'app.dart';
import 'providers/category_provider.dart';
import 'providers/finance_provider.dart';
import 'providers/user_provider.dart';
import 'providers/budget_provider.dart';
import 'services/notification_service.dart';
import 'services/firebase_bootstrap.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarDividerColor: Colors.transparent,
  ));
  await NotificationService.initialize();
  final firebaseAvailable = await FirebaseBootstrap.initialize();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => UserProvider(firebaseAvailable: firebaseAvailable),
        ),
        ChangeNotifierProxyProvider<UserProvider, FinanceProvider>(
          create: (_) => FinanceProvider(firebaseAvailable: firebaseAvailable),
          update: (_, userProvider, financeProvider) =>
              financeProvider!..bindUser(userProvider),
        ),
        ChangeNotifierProxyProvider<UserProvider, CategoryProvider>(
          create: (_) => CategoryProvider(firebaseAvailable: firebaseAvailable),
          update: (_, userProvider, categoryProvider) =>
              categoryProvider!..bindUser(userProvider),
        ),
        ChangeNotifierProxyProvider<UserProvider, BudgetProvider>(
          create: (_) => BudgetProvider(firebaseAvailable: firebaseAvailable),
          update: (_, userProvider, budgetProvider) =>
              budgetProvider!..bindUser(userProvider),
        ),
      ],
      child: const FinanceMeApp(),
    ),
  );
}
