import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';
import '../controllers/model_controller.dart';
import '../services/model_manager.dart';
import '../models/ai_model_info.dart';
import '../widgets/model_card.dart';
import '../widgets/liquid_glass.dart';

class ModelLibraryScreen extends StatelessWidget {
  final bool embedded;
  const ModelLibraryScreen({super.key, this.embedded = false});

  @override
  Widget build(BuildContext context) {
    if (embedded) {
      return _ModelLibraryBody(showBackButton: false);
    }
    return GlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: _ModelLibraryBody(showBackButton: true),
      ),
    );
  }
}

enum _Filter { all, downloaded, uncensored, custom }

class _ModelLibraryBody extends StatefulWidget {
  final bool showBackButton;
  const _ModelLibraryBody({this.showBackButton = false});

  @override
  State<_ModelLibraryBody> createState() => _ModelLibraryBodyState();
}

class _ModelLibraryBodyState extends State<_ModelLibraryBody> {
  _Filter _filter = _Filter.all;

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ModelController>();
    final manager = Get.find<ModelManager>();

    return Column(
      children: [
        // ── Top bar ──────────────────────────────────
        Obx(() {
          final isGlass = isLiquidGlassActive();
          final topPad = widget.showBackButton
              ? MediaQuery.of(context).padding.top
              : 0.0;
          return GlassSurface(
            blur: true,
            blurSigma: 18,
            margin: isGlass
                ? EdgeInsets.fromLTRB(12, topPad + 8, 12, 4)
                : EdgeInsets.only(top: topPad),
            padding: const EdgeInsets.symmetric(horizontal: 8),
            borderRadius:
                isGlass ? BorderRadius.circular(20) : BorderRadius.zero,
            solidColor: context.bgPanel,
            solidBorderColor: context.borderFaint,
            showShadow: isGlass,
            child: SizedBox(
              height: 56,
              child: Row(
                children: [
                  if (widget.showBackButton)
                    IconButton(
                      icon: Icon(Icons.arrow_back_rounded, color: context.text),
                      onPressed: () => Get.back(),
                    ),
                  if (!widget.showBackButton) const SizedBox(width: 10),
                  Text(
                    'Models',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                      color: context.text,
                    ),
                  ),
                  const Spacer(),
                  _ImportButton(ctrl: ctrl),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          );
        }),

        // ── Filter chips ─────────────────────────────
        Container(
          height: 54,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _chip(context, 'All', _Filter.all),
              _chip(context, 'Downloaded', _Filter.downloaded),
              _chip(context, 'Uncensored', _Filter.uncensored),
              _chip(context, 'Custom', _Filter.custom),
            ],
          ),
        ),

        // ── Body ─────────────────────────────────────
        Expanded(
          child: Obx(() {
            final allCatalog = ctrl.catalog.toList();
            final downloaded = manager.downloadedModels.toList();
            // ignore: unused_local_variable
            final activeCount = manager.activeDownloads.length;
            // ignore: unused_local_variable
            final tick = manager.tick.value;

            List<AiModelInfo> filtered;
            switch (_filter) {
              case _Filter.downloaded:
                filtered = allCatalog
                    .where((m) => downloaded.contains(m.filename))
                    .toList();
                break;
              case _Filter.uncensored:
                filtered = allCatalog.where((m) => m.isUncensored).toList();
                break;
              case _Filter.custom:
                filtered = allCatalog.where((m) => m.isCustom).toList();
                break;
              case _Filter.all:
                filtered = allCatalog;
            }

            final activeFilename = ctrl.selectedModelFilename.value;
            if (activeFilename != null) {
              filtered.sort((a, b) {
                if (a.filename == activeFilename) return -1;
                if (b.filename == activeFilename) return 1;
                return 0;
              });
            }

            if (allCatalog.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.layers_outlined,
                      size: 48,
                      color: context.textD,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'No models in catalog.',
                      style: TextStyle(color: context.textD, fontSize: 14),
                    ),
                  ],
                ),
              );
            }

            if (filtered.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.filter_list_off_rounded,
                      size: 40,
                      color: context.textD,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No models match this filter.',
                      style: TextStyle(color: context.textD, fontSize: 14),
                    ),
                  ],
                ),
              );
            }

            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                // ── Local files not in catalog ──────────
                if (_filter == _Filter.all ||
                    _filter == _Filter.downloaded) ...[
                  ...downloaded
                      .where((f) => !allCatalog.any((m) => m.filename == f))
                      .map((f) => _localFileCard(context, ctrl, f)),
                ],

                // ── Count ───────────────────────────────
                _sectionTitle(
                  context,
                  '${_filter == _Filter.all ? "Available" : _filter.name[0].toUpperCase() + _filter.name.substring(1)} Models (${filtered.length})',
                ),
                const SizedBox(height: 12),

                // ── Model cards ─────────────────────────
                ...List.generate(filtered.length, (index) {
                  final model = filtered[index];
                  final isDl = downloaded.contains(model.filename);
                  final isActiveDownload = manager.isDownloading(
                    model.filename,
                  );
                  final dlState = manager.getDownloadState(model.filename);

                  return RepaintBoundary(
                    key: ValueKey(model.filename),
                    child: ModelCard(
                      model: model,
                      isDownloaded: isDl,
                      isCurrentlyDownloading: isActiveDownload,
                      downloadState: dlState,
                      isLoaded:
                          ctrl.selectedModelFilename.value ==
                              model.filename &&
                          ctrl.isModelLoaded,
                      isLoadingModel:
                          ctrl.loadingModelFilename.value == model.filename,
                      loadingStatusMsg: ctrl.loadingStatusMsg.value,
                      loadingProgress: ctrl.loadingProgress.value,
                      onDownload: () => ctrl.downloadModel(model),
                      onCancelDownload: () =>
                          ctrl.cancelDownload(model.filename),
                      onLoad: () => ctrl.loadModel(model.filename),
                      onDelete: () => _confirmDelete(context, ctrl, model),
                      onRemoveCustom: () =>
                          _confirmRemoveCustom(context, ctrl, model),
                      onCancelLoad: () => ctrl.cancelLoadModel(),
                      onUnload: () => ctrl.unloadCurrentModel(),
                    ),
                  );
                }),

                const SizedBox(height: 24),
              ],
            );
          }),
        ),
      ],
    );
  }

  Widget _chip(BuildContext context, String label, _Filter filter) {
    final selected = _filter == filter;
    return Padding(
      padding: const EdgeInsets.only(right: 8, top: 10, bottom: 10),
      child: InkWell(
        onTap: () => setState(() => _filter = filter),
        borderRadius: BorderRadius.circular(999),
        child: Obx(() {
          final isGlass = isLiquidGlassActive();
          return GlassSurface(
            borderRadius: BorderRadius.circular(999),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
            tintColor: selected ? AppColors.accent : null,
            solidColor: selected ? AppColors.accent : context.bgPanel,
            solidBorderColor: selected ? AppColors.accent : context.border,
            showShadow: false,
            showSpecularSheen: selected,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                color: selected
                    ? (isGlass && !context.isDark
                          ? AppColors.accentDim
                          : Colors.white)
                    : context.textM,
              ),
            ),
          );
        }),
      ),
    );
  }

  Widget _localFileCard(
    BuildContext context,
    ModelController ctrl,
    String filename,
  ) {
    return GlassSurface(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      borderRadius: BorderRadius.circular(16),
      solidColor: context.bgPanel,
      solidBorderColor: context.borderFaint,
      showShadow: false,
      child: Row(
        children: [
          Icon(Icons.description_outlined, size: 18, color: context.textM),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              filename,
              style: TextStyle(fontSize: 13, color: context.text),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 8),
          GlassButton(
            onPressed: () => ctrl.loadModel(filename),
            isPrimary: true,
            color: AppColors.green,
            borderRadius: BorderRadius.circular(11),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            label: const Text(
              'Load',
              style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String text) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 11.5,
        fontWeight: FontWeight.w700,
        color: context.textD,
        letterSpacing: 0.8,
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    ModelController ctrl,
    AiModelInfo model,
  ) {
    showGlassDialog(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Delete Model File',
            style: TextStyle(
              color: ctx.text,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Delete ${model.name}? (${model.sizeGb} GB will be freed)',
            style: TextStyle(color: ctx.textM, fontSize: 14, height: 1.45),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Cancel', style: TextStyle(color: ctx.textD)),
              ),
              const SizedBox(width: 8),
              GlassButton(
                onPressed: () {
                  ctrl.deleteModel(model.filename);
                  Navigator.pop(ctx);
                },
                isPrimary: true,
                color: AppColors.red,
                borderRadius: BorderRadius.circular(12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                label: const Text('Delete'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _confirmRemoveCustom(
    BuildContext context,
    ModelController ctrl,
    AiModelInfo model,
  ) {
    showGlassDialog(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Remove Custom Model',
            style: TextStyle(
              color: ctx.text,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Remove "${model.name}" from your library?\nThis will also delete the downloaded file if any.',
            style: TextStyle(color: ctx.textM, fontSize: 14, height: 1.45),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text('Cancel', style: TextStyle(color: ctx.textD)),
              ),
              const SizedBox(width: 8),
              GlassButton(
                onPressed: () {
                  ctrl.deleteCustomModel(model);
                  Navigator.pop(ctx);
                  AppNotify.show(
                    'Removed',
                    '${model.name} removed from library.',
                  );
                },
                isPrimary: true,
                color: AppColors.red,
                borderRadius: BorderRadius.circular(12),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                label: const Text('Remove'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Pill button for the import action
class _ImportButton extends StatelessWidget {
  final ModelController ctrl;
  const _ImportButton({required this.ctrl});

  @override
  Widget build(BuildContext context) {
    return GlassButton(
      onPressed: () => _showImportOptions(context),
      isPrimary: true,
      borderRadius: BorderRadius.circular(999),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text(
        'Import',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
      ),
    );
  }

  void _showImportOptions(BuildContext context) {
    showGlassBottomSheet(
      context: context,
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: sheetCtx.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              'Import Model',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: sheetCtx.text,
              ),
            ),
            const SizedBox(height: 16),
            _importTile(
              sheetCtx,
              icon: Icons.file_open_rounded,
              color: AppColors.accentHi,
              title: 'Import .gguf File',
              subtitle: 'Select a single model file',
              onTap: () {
                Navigator.pop(sheetCtx);
                ctrl.importModelFromFile();
              },
            ),
            _importTile(
              sheetCtx,
              icon: Icons.folder_open_rounded,
              color: AppColors.green,
              title: 'Import from Folder',
              subtitle: 'Scan folder for .gguf files',
              onTap: () {
                Navigator.pop(sheetCtx);
                ctrl.importFromDirectory();
              },
            ),
            _importTile(
              sheetCtx,
              icon: Icons.link_rounded,
              color: AppColors.orange,
              title: 'Add from URL',
              subtitle: 'Download a .gguf model from a URL',
              onTap: () {
                Navigator.pop(sheetCtx);
                _showAddUrlDialog(context);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _importTile(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(icon, color: color, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
          color: context.text,
          fontSize: 15,
          fontWeight: FontWeight.w500,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: TextStyle(color: context.textD, fontSize: 12),
      ),
      onTap: onTap,
    );
  }

  void _showAddUrlDialog(BuildContext context) {
    showGlassDialog(
      context: context,
      builder: (ctx) => _AddUrlDialogContent(ctrl: ctrl),
    );
  }
}

class _AddUrlDialogContent extends StatefulWidget {
  final ModelController ctrl;

  const _AddUrlDialogContent({required this.ctrl});

  @override
  State<_AddUrlDialogContent> createState() => _AddUrlDialogContentState();
}

class _AddUrlDialogContentState extends State<_AddUrlDialogContent> {
  final _nameCtrl = TextEditingController();
  final _urlCtrl = TextEditingController();

  @override
  void dispose() {
    _nameCtrl.dispose();
    _urlCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Add Model from URL',
          style: TextStyle(
            color: context.text,
            fontSize: 17,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 16),
        TextField(
          controller: _nameCtrl,
          style: TextStyle(color: context.text, fontSize: 14),
          decoration: InputDecoration(
            labelText: 'Model Name',
            labelStyle: TextStyle(color: context.textD, fontSize: 13),
            hintText: 'e.g. Mistral 7B Uncensored',
            hintStyle: TextStyle(
              color: context.textD.withValues(alpha: 0.5),
            ),
            filled: true,
            fillColor: context.bgInput.withValues(
              alpha: isLiquidGlassActive() ? 0.65 : 1.0,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: context.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: context.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.accent),
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _urlCtrl,
          style: TextStyle(color: context.text, fontSize: 14),
          maxLines: 2,
          decoration: InputDecoration(
            labelText: 'Download URL',
            labelStyle: TextStyle(color: context.textD, fontSize: 13),
            hintText: 'https://huggingface.co/.../model.gguf',
            hintStyle: TextStyle(
              color: context.textD.withValues(alpha: 0.5),
            ),
            filled: true,
            fillColor: context.bgInput.withValues(
              alpha: isLiquidGlassActive() ? 0.65 : 1.0,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: context.border),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: context.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.accent),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('Cancel', style: TextStyle(color: context.textD)),
            ),
            const SizedBox(width: 8),
            GlassButton(
              onPressed: () {
                final name = _nameCtrl.text.trim();
                final url = _urlCtrl.text.trim();
                if (name.isEmpty || url.isEmpty) {
                  AppNotify.show(
                    'Missing Info',
                    'Please enter both name and URL.',
                    isError: true,
                  );
                  return;
                }
                if (!url.startsWith('http')) {
                  AppNotify.show(
                    'Invalid URL',
                    'URL must start with http:// or https://',
                    isError: true,
                  );
                  return;
                }
                Navigator.pop(context);
                widget.ctrl.addCustomUrlModel(name: name, url: url);
              },
              isPrimary: true,
              borderRadius: BorderRadius.circular(12),
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 10,
              ),
              label: const Text('Add Model'),
            ),
          ],
        ),
      ],
    );
  }
}
