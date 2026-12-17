import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'controllers/finance_controller.dart';
import 'views/splash_view.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const FinanceTrackerApp());
}

class FinanceTrackerApp extends StatelessWidget {
  const FinanceTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    if (!Get.isRegistered<FinanceController>()) {
      Get.put(FinanceController(), permanent: true);
    }

    return GetMaterialApp(
      title: 'Finance Tracker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
      ),
      home: const SplashView(),
    );
  }
}