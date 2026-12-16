import 'package:flutter/animation.dart';
import 'package:get/get.dart';

import '../screens/splash_screen.dart';
import '../screens/home_screen.dart';
import '../screens/model_library_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/api_endpoints_screen.dart';
import '../screens/logs_screen.dart';

class AppRoutes {
  static const splash = '/splash';
  static const home = '/home';
  static const modelLibrary = '/models';
  static const settings = '/settings';
  static const apiEndpoints = '/api-endpoints';
  static const logs = '/logs';

  static const _pageDuration = Duration(milliseconds: 240);

  static final pages = [
    GetPage(name: splash, page: () => const SplashScreen()),
    GetPage(
      name: home,
      page: () => const HomeScreen(),
      transition: Transition.fadeIn,
      transitionDuration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    ),
    GetPage(
      name: modelLibrary,
      page: () => const ModelLibraryScreen(),
      transition: Transition.rightToLeftWithFade,
      transitionDuration: _pageDuration,
      curve: Curves.easeOutCubic,
    ),
    GetPage(
      name: settings,
      page: () => const SettingsScreen(),
      transition: Transition.rightToLeftWithFade,
      transitionDuration: _pageDuration,
      curve: Curves.easeOutCubic,
    ),
    GetPage(
      name: apiEndpoints,
      page: () => const ApiEndpointsScreen(),
      transition: Transition.rightToLeftWithFade,
      transitionDuration: _pageDuration,
      curve: Curves.easeOutCubic,
    ),
    GetPage(
      name: logs,
      page: () => const LogsScreen(),
      transition: Transition.rightToLeftWithFade,
      transitionDuration: _pageDuration,
      curve: Curves.easeOutCubic,
    ),
  ];
}
