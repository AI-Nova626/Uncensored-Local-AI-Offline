import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';

class ThemeController extends GetxController {
  final _box = Hive.box('settings');
  static const _darkKey = 'isDarkMode';
  static const _liquidGlassKey = 'liquidGlassEnabled';

  // Observable state
  final RxBool _isDarkMode = true.obs;
  final RxBool _isLiquidGlass = true.obs;

  bool get isDarkMode => _isDarkMode.value;
  bool get isLiquidGlass => _isLiquidGlass.value;

  ThemeMode get themeMode => _isDarkMode.value ? ThemeMode.dark : ThemeMode.light;

  @override
  void onInit() {
    super.onInit();
    // Default to dark mode and Liquid Glass ON for new installations.
    _isDarkMode.value = _box.get(_darkKey, defaultValue: true) as bool;
    _isLiquidGlass.value =
        _box.get(_liquidGlassKey, defaultValue: true) as bool;
  }

  void toggleTheme() {
    _isDarkMode.value = !_isDarkMode.value;
    _box.put(_darkKey, _isDarkMode.value);
    Get.changeThemeMode(themeMode);
  }

  void setLiquidGlass(bool enabled) {
    if (_isLiquidGlass.value == enabled) return;
    _isLiquidGlass.value = enabled;
    _box.put(_liquidGlassKey, enabled);
  }

  void toggleLiquidGlass() => setLiquidGlass(!_isLiquidGlass.value);
}
