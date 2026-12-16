import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';
import '../services/log_service.dart';
import '../widgets/liquid_glass.dart';

class LogsScreen extends StatelessWidget {
  const LogsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final logService = Get.find<LogService>();

    return GlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: Column(
          children: [
            // ── Top bar ──────────────────────────────────
            Obx(() {
              final isGlass = isLiquidGlassActive();
              final topPad = MediaQuery.of(context).padding.top;
              return GlassSurface(
                blur: true,
                blurSigma: 18,
                margin: isGlass
                    ? EdgeInsets.fromLTRB(12, topPad + 8, 12, 4)
                    : EdgeInsets.only(top: topPad),
                padding: const EdgeInsets.symmetric(horizontal: 6),
                borderRadius:
                    isGlass ? BorderRadius.circular(20) : BorderRadius.zero,
                solidColor: context.bgPanel,
                solidBorderColor: context.borderFaint,
                showShadow: isGlass,
                child: SizedBox(
                  height: 56,
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.arrow_back_rounded,
                          color: context.text,
                        ),
                        onPressed: () => Get.back(),
                      ),
                      Text(
                        'App Logs',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.3,
                          color: context.text,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: Icon(
                          Icons.copy_rounded,
                          size: 20,
                          color: context.textM,
                        ),
                        tooltip: 'Copy all logs',
                        onPressed: () {
                          final text = logService.exportAll();
                          Clipboard.setData(ClipboardData(text: text));
                          AppNotify.show(
                            'Copied',
                            'All logs copied to clipboard.',
                          );
                        },
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.delete_outline_rounded,
                          size: 20,
                          color: context.textD,
                        ),
                        tooltip: 'Clear logs',
                        onPressed: () {
                          logService.clear();
                          AppNotify.show(
                            'Cleared',
                            'All logs cleared.',
                            duration: const Duration(seconds: 1),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            }),

            // ── Filter chips ──────────────────────────────
            _FilterBar(),

            // ── Log list ──────────────────────────────────
            Expanded(
              child: Obx(() {
                final filter = _FilterBar._activeFilter.value;
                final allLogs = logService.logs.toList().reversed.toList();
                final filtered = filter == 'ALL'
                    ? allLogs
                    : allLogs.where((e) => e.level == filter).toList();

                if (filtered.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.article_outlined,
                          size: 48,
                          color: context.textD,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'No logs yet.',
                          style: TextStyle(color: context.textD, fontSize: 14),
                        ),
                      ],
                    ),
                  );
                }

                return ListView.builder(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final entry = filtered[index];
                    return _LogTile(entry: entry);
                  },
                );
              }),
            ),

            // ── Bottom share banner ──────────────────────
            Obx(() {
              final isGlass = isLiquidGlassActive();
              final bottomPad = MediaQuery.of(context).padding.bottom;
              return GlassSurface(
                blur: true,
                blurSigma: 18,
                margin: isGlass
                    ? EdgeInsets.fromLTRB(12, 4, 12, bottomPad + 10)
                    : EdgeInsets.zero,
                padding: EdgeInsets.fromLTRB(
                  14,
                  12,
                  14,
                  isGlass ? 12 : bottomPad + 12,
                ),
                borderRadius:
                    isGlass ? BorderRadius.circular(22) : BorderRadius.zero,
                solidColor: context.bgPanel,
                solidBorderColor: context.borderFaint,
                showShadow: isGlass,
                child: SizedBox(
                  width: double.infinity,
                  child: GlassButton(
                    onPressed: () {
                      final text = logService.exportAll();
                      Clipboard.setData(ClipboardData(text: text));
                      AppNotify.show(
                        'Logs Copied!',
                        'Logs copied to clipboard for troubleshooting.',
                        duration: const Duration(seconds: 3),
                      );
                    },
                    isPrimary: true,
                    icon: const Icon(Icons.copy_all_rounded, size: 18),
                    label: const Text('Copy Logs to Clipboard'),
                    borderRadius: BorderRadius.circular(13),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

// ── Filter bar ──────────────────────────────────────────────
class _FilterBar extends StatelessWidget {
  static final _activeFilter = 'ALL'.obs;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Obx(
        () => ListView(
          scrollDirection: Axis.horizontal,
          children: [
            _chip(context, 'All', 'ALL'),
            _chip(context, 'Info', 'INFO'),
            _chip(context, 'Warnings', 'WARN'),
            _chip(context, 'Errors', 'ERROR'),
          ],
        ),
      ),
    );
  }

  Widget _chip(BuildContext context, String label, String value) {
    final selected = _activeFilter.value == value;
    final color = value == 'ERROR'
        ? AppColors.red
        : value == 'WARN'
        ? AppColors.orange
        : value == 'INFO'
        ? AppColors.green
        : AppColors.accent;

    return Padding(
      padding: const EdgeInsets.only(right: 8, top: 10, bottom: 10),
      child: InkWell(
        onTap: () => _activeFilter.value = value,
        borderRadius: BorderRadius.circular(999),
        child: GlassSurface(
          borderRadius: BorderRadius.circular(999),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          tintColor: selected ? color : null,
          solidColor: selected ? color : context.bgPanel,
          solidBorderColor: selected ? color : context.border,
          showShadow: false,
          showSpecularSheen: selected,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected
                  ? (isLiquidGlassActive() && !context.isDark
                        ? color
                        : Colors.white)
                  : context.textM,
            ),
          ),
        ),
      ),
    );
  }
}

// ── Single log entry tile ─────────────────────────────────────
class _LogTile extends StatelessWidget {
  final LogEntry entry;
  const _LogTile({required this.entry});

  @override
  Widget build(BuildContext context) {
    final Color levelColor;
    final IconData levelIcon;
    switch (entry.level) {
      case 'ERROR':
        levelColor = AppColors.red;
        levelIcon = Icons.error_outline_rounded;
        break;
      case 'WARN':
        levelColor = AppColors.orange;
        levelIcon = Icons.warning_amber_rounded;
        break;
      default:
        levelColor = AppColors.green;
        levelIcon = Icons.info_outline_rounded;
    }

    final time =
        '${entry.timestamp.hour.toString().padLeft(2, '0')}:'
        '${entry.timestamp.minute.toString().padLeft(2, '0')}:'
        '${entry.timestamp.second.toString().padLeft(2, '0')}';

    return GlassSurface(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      borderRadius: BorderRadius.circular(14),
      tintColor: levelColor,
      solidColor: levelColor.withValues(alpha: 0.05),
      solidBorderColor: levelColor.withValues(alpha: 0.16),
      showShadow: false,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(levelIcon, size: 15, color: levelColor),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      time,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: context.textD,
                        fontFamily: 'monospace',
                      ),
                    ),
                    if (entry.source != null) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: levelColor.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          entry.source!,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: levelColor,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  entry.message,
                  style: TextStyle(
                    fontSize: 12.5,
                    color: context.text,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
