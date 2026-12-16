import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';
import '../controllers/chat_controller.dart';
import '../controllers/model_controller.dart';
import '../controllers/theme_controller.dart';
import '../services/llm_service.dart';
import '../widgets/chat_sidebar.dart';
import '../widgets/chat_bubble.dart';
import '../widgets/typing_indicator.dart';
import '../widgets/liquid_glass.dart';
import 'model_library_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _chatCtrl = Get.find<ChatController>();
  final _modelCtrl = Get.find<ModelController>();
  final _llm = Get.find<LlmService>();
  final _themeCtrl = Get.find<ThemeController>();
  final _msgController = TextEditingController();
  final _scrollController = ScrollController();

  bool _sidebarOpen = true;
  bool _autoScrollToBottom = true;
  bool _scrollScheduled = false;
  String? _lastRenderedChatId;
  Worker? _streamScrollWorker;

  // Android bottom nav index: 0=Chat, 1=Models, 2=Settings
  int _mobileTabIndex = 0;

  // Scaffold key for drawer
  final GlobalKey<ScaffoldState> _mobileScaffoldKey =
      GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_handleChatScroll);
    _streamScrollWorker = ever(_chatCtrl.streamedResponse, (_) {
      _scrollToBottom(instant: true);
    });
  }

  @override
  void dispose() {
    _streamScrollWorker?.dispose();
    _scrollController.removeListener(_handleChatScroll);
    _scrollController.dispose();
    _msgController.dispose();
    super.dispose();
  }

  void _handleChatScroll() {
    if (!_scrollController.hasClients) return;
    _autoScrollToBottom = _isNearBottom();
  }

  bool _isNearBottom() {
    if (!_scrollController.hasClients) return true;
    final position = _scrollController.position;
    return position.maxScrollExtent - position.pixels <= 120;
  }

  void _scrollToBottom({bool force = false, bool instant = false}) {
    if (!force && !_autoScrollToBottom) return;
    if (_scrollScheduled && !force) return;

    _scrollScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollScheduled = false;
      if (!_scrollController.hasClients) return;
      if (!force && !_autoScrollToBottom) return;

      final maxExtent = _scrollController.position.maxScrollExtent;
      if (instant) {
        if ((_scrollController.position.pixels - maxExtent).abs() > 1) {
          _scrollController.jumpTo(maxExtent);
        }
      } else {
        _scrollController.animateTo(
          maxExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _send() {
    final text = _msgController.text.trim();
    if (text.isEmpty) return;

    if (_chatCtrl.activeChat == null) {
      _chatCtrl.newChat();
    }

    _msgController.clear();
    _autoScrollToBottom = true;
    _chatCtrl.sendMessage(
      text,
      modelFilename: _modelCtrl.selectedModelFilename.value,
    );
    _scrollToBottom(force: true);
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isTablet = width >= 768;

    return Stack(
      children: [
        if (isTablet) _buildTabletLayout() else _buildPhoneLayout(),
        // ── Global model loading overlay ──
        _buildLoadingOverlay(),
      ],
    );
  }

  Widget _buildLoadingOverlay() {
    return Obx(() {
      final visible = _modelCtrl.isImportingModel.value;
      if (!visible) return const SizedBox.shrink();

      final isGlass = isLiquidGlassActive();
      final progress = _modelCtrl.loadingProgress.value;
      final percent = (progress * 100).clamp(0, 100).toInt();
      final msg = _modelCtrl.loadingStatusMsg.value;
      final filename = _modelCtrl.loadingModelFilename.value ?? 'Model';

      final displayName = filename.endsWith('.gguf')
          ? filename.substring(0, filename.length - 5)
          : filename;

      Widget backdrop = Container(
        color: Colors.black.withValues(alpha: 0.56),
        child: Center(
          child: GlassSurface(
            blur: true,
            blurSigma: 20,
            margin: const EdgeInsets.symmetric(horizontal: 34),
            padding: const EdgeInsets.all(28),
            borderRadius: BorderRadius.circular(26),
            glassBorderColor: AppColors.accent.withValues(alpha: 0.45),
            solidColor: context.bgPanel,
            solidBorderColor: AppColors.accent.withValues(alpha: 0.38),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Circular progress
                SizedBox(
                  width: 82,
                  height: 82,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 82,
                        height: 82,
                        child: CircularProgressIndicator(
                          value:
                              progress <= 0 ? null : progress.clamp(0.0, 1.0),
                          strokeWidth: 5,
                          backgroundColor: context.border,
                          valueColor: const AlwaysStoppedAnimation(
                            AppColors.accentHi,
                          ),
                        ),
                      ),
                      if (percent > 0)
                        Text(
                          '$percent%',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w700,
                            color: context.text,
                          ),
                        ),
                      if (percent <= 0)
                        Icon(
                          Icons.hourglass_empty_rounded,
                          size: 24,
                          color: context.textD,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // Model name
                Text(
                  displayName,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: context.text,
                  ),
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8),

                // Status message
                Text(
                  msg.isNotEmpty ? msg : 'Importing file...',
                  style: TextStyle(fontSize: 12.5, color: context.textM),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),

                // Hint for large models
                if (progress == 0)
                  Text(
                    'Large models (5GB+) take about 30-50 seconds for Android to process. Please wait.',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: context.textD,
                      fontStyle: FontStyle.italic,
                    ),
                    textAlign: TextAlign.center,
                  ),
                const SizedBox(height: 20),

                // Cancel button
                SizedBox(
                  width: double.infinity,
                  child: GlassButton(
                    onPressed: () => _modelCtrl.cancelImport(),
                    color: AppColors.red,
                    icon: const Icon(Icons.close_rounded, size: 16),
                    label: const Text('Cancel'),
                    borderRadius: BorderRadius.circular(13),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

      if (isGlass) {
        backdrop = BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
          child: backdrop,
        );
      }

      return Material(color: Colors.transparent, child: backdrop);
    });
  }

  // ═══════════════════════════════════════════════════════════════
  // ANDROID PHONE LAYOUT — Bottom nav with 3 tabs + drawer
  // ═══════════════════════════════════════════════════════════════
  Widget _buildPhoneLayout() {
    return GlassBackdrop(
      child: Scaffold(
        key: _mobileScaffoldKey,
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: true,
        // ── Left drawer for chat history ──
        drawer: Drawer(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: GlassSurface(
            blur: true,
            blurSigma: 20,
            borderRadius: const BorderRadius.horizontal(
              right: Radius.circular(26),
            ),
            solidColor: context.bgSidebar,
            solidBorderColor: context.borderFaint,
            child: SafeArea(
              child: Column(
                children: [
                  // Drawer header
                  Container(
                    padding: const EdgeInsets.fromLTRB(16, 16, 12, 14),
                    decoration: BoxDecoration(
                      border: Border(
                        bottom: BorderSide(color: context.borderFaint),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            gradient: AppColors.accentGradient,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.hub_rounded,
                            size: 18,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'Chat History',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: context.text,
                          ),
                        ),
                        const Spacer(),
                        // New chat button in drawer header
                        IconButton(
                          icon: Icon(
                            Icons.edit_square,
                            size: 20,
                            color: context.textM,
                          ),
                          onPressed: () {
                            _chatCtrl.newChat();
                            Navigator.pop(context); // close drawer
                          },
                          tooltip: 'New Chat',
                        ),
                      ],
                    ),
                  ),
                  // Chat list
                  Expanded(
                    child: ChatSidebar(
                      onNewChat: () {
                        _chatCtrl.newChat();
                        Navigator.pop(context);
                      },
                      onSelectChat: (id) {
                        _chatCtrl.switchChat(id);
                        Navigator.pop(context);
                      },
                      onDeleteChat: (id) => _chatCtrl.deleteChat(id),
                      showNewChatButton: false,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        body: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _mobileTabIndex,
            children: [
              // Tab 0: Chat
              _buildPhoneChatTab(),
              // Tab 1: Models
              const ModelLibraryScreen(embedded: true),
              // Tab 2: Settings
              const SettingsScreen(embedded: true),
            ],
          ),
        ),
        bottomNavigationBar: _buildPhoneBottomNav(),
      ),
    );
  }

  Widget _buildPhoneBottomNav() {
    return Obx(() {
      final isGlass = isLiquidGlassActive();

      if (!isGlass) {
        return Container(
          decoration: BoxDecoration(
            color: context.bgPanel,
            border: Border(top: BorderSide(color: context.borderFaint)),
          ),
          child: NavigationBar(
            selectedIndex: _mobileTabIndex,
            onDestinationSelected: (i) => setState(() => _mobileTabIndex = i),
            backgroundColor: Colors.transparent,
            elevation: 0,
            indicatorColor: AppColors.accent.withValues(alpha: 0.16),
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            height: 66,
            destinations: [
              NavigationDestination(
                icon: Icon(Icons.forum_outlined, color: context.textM),
                selectedIcon: Icon(
                  Icons.forum_rounded,
                  color: context.isDark ? AppColors.accentHi : AppColors.accent,
                ),
                label: 'Chat',
              ),
              NavigationDestination(
                icon: Icon(Icons.layers_outlined, color: context.textM),
                selectedIcon: Icon(
                  Icons.layers_rounded,
                  color: context.isDark ? AppColors.accentHi : AppColors.accent,
                ),
                label: 'Models',
              ),
              NavigationDestination(
                icon: Icon(Icons.tune_outlined, color: context.textM),
                selectedIcon: Icon(
                  Icons.tune_rounded,
                  color: context.isDark ? AppColors.accentHi : AppColors.accent,
                ),
                label: 'Settings',
              ),
            ],
          ),
        );
      }

      // Floating Liquid Glass capsule navigation bar
      final bottomPad = MediaQuery.of(context).padding.bottom;
      return Padding(
        padding: EdgeInsets.fromLTRB(14, 4, 14, bottomPad + 10),
        child: GlassSurface(
          blur: true,
          blurSigma: 20,
          borderRadius: BorderRadius.circular(26),
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
          child: Row(
            children: [
              _glassNavItem(
                index: 0,
                icon: Icons.forum_outlined,
                activeIcon: Icons.forum_rounded,
                label: 'Chat',
              ),
              _glassNavItem(
                index: 1,
                icon: Icons.layers_outlined,
                activeIcon: Icons.layers_rounded,
                label: 'Models',
              ),
              _glassNavItem(
                index: 2,
                icon: Icons.tune_outlined,
                activeIcon: Icons.tune_rounded,
                label: 'Settings',
              ),
            ],
          ),
        ),
      );
    });
  }

  Widget _glassNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
  }) {
    final selected = _mobileTabIndex == index;
    final activeColor =
        context.isDark ? AppColors.accentHi : AppColors.accentDim;

    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _mobileTabIndex = index),
        borderRadius: BorderRadius.circular(20),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            gradient: selected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.accent.withValues(
                        alpha: context.isDark ? 0.28 : 0.18,
                      ),
                      AppColors.accentAlt.withValues(
                        alpha: context.isDark ? 0.14 : 0.10,
                      ),
                    ],
                  )
                : null,
            border: Border.all(
              color: selected
                  ? AppColors.accent.withValues(alpha: 0.42)
                  : Colors.transparent,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? activeIcon : icon,
                size: 21,
                color: selected ? activeColor : context.textM,
              ),
              const SizedBox(height: 3),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? activeColor : context.textM,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPhoneChatTab() {
    return Column(
      children: [
        // Top bar — minimal with SafeArea for status bar
        SafeArea(
          bottom: false,
          child: _buildPhoneTopBar(),
        ),
        // Model loading progress banner with smooth reveal
        Obx(() {
          final isLoading = _modelCtrl.isLoadingModel.value;
          final progress = _modelCtrl.loadingProgress.value;
          final percent = (progress * 100).clamp(0, 100).toInt();
          final msg = _modelCtrl.loadingStatusMsg.value;
          return AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            child: !isLoading
                ? const SizedBox.shrink()
                : GlassSurface(
                    margin: const EdgeInsets.fromLTRB(12, 6, 12, 2),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    tintColor: AppColors.orange,
                    solidColor: AppColors.orange.withValues(alpha: 0.10),
                    solidBorderColor: AppColors.orange.withValues(alpha: 0.28),
                    showShadow: false,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                valueColor: AlwaysStoppedAnimation(
                                  AppColors.orange,
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                msg.isNotEmpty ? msg : 'Loading model...',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: context.text,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.orange.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                '$percent%',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.orange,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: progress.clamp(0.0, 1.0),
                            minHeight: 4,
                            backgroundColor: context.border,
                            valueColor: const AlwaysStoppedAnimation(
                              AppColors.orange,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
          );
        }),
        // Chat area
        Expanded(child: _buildChatArea()),
      ],
    );
  }

  Widget _buildPhoneTopBar() {
    return Obx(() {
      final isGlass = isLiquidGlassActive();
      return GlassSurface(
        blur: true,
        blurSigma: 18,
        height: 56,
        margin: isGlass
            ? const EdgeInsets.fromLTRB(12, 8, 12, 4)
            : EdgeInsets.zero,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        borderRadius: isGlass ? BorderRadius.circular(20) : BorderRadius.zero,
        solidColor: context.bgPanel,
        solidBorderColor: context.borderFaint,
        showShadow: isGlass,
        child: Row(
          children: [
            // Sidebar / history button — opens drawer from left
            IconButton(
              icon: Icon(Icons.menu_rounded, size: 22, color: context.textM),
              onPressed: () => _mobileScaffoldKey.currentState?.openDrawer(),
              tooltip: 'Chat History',
            ),

            // Model selector pill dropdown
            Expanded(
              child: Center(
                child: Obx(() {
                  final fname = _modelCtrl.selectedModelFilename.value;
                  final info = fname != null
                      ? _modelCtrl.getModelInfo(fname)
                      : null;
                  final loaded = _llm.isLoaded.value;
                  final isLoading = _llm.isLoadingModel.value;
                  final label = isLoading
                      ? 'Loading...'
                      : loaded
                      ? (info?.name ?? fname ?? 'Model')
                      : 'No model selected';

                  return InkWell(
                    onTap: () => _showModelPicker(context),
                    borderRadius: BorderRadius.circular(999),
                    child: GlassSurface(
                      borderRadius: BorderRadius.circular(999),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      solidColor: context.bg,
                      solidBorderColor: context.border,
                      showShadow: false,
                      showSpecularSheen: false,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            margin: const EdgeInsets.only(right: 7),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: isLoading
                                  ? AppColors.orange
                                  : loaded
                                  ? AppColors.green
                                  : AppColors.red,
                            ),
                          ),
                          Flexible(
                            child: Text(
                              label,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: loaded
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                                color: loaded ? context.text : context.textM,
                              ),
                              overflow: TextOverflow.ellipsis,
                              maxLines: 1,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Icon(
                            Icons.keyboard_arrow_down_rounded,
                            size: 17,
                            color: context.textM,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),

            // New chat button — on the right
            IconButton(
              icon: Icon(Icons.edit_square, size: 20, color: context.textM),
              onPressed: () => _chatCtrl.newChat(),
              tooltip: 'New Chat',
            ),
          ],
        ),
      );
    });
  }

  void _showModelPicker(BuildContext context) {
    final downloaded = _modelCtrl.downloadedModels;
    if (downloaded.isEmpty) {
      // No models — nudge user to Models tab
      setState(() => _mobileTabIndex = 1);
      return;
    }

    showGlassBottomSheet(
      context: context,
      builder: (sheetCtx) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Drag handle
            Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(
                color: sheetCtx.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 18),
              child: Row(
                children: [
                  Text(
                    'Select Model',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: sheetCtx.text,
                    ),
                  ),
                  const Spacer(),
                  // Unload button if model is loaded
                  Obx(() {
                    if (_llm.isLoaded.value) {
                      return TextButton.icon(
                        onPressed: () {
                          _modelCtrl.unloadCurrentModel();
                          Navigator.pop(sheetCtx);
                        },
                        icon: const Icon(
                          Icons.eject_rounded,
                          size: 16,
                          color: AppColors.orange,
                        ),
                        label: const Text(
                          'Unload',
                          style: TextStyle(
                            fontSize: 13,
                            color: AppColors.orange,
                          ),
                        ),
                      );
                    }
                    return const SizedBox.shrink();
                  }),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(sheetCtx);
                      setState(() => _mobileTabIndex = 1);
                    },
                    child: Text(
                      'Browse All',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: sheetCtx.isDark
                            ? AppColors.accentHi
                            : AppColors.accent,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            // Model list
            ...downloaded.map((filename) {
              final info = _modelCtrl.getModelInfo(filename);
              final isActive =
                  _modelCtrl.selectedModelFilename.value == filename &&
                  _llm.isLoaded.value;
              final isLoading =
                  _modelCtrl.loadingModelFilename.value == filename;
              return Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 3,
                ),
                child: GlassSurface(
                  borderRadius: BorderRadius.circular(14),
                  tintColor: isActive ? AppColors.green : null,
                  solidColor: isActive
                      ? AppColors.green.withValues(alpha: 0.08)
                      : sheetCtx.bg,
                  solidBorderColor: sheetCtx.borderFaint,
                  showShadow: false,
                  child: ListTile(
                    dense: true,
                    leading: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isActive
                            ? AppColors.green.withValues(alpha: 0.15)
                            : isLoading
                            ? AppColors.orange.withValues(alpha: 0.15)
                            : sheetCtx.bgHover,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: isLoading
                          ? const Padding(
                              padding: EdgeInsets.all(9),
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.orange,
                              ),
                            )
                          : Icon(
                              isActive
                                  ? Icons.check_rounded
                                  : Icons.smart_toy_outlined,
                              size: 17,
                              color: isActive
                                  ? AppColors.green
                                  : sheetCtx.textM,
                            ),
                    ),
                    title: Text(
                      info?.name ?? filename,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight:
                            isActive ? FontWeight.w600 : FontWeight.w400,
                        color: sheetCtx.text,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    subtitle: info != null
                        ? Text(
                            '${info.sizeGb} GB • Min ${info.minRamGb} GB RAM',
                            style: TextStyle(
                              fontSize: 11,
                              color: sheetCtx.textD,
                            ),
                          )
                        : null,
                    trailing: isActive
                        ? const Text(
                            'Active',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.green,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        : isLoading
                        ? const Text(
                            'Loading...',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.orange,
                              fontWeight: FontWeight.w600,
                            ),
                          )
                        : null,
                    onTap: () {
                      Navigator.pop(sheetCtx);
                      if (!isActive && !isLoading) {
                        _modelCtrl.loadModel(filename);
                      }
                    },
                  ),
                ),
              );
            }),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  // ANDROID TABLET / FOLDABLE LAYOUT — Sidebar + Top bar
  // ═══════════════════════════════════════════════════════════════
  Widget _buildTabletLayout() {
    return GlassBackdrop(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Row(
            children: [
              // Smooth collapsible sidebar
              Obx(() {
                final isGlass = isLiquidGlassActive();
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  width: _sidebarOpen ? 276 : 0,
                  margin: _sidebarOpen && isGlass
                      ? const EdgeInsets.fromLTRB(12, 10, 0, 10)
                      : EdgeInsets.zero,
                  clipBehavior: Clip.hardEdge,
                  decoration: const BoxDecoration(),
                  child: !_sidebarOpen
                      ? const SizedBox.shrink()
                      : GlassSurface(
                          blur: true,
                          blurSigma: 18,
                          borderRadius: isGlass
                              ? BorderRadius.circular(22)
                              : BorderRadius.zero,
                          solidColor: context.bgSidebar,
                          solidBorderColor: context.borderFaint,
                          showShadow: isGlass,
                          child: ChatSidebar(
                            onNewChat: () => _chatCtrl.newChat(),
                            onSelectChat: (id) => _chatCtrl.switchChat(id),
                            onDeleteChat: (id) => _chatCtrl.deleteChat(id),
                          ),
                        ),
                );
              }),

              // Main content
              Expanded(
                child: Column(
                  children: [
                    _buildTabletTopBar(),
                    Expanded(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 840),
                          child: _buildChatArea(),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTabletTopBar() {
    return Obx(() {
      final isGlass = isLiquidGlassActive();
      return GlassSurface(
        blur: true,
        blurSigma: 18,
        height: 58,
        margin: isGlass
            ? const EdgeInsets.fromLTRB(12, 10, 12, 4)
            : EdgeInsets.zero,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        borderRadius: isGlass ? BorderRadius.circular(20) : BorderRadius.zero,
        solidColor: context.bgPanel,
        solidBorderColor: context.borderFaint,
        showShadow: isGlass,
        child: Row(
          children: [
            // Sidebar toggle
            IconButton(
              icon: Icon(
                _sidebarOpen
                    ? Icons.view_sidebar_rounded
                    : Icons.view_sidebar_outlined,
                size: 20,
                color: context.textM,
              ),
              onPressed: () => setState(() => _sidebarOpen = !_sidebarOpen),
              tooltip: 'Toggle sidebar',
            ),

            const SizedBox(width: 8),

            // Model selector pill dropdown
            Obx(() {
              final fname = _modelCtrl.selectedModelFilename.value;
              final info =
                  fname != null ? _modelCtrl.getModelInfo(fname) : null;
              final loaded = _llm.isLoaded.value;
              return InkWell(
                onTap: () => Get.toNamed('/models'),
                borderRadius: BorderRadius.circular(999),
                child: GlassSurface(
                  borderRadius: BorderRadius.circular(999),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 13,
                    vertical: 7,
                  ),
                  solidColor: context.bg,
                  solidBorderColor: context.border,
                  showShadow: false,
                  showSpecularSheen: false,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.layers_outlined,
                        size: 15,
                        color: loaded
                            ? (context.isDark
                                  ? AppColors.accentHi
                                  : AppColors.accent)
                            : context.textM,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        info?.name ?? (fname ?? 'Select Model'),
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: context.text,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 18,
                        color: context.textM,
                      ),
                    ],
                  ),
                ),
              );
            }),

            const Spacer(),

            // Engine status pill
            Obx(
              () => GlassSurface(
                borderRadius: BorderRadius.circular(999),
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 6,
                ),
                solidColor: context.bg,
                solidBorderColor: context.borderFaint,
                showShadow: false,
                showSpecularSheen: false,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: _llm.isLoadingModel.value
                            ? AppColors.orange
                            : _llm.isLoaded.value
                            ? AppColors.green
                            : AppColors.red,
                      ),
                    ),
                    const SizedBox(width: 7),
                    Text(
                      _llm.isLoadingModel.value
                          ? 'Loading... ${(_llm.loadingProgress.value * 100).toInt()}%'
                          : _llm.isLoaded.value
                          ? 'Ready'
                          : 'No Model',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: context.textM,
                      ),
                    ),
                    if (_llm.isLoaded.value && !_llm.isLoadingModel.value) ...[
                      const SizedBox(width: 8),
                      InkWell(
                        onTap: () => _modelCtrl.unloadCurrentModel(),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.orange.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.eject_rounded,
                                size: 13,
                                color: AppColors.orange,
                              ),
                              SizedBox(width: 3),
                              Text(
                                'Unload',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: AppColors.orange,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                    if (_llm.isGenerating.value) ...[
                      const SizedBox(width: 10),
                      Text(
                        '${_llm.tokensPerSecond.value.toStringAsFixed(1)} t/s',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: context.isDark
                              ? AppColors.accentHi
                              : AppColors.accentDim,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            const SizedBox(width: 8),

            // Theme toggle
            Obx(
              () => IconButton(
                icon: Icon(
                  _themeCtrl.isDarkMode
                      ? Icons.light_mode_outlined
                      : Icons.dark_mode_outlined,
                  size: 20,
                  color: context.textM,
                ),
                onPressed: () => _themeCtrl.toggleTheme(),
                tooltip: 'Toggle theme',
              ),
            ),

            // Settings
            IconButton(
              icon: Icon(Icons.tune_rounded, size: 20, color: context.textM),
              onPressed: () => Get.toNamed('/settings'),
              tooltip: 'Settings',
            ),
          ],
        ),
      );
    });
  }

  // ═══════════════════════════════════════════════════════════════
  // SHARED — Chat area used by both layouts
  // ═══════════════════════════════════════════════════════════════
  Widget _buildChatArea() {
    return Column(
      children: [
        Expanded(
          child: Obx(() {
            final chat = _chatCtrl.activeChat;
            final isGenerating = _chatCtrl.isGenerating.value;

            if (chat == null || chat.messages.isEmpty) {
              return _buildWelcome();
            }

            if (_lastRenderedChatId != chat.id) {
              _lastRenderedChatId = chat.id;
              _autoScrollToBottom = true;
              _scrollToBottom(force: true, instant: true);
            } else {
              _scrollToBottom(instant: isGenerating);
            }

            return ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(vertical: 14),
              itemCount: chat.messages.length + (isGenerating ? 1 : 0),
              itemBuilder: (context, index) {
                if (index < chat.messages.length) {
                  final msg = chat.messages[index];
                  final isLastMsg = index == chat.messages.length - 1;
                  final isLastAi = msg.isAssistant && isLastMsg;
                  return ChatBubble(
                    key: ValueKey('${chat.id}-$index'),
                    message: msg,
                    showSpeed: isLastAi,
                    isStreaming: isGenerating && isLastAi,
                  );
                }
                return const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TypingIndicator(),
                  ),
                );
              },
            );
          }),
        ),

        _buildInputArea(),
      ],
    );
  }

  Widget _buildWelcome() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: GlassSurface(
          constraints: const BoxConstraints(maxWidth: 420),
          padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 34),
          borderRadius: BorderRadius.circular(26),
          solidColor: context.bgPanel,
          solidBorderColor: context.borderFaint,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 62,
                height: 62,
                decoration: BoxDecoration(
                  gradient: AppColors.accentGradient,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.25),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.accent.withValues(alpha: 0.30),
                      blurRadius: 22,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.hub_rounded,
                  size: 32,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 22),
              Text(
                'How can I help you?',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  color: context.text,
                ),
              ),
              const SizedBox(height: 12),
              Obx(
                () => GlassSurface(
                  borderRadius: BorderRadius.circular(999),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  tintColor: _llm.isLoaded.value ? AppColors.green : null,
                  solidColor: _llm.isLoaded.value
                      ? AppColors.green.withValues(alpha: 0.10)
                      : context.bg,
                  solidBorderColor: _llm.isLoaded.value
                      ? AppColors.green.withValues(alpha: 0.3)
                      : context.border,
                  showShadow: false,
                  showSpecularSheen: false,
                  child: Text(
                    _llm.isLoaded.value
                        ? 'Type a message below to get started.'
                        : 'Select a model first to begin chatting.',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: _llm.isLoaded.value
                          ? AppColors.green
                          : context.textM,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInputArea() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 6, 14, 10),
      child: GlassSurface(
        blur: true,
        blurSigma: 16,
        borderRadius: BorderRadius.circular(24),
        solidColor: context.bgInput,
        solidBorderColor: context.border,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            // Text field
            Expanded(
              child: TextField(
                controller: _msgController,
                maxLines: 5,
                minLines: 1,
                textInputAction: TextInputAction.newline,
                style: TextStyle(
                  fontSize: 15,
                  color: context.text,
                  height: 1.45,
                ),
                decoration: InputDecoration(
                  hintText: 'Ask anything...',
                  hintStyle: TextStyle(color: context.textD),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.fromLTRB(20, 14, 10, 14),
                ),
                onSubmitted: (_) => _send(),
              ),
            ),

            // Send / Stop with smooth animated switch
            Padding(
              padding: const EdgeInsets.only(right: 8, bottom: 7),
              child: Obx(
                () => AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  transitionBuilder: (child, anim) =>
                      ScaleTransition(scale: anim, child: child),
                  child: _chatCtrl.isGenerating.value
                      ? _circleButton(
                          key: const ValueKey('stop'),
                          icon: Icons.stop_rounded,
                          color: AppColors.red,
                          onTap: _chatCtrl.stopGeneration,
                          tooltip: 'Stop',
                        )
                      : _circleButton(
                          key: const ValueKey('send'),
                          icon: Icons.arrow_upward_rounded,
                          gradient: AppColors.accentGradient,
                          onTap: _send,
                          tooltip: 'Send',
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _circleButton({
    Key? key,
    required IconData icon,
    Color? color,
    Gradient? gradient,
    required VoidCallback onTap,
    required String tooltip,
  }) {
    return KeyedSubtree(
      key: key,
      child: Obx(() {
        final isGlass = isLiquidGlassActive();
        return Tooltip(
          message: tooltip,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(15),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: gradient == null ? color : null,
                gradient: gradient,
                borderRadius: BorderRadius.circular(15),
                border: isGlass
                    ? Border.all(
                        color: Colors.white.withValues(alpha: 0.28),
                        width: 0.9,
                      )
                    : null,
              ),
              child: Icon(icon, size: 20, color: Colors.white),
            ),
          ),
        );
      }),
    );
  }
}
