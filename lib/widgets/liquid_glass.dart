import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/theme_controller.dart';
import '../theme/app_colors.dart';

/// Safe lookup so isolated widget tests work even if ThemeController wasn't put.
bool isLiquidGlassActive() {
  if (Get.isRegistered<ThemeController>()) {
    return Get.find<ThemeController>().isLiquidGlass;
  }
  return true;
}

/// Atmospheric gradient canvas behind screens when Liquid Glass is enabled,
/// falling back to a solid scaffold background when disabled.
class GlassBackdrop extends StatelessWidget {
  final Widget child;

  const GlassBackdrop({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isGlass = isLiquidGlassActive();
      final isDark = context.isDark;

      if (!isGlass) {
        return ColoredBox(color: context.bg, child: child);
      }

      return Stack(
        fit: StackFit.expand,
        children: [
          RepaintBoundary(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF06090F)
                    : const Color(0xFFECF2F8),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Top-left luminous teal aura
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(-0.85, -0.85),
                        radius: 1.15,
                        colors: [
                          AppColors.accent.withValues(
                            alpha: isDark ? 0.24 : 0.16,
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  // Bottom-right cyan/sky depth aura
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.9, 0.85),
                        radius: 1.1,
                        colors: [
                          AppColors.standard.withValues(
                            alpha: isDark ? 0.17 : 0.13,
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  // Soft center-top ambient highlight
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: const Alignment(0.15, -0.25),
                        radius: 0.95,
                        colors: [
                          AppColors.accentHi.withValues(
                            alpha: isDark ? 0.07 : 0.08,
                          ),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          child,
        ],
      );
    });
  }
}

/// Reusable Liquid Glass container with specular rim, subtle inner reflection,
/// optional BackdropFilter blur (reserved for stationary/floating/overlay UI),
/// and automatic fallback to solid surfaces when Liquid Glass is disabled.
class GlassSurface extends StatelessWidget {
  final Widget child;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final bool blur;
  final double blurSigma;
  final Color? tintColor;
  final Color? glassBorderColor;
  final Color? solidColor;
  final Color? solidBorderColor;
  final double solidBorderWidth;
  final bool showShadow;
  final bool showSpecularSheen;
  final double? width;
  final double? height;
  final BoxConstraints? constraints;

  const GlassSurface({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(Radius.circular(18)),
    this.padding,
    this.margin,
    this.blur = false,
    this.blurSigma = 16.0,
    this.tintColor,
    this.glassBorderColor,
    this.solidColor,
    this.solidBorderColor,
    this.solidBorderWidth = 1.0,
    this.showShadow = true,
    this.showSpecularSheen = true,
    this.width,
    this.height,
    this.constraints,
  });

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final isGlass = isLiquidGlassActive();
      final isDark = context.isDark;

      if (!isGlass) {
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          width: width,
          height: height,
          constraints: constraints,
          margin: margin,
          padding: padding,
          decoration: BoxDecoration(
            color: solidColor ?? context.bgPanel,
            borderRadius: borderRadius,
            border: Border.all(
              color: solidBorderColor ?? context.borderFaint,
              width: solidBorderWidth,
            ),
          ),
          child: child,
        );
      }

      final topFill = tintColor != null
          ? tintColor!.withValues(alpha: isDark ? 0.24 : 0.20)
          : context.glassFillTop;
      final bottomFill = tintColor != null
          ? tintColor!.withValues(alpha: isDark ? 0.12 : 0.10)
          : context.glassFillBottom;

      final effectiveBorder =
          glassBorderColor ??
          (tintColor != null
              ? tintColor!.withValues(alpha: isDark ? 0.42 : 0.34)
              : context.glassRim);

      Widget glassBody = DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [topFill, bottomFill],
          ),
          borderRadius: borderRadius,
          border: Border.all(color: effectiveBorder, width: 1.0),
        ),
        child: Stack(
          children: [
            if (showSpecularSheen)
              Positioned.fill(
                child: IgnorePointer(
                  child: FractionallySizedBox(
                    alignment: Alignment.topCenter,
                    heightFactor: 0.36,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        borderRadius: borderRadius,
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.white.withValues(
                              alpha: isDark ? 0.11 : 0.44,
                            ),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (padding != null)
              Padding(padding: padding!, child: child)
            else
              child,
          ],
        ),
      );

      if (blur) {
        glassBody = BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: glassBody,
        );
      }

      return Container(
        width: width,
        height: height,
        constraints: constraints,
        margin: margin,
        decoration: BoxDecoration(
          borderRadius: borderRadius,
          boxShadow: showShadow
              ? [
                  BoxShadow(
                    color: context.glassShadow,
                    blurRadius: 18,
                    spreadRadius: -2,
                    offset: const Offset(0, 6),
                  ),
                ]
              : null,
        ),
        child: ClipRRect(borderRadius: borderRadius, child: glassBody),
      );
    });
  }
}

/// Interactive rounded button with pressed-state scale animation that adapts
/// seamlessly between Liquid Glass and Solid UI modes.
class GlassButton extends StatefulWidget {
  final VoidCallback? onPressed;
  final Widget label;
  final Widget? icon;
  final bool isPrimary;
  final Color? color;
  final BorderRadius borderRadius;
  final EdgeInsetsGeometry padding;

  const GlassButton({
    super.key,
    required this.onPressed,
    required this.label,
    this.icon,
    this.isPrimary = false,
    this.color,
    this.borderRadius = const BorderRadius.all(Radius.circular(14)),
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
  });

  @override
  State<GlassButton> createState() => _GlassButtonState();
}

class _GlassButtonState extends State<GlassButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;

    return Obx(() {
      final isGlass = isLiquidGlassActive();
      final isDark = context.isDark;
      final accentColor = widget.color ?? AppColors.accent;

      final Color fgColor = widget.isPrimary
          ? Colors.white
          : (widget.color ?? context.text);

      BoxDecoration decoration;
      if (!isGlass) {
        decoration = BoxDecoration(
          color: widget.isPrimary
              ? (enabled ? accentColor : accentColor.withValues(alpha: 0.45))
              : context.bgPanel,
          borderRadius: widget.borderRadius,
          border: widget.isPrimary
              ? null
              : Border.all(
                  color: widget.color?.withValues(alpha: 0.55) ?? context.border,
                ),
        );
      } else if (widget.isPrimary) {
        decoration = BoxDecoration(
          gradient: widget.color != null
              ? LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    accentColor.withValues(alpha: enabled ? 0.92 : 0.45),
                    accentColor.withValues(alpha: enabled ? 0.72 : 0.35),
                  ],
                )
              : LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.accent.withValues(alpha: enabled ? 0.94 : 0.45),
                    AppColors.accentAlt.withValues(alpha: enabled ? 0.86 : 0.40),
                  ],
                ),
          borderRadius: widget.borderRadius,
          border: Border.all(
            color: Colors.white.withValues(alpha: isDark ? 0.28 : 0.45),
            width: 1.0,
          ),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: accentColor.withValues(alpha: 0.28),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        );
      } else {
        decoration = BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              widget.color != null
                  ? widget.color!.withValues(alpha: isDark ? 0.18 : 0.14)
                  : context.glassFillTop,
              widget.color != null
                  ? widget.color!.withValues(alpha: isDark ? 0.08 : 0.06)
                  : context.glassFillBottom,
            ],
          ),
          borderRadius: widget.borderRadius,
          border: Border.all(
            color: widget.color != null
                ? widget.color!.withValues(alpha: 0.42)
                : context.glassRim,
            width: 1.0,
          ),
        );
      }

      return GestureDetector(
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        child: AnimatedScale(
          scale: _pressed ? 0.97 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutCubic,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.onPressed,
              borderRadius: widget.borderRadius,
              child: Ink(
                decoration: decoration,
                child: Padding(
                  padding: widget.padding,
                  child: IconTheme(
                    data: IconThemeData(color: fgColor, size: 18),
                    child: DefaultTextStyle(
                      style: TextStyle(
                        color: fgColor,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (widget.icon != null) ...[
                            widget.icon!,
                            const SizedBox(width: 8),
                          ],
                          Flexible(child: widget.label),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    });
  }
}

/// Shows a centered dialog using Liquid Glass (with backdrop blur) when enabled,
/// or a crisp solid dialog when disabled.
Future<T?> showGlassDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.48),
    transitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (ctx, animation, secondaryAnimation) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Material(
              color: Colors.transparent,
              child: GlassSurface(
                blur: true,
                blurSigma: 20,
                borderRadius: BorderRadius.circular(24),
                padding: const EdgeInsets.all(22),
                solidColor: ctx.bgPanel,
                solidBorderColor: ctx.border,
                child: builder(ctx),
              ),
            ),
          ),
        ),
      );
    },
    transitionBuilder: (ctx, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutCubic,
      );
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
          child: child,
        ),
      );
    },
  );
}

/// Shows a modal bottom sheet wrapped in Liquid Glass when enabled,
/// or a clean solid sheet when disabled.
Future<T?> showGlassBottomSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
}) {
  return showModalBottomSheet<T>(
    context: context,
    backgroundColor: Colors.transparent,
    elevation: 0,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    builder: (ctx) {
      return GlassSurface(
        blur: true,
        blurSigma: 20,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        solidColor: ctx.bgPanel,
        solidBorderColor: ctx.border,
        child: SafeArea(top: false, child: builder(ctx)),
      );
    },
  );
}

/// Centralized notification / snackbar helper respecting the global
/// Liquid Glass setting and dark/light theme.
class AppNotify {
  AppNotify._();

  static void show(
    String title,
    String message, {
    bool isError = false,
    Duration duration = const Duration(seconds: 2),
  }) {
    final isGlass = isLiquidGlassActive();
    final isDark = Get.isRegistered<ThemeController>()
        ? Get.find<ThemeController>().isDarkMode
        : Get.isDarkMode;

    final Color bgColor;
    final Color borderColor;
    if (isGlass) {
      bgColor = isDark
          ? const Color(0xCC131B29)
          : const Color(0xE8FFFFFF);
      borderColor = isError
          ? AppColors.red.withValues(alpha: 0.55)
          : (isDark
              ? AppColors.darkGlassRim
              : AppColors.lightGlassRim);
    } else {
      bgColor = isDark ? AppColors.darkBgPanel : AppColors.lightBgPanel;
      borderColor = isError
          ? AppColors.red.withValues(alpha: 0.55)
          : (isDark ? AppColors.darkBorder : AppColors.lightBorder);
    }

    final textColor = isDark ? AppColors.darkText : AppColors.lightText;
    final subColor = isDark ? AppColors.darkTextM : AppColors.lightTextM;

    Get.snackbar(
      title,
      message,
      snackPosition: SnackPosition.BOTTOM,
      duration: duration,
      margin: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      borderRadius: 18,
      barBlur: isGlass ? 16 : 0,
      backgroundColor: bgColor,
      borderColor: borderColor,
      borderWidth: 1,
      titleText: Text(
        title,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: isError ? AppColors.red : textColor,
        ),
      ),
      messageText: Text(
        message,
        style: TextStyle(fontSize: 12.5, color: subColor),
      ),
    );
  }

  static void toast(BuildContext context, String message) {
    final isGlass = isLiquidGlassActive();
    final isDark = context.isDark;
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger == null) return;

    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          elevation: 0,
          backgroundColor: Colors.transparent,
          padding: EdgeInsets.zero,
          duration: const Duration(seconds: 1),
          content: GlassSurface(
            blur: isGlass,
            blurSigma: 14,
            borderRadius: BorderRadius.circular(14),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            solidColor: isDark ? AppColors.darkBgPanel : AppColors.lightBgPanel,
            solidBorderColor: context.border,
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: context.text,
              ),
            ),
          ),
        ),
      );
  }
}
