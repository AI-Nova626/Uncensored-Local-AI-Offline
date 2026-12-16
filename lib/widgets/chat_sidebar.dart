import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';
import '../controllers/chat_controller.dart';
import 'liquid_glass.dart';

class ChatSidebar extends StatelessWidget {
  final VoidCallback onNewChat;
  final ValueChanged<String> onSelectChat;
  final ValueChanged<String> onDeleteChat;
  final bool showNewChatButton;

  const ChatSidebar({
    super.key,
    required this.onNewChat,
    required this.onSelectChat,
    required this.onDeleteChat,
    this.showNewChatButton = true,
  });

  @override
  Widget build(BuildContext context) {
    final ctrl = Get.find<ChatController>();

    return Column(
      children: [
        // Brand / New chat header
        if (showNewChatButton)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 14, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, bottom: 12),
                  child: Row(
                    children: [
                      Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          gradient: AppColors.accentGradient,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(
                          Icons.hub_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Text(
                        'Conversations',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          letterSpacing: -0.2,
                          color: context.text,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  child: GlassButton(
                    onPressed: onNewChat,
                    color: AppColors.accent,
                    icon: Icon(
                      Icons.add_rounded,
                      size: 18,
                      color: context.isDark
                          ? AppColors.accentHi
                          : AppColors.accentDim,
                    ),
                    label: Text(
                      'New Chat',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                        color: context.isDark
                            ? AppColors.accentHi
                            : AppColors.accentDim,
                      ),
                    ),
                    borderRadius: BorderRadius.circular(13),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),

        // Chat list
        Expanded(
          child: Obx(() {
            final chats = ctrl.chats;
            final activeId = ctrl.activeChatId.value;
            final isGlass = isLiquidGlassActive();

            if (chats.isEmpty) {
              return Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GlassSurface(
                      width: 50,
                      height: 50,
                      borderRadius: BorderRadius.circular(15),
                      showShadow: false,
                      child: Icon(
                        Icons.forum_outlined,
                        size: 22,
                        color: context.textD,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'No chats yet',
                      style: TextStyle(fontSize: 13, color: context.textD),
                    ),
                  ],
                ),
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              itemCount: chats.length,
              itemBuilder: (context, index) {
                final chat = chats[index];
                final isActive = chat.id == activeId;

                return Padding(
                  key: ValueKey(chat.id),
                  padding: const EdgeInsets.only(bottom: 5),
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(12),
                    child: InkWell(
                      onTap: () => onSelectChat(chat.id),
                      borderRadius: BorderRadius.circular(12),
                      hoverColor: context.bgHover,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        decoration: BoxDecoration(
                          gradient: isActive && isGlass
                              ? LinearGradient(
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                  colors: [
                                    AppColors.accent.withValues(
                                      alpha: context.isDark ? 0.24 : 0.16,
                                    ),
                                    AppColors.accentAlt.withValues(
                                      alpha: context.isDark ? 0.10 : 0.08,
                                    ),
                                  ],
                                )
                              : null,
                          color: isActive && !isGlass
                              ? AppColors.accent.withValues(
                                  alpha: context.isDark ? 0.14 : 0.10,
                                )
                              : (isGlass && !isActive
                                    ? Colors.transparent
                                    : null),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isActive
                                ? AppColors.accent.withValues(
                                    alpha: isGlass ? 0.45 : 0.32,
                                  )
                                : Colors.transparent,
                          ),
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 11,
                          vertical: 10,
                        ),
                        child: Row(
                          children: [
                            Icon(
                              isActive
                                  ? Icons.chat_bubble_rounded
                                  : Icons.chat_bubble_outline_rounded,
                              size: 14,
                              color: isActive
                                  ? (context.isDark
                                        ? AppColors.accentHi
                                        : AppColors.accentDim)
                                  : context.textD,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                chat.title,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: isActive
                                      ? FontWeight.w600
                                      : FontWeight.w400,
                                  color: isActive
                                      ? context.text
                                      : context.textM,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            // Delete button with confirmation
                            SizedBox(
                              width: 24,
                              height: 24,
                              child: IconButton(
                                onPressed: () =>
                                    _confirmDelete(context, chat.id, chat.title),
                                icon: Icon(
                                  Icons.close_rounded,
                                  size: 14,
                                  color: context.textD,
                                ),
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              },
            );
          }),
        ),

        // Footer
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: context.borderFaint)),
          ),
          child: Row(
            children: [
              Icon(Icons.lock_outline_rounded, size: 13, color: context.textD),
              const SizedBox(width: 8),
              Text(
                'Chats saved locally',
                style: TextStyle(fontSize: 11.5, color: context.textD),
              ),
            ],
          ),
        ),
      ],
    );
  }

  void _confirmDelete(BuildContext context, String chatId, String chatTitle) {
    showGlassDialog(
      context: context,
      builder: (ctx) => Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Delete Chat',
            style: TextStyle(
              color: ctx.text,
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'Delete "$chatTitle"?\nThis action cannot be undone.',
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
                  Navigator.pop(ctx);
                  onDeleteChat(chatId);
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
}
