import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import 'package:get/get.dart';

import '../theme/app_colors.dart';
import '../controllers/chat_controller.dart';
import '../models/message_model.dart';
import '../services/llm_service.dart';
import 'liquid_glass.dart';

class ChatBubble extends StatelessWidget {
  final MessageModel message;

  /// If true, this is the last AI message and we show speed info
  final bool showSpeed;

  /// If true, this bubble actively listens to throttled streaming tokens
  /// without forcing the whole message list to rebuild.
  final bool isStreaming;

  const ChatBubble({
    super.key,
    required this.message,
    this.showSpeed = false,
    this.isStreaming = false,
  });

  @override
  Widget build(BuildContext context) {
    final isUser = message.isUser;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 600;
    final hPad = isSmall ? 14.0 : 20.0;

    if (isUser) {
      return RepaintBoundary(
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 6),
          child: Align(
            alignment: Alignment.centerRight,
            child: GlassSurface(
              constraints: BoxConstraints(
                maxWidth: isSmall ? screenWidth * 0.82 : 560,
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
                bottomLeft: Radius.circular(20),
                bottomRight: Radius.circular(6),
              ),
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 12,
              ),
              tintColor: AppColors.accent,
              solidColor: context.bgMsgUser,
              solidBorderColor: AppColors.accent.withValues(
                alpha: context.isDark ? 0.35 : 0.22,
              ),
              showShadow: false,
              child: Text(
                message.content,
                style: TextStyle(
                  fontSize: 15,
                  color: context.text,
                  height: 1.55,
                ),
              ),
            ),
          ),
        ),
      );
    }

    // Assistant message card
    return RepaintBoundary(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: hPad, vertical: 6),
        child: Align(
          alignment: Alignment.centerLeft,
          child: GlassSurface(
            width: double.infinity,
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(7),
              topRight: Radius.circular(20),
              bottomLeft: Radius.circular(20),
              bottomRight: Radius.circular(20),
            ),
            padding: const EdgeInsets.all(16),
            solidColor: context.bgMsgAi,
            solidBorderColor: context.borderFaint,
            showShadow: false,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    gradient: AppColors.accentGradient,
                    borderRadius: BorderRadius.circular(9),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.25),
                      width: 0.8,
                    ),
                  ),
                  child: const Icon(
                    Icons.hub_rounded,
                    size: 16,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(child: _buildAssistantContent(context)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAssistantContent(BuildContext context) {
    final styleSheet = MarkdownStyleSheet(
      p: TextStyle(fontSize: 15, color: context.text, height: 1.65),
      h1: TextStyle(
        fontSize: 20,
        fontWeight: FontWeight.w700,
        color: context.text,
      ),
      h2: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w600,
        color: context.text,
      ),
      h3: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: context.text,
      ),
      code: TextStyle(
        fontFamily: 'monospace',
        fontSize: 13,
        color: context.isDark
            ? const Color(0xFFE2E8F0)
            : const Color(0xFF0F172A),
        backgroundColor: context.isDark
            ? Colors.white.withValues(alpha: 0.08)
            : Colors.black.withValues(alpha: 0.06),
      ),
      codeblockDecoration: BoxDecoration(
        color: context.isDark
            ? const Color(0xCC090D14)
            : const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.border),
      ),
      codeblockPadding: const EdgeInsets.all(14),
      blockquoteDecoration: BoxDecoration(
        color: AppColors.accent.withValues(alpha: 0.08),
        borderRadius: const BorderRadius.only(
          topRight: Radius.circular(8),
          bottomRight: Radius.circular(8),
        ),
        border: const Border(
          left: BorderSide(color: AppColors.accent, width: 3),
        ),
      ),
      blockquotePadding: const EdgeInsets.symmetric(
        horizontal: 14,
        vertical: 8,
      ),
      listBullet: TextStyle(color: context.text),
      tableHead: TextStyle(
        fontWeight: FontWeight.w600,
        color: context.text,
        fontSize: 14,
      ),
      tableBody: TextStyle(color: context.text, fontSize: 14),
      tableBorder: TableBorder.all(color: context.border),
      tableCellsPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 8,
      ),
      horizontalRuleDecoration: BoxDecoration(
        border: Border(top: BorderSide(color: context.border)),
      ),
    );

    if (isStreaming) {
      final chatCtrl = Get.find<ChatController>();
      return Obx(() {
        final streamed = chatCtrl.streamedResponse.value;
        final content = streamed.isNotEmpty ? streamed : message.content;
        return _contentBody(context, content, styleSheet);
      });
    }

    return _contentBody(context, message.content, styleSheet);
  }

  _ParsedMessage _parseThinking(String raw) {
    const startTag = '<think>';
    const endTag = '</think>';
    final startIdx = raw.indexOf(startTag);
    if (startIdx == -1) {
      return _ParsedMessage(thinking: '', answer: raw, isThinking: false);
    }

    final afterStart = raw.substring(startIdx + startTag.length);
    final endIdx = afterStart.indexOf(endTag);
    if (endIdx == -1) {
      return _ParsedMessage(
        thinking: afterStart.trim(),
        answer: raw.substring(0, startIdx).trim(),
        isThinking: true,
      );
    }

    final thinking = afterStart.substring(0, endIdx).trim();
    final before = raw.substring(0, startIdx).trim();
    final after = afterStart.substring(endIdx + endTag.length).trim();
    final answer = [
      if (before.isNotEmpty) before,
      if (after.isNotEmpty) after,
    ].join('\n\n');

    return _ParsedMessage(thinking: thinking, answer: answer, isThinking: false);
  }

  Widget _contentBody(
    BuildContext context,
    String content,
    MarkdownStyleSheet styleSheet,
  ) {
    final parsed = _parseThinking(content);
    final copyText = parsed.answer.isNotEmpty ? parsed.answer : content;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (parsed.thinking.isNotEmpty || parsed.isThinking)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ThinkingBlock(
              thinking: parsed.thinking,
              isThinkingInProgress: parsed.isThinking && isStreaming,
            ),
          ),

        if (parsed.answer.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: MarkdownBody(
              data: parsed.answer,
              selectable: true,
              styleSheet: styleSheet,
            ),
          ),

        // Action row: Copy + Speed
        if (content.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Copy chip
                InkWell(
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: copyText));
                    AppNotify.toast(context, 'Copied to clipboard');
                  },
                  borderRadius: BorderRadius.circular(10),
                  child: GlassSurface(
                    borderRadius: BorderRadius.circular(10),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 5,
                    ),
                    solidColor: context.bgHover.withValues(alpha: 0.6),
                    solidBorderColor: context.borderFaint,
                    showShadow: false,
                    showSpecularSheen: false,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.copy_rounded, size: 13, color: context.textM),
                        const SizedBox(width: 5),
                        Text(
                          'Copy',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w500,
                            color: context.textM,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Speed indicator (on the last AI message)
                if (showSpeed)
                  Obx(() {
                    final llm = Get.find<LlmService>();
                    final speed = llm.isGenerating.value
                        ? llm.tokensPerSecond.value
                        : llm.lastGenerationSpeed.value;
                    if (speed <= 0) return const SizedBox.shrink();
                    return GlassSurface(
                      borderRadius: BorderRadius.circular(10),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      tintColor: AppColors.accent,
                      solidColor: AppColors.accent.withValues(alpha: 0.1),
                      solidBorderColor: AppColors.accent.withValues(
                        alpha: 0.25,
                      ),
                      showShadow: false,
                      showSpecularSheen: false,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.speed_rounded,
                            size: 13,
                            color: AppColors.accentHi,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${speed.toStringAsFixed(1)} t/s',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: context.isDark
                                  ? AppColors.accentHi
                                  : AppColors.accentDim,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
      ],
    );
  }
}

class _ParsedMessage {
  final String thinking;
  final String answer;
  final bool isThinking;

  const _ParsedMessage({
    required this.thinking,
    required this.answer,
    required this.isThinking,
  });
}

class _ThinkingBlock extends StatefulWidget {
  final String thinking;
  final bool isThinkingInProgress;

  const _ThinkingBlock({
    required this.thinking,
    required this.isThinkingInProgress,
  });

  @override
  State<_ThinkingBlock> createState() => _ThinkingBlockState();
}

class _ThinkingBlockState extends State<_ThinkingBlock> {
  bool _expanded = false;
  bool _userToggled = false;

  @override
  void initState() {
    super.initState();
    _expanded = widget.isThinkingInProgress;
  }

  @override
  void didUpdateWidget(covariant _ThinkingBlock oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_userToggled &&
        oldWidget.isThinkingInProgress != widget.isThinkingInProgress) {
      _expanded = widget.isThinkingInProgress;
    }
  }

  @override
  Widget build(BuildContext context) {
    return GlassSurface(
      borderRadius: BorderRadius.circular(14),
      solidColor: context.bg,
      solidBorderColor: context.borderFaint,
      showShadow: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              setState(() {
                _userToggled = true;
                _expanded = !_expanded;
              });
            },
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              child: Row(
                children: [
                  Icon(
                    Icons.psychology_outlined,
                    size: 15,
                    color: widget.isThinkingInProgress
                        ? AppColors.accentHi
                        : context.textM,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    widget.isThinkingInProgress
                        ? 'Thinking...'
                        : 'Thought process',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: widget.isThinkingInProgress
                          ? (context.isDark
                                ? AppColors.accentHi
                                : AppColors.accentDim)
                          : context.textM,
                    ),
                  ),
                  const Spacer(),
                  Icon(
                    _expanded ? Icons.expand_less : Icons.expand_more,
                    size: 16,
                    color: context.textD,
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 200),
            curve: Curves.easeOutCubic,
            child: !_expanded || widget.thinking.isEmpty
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                    child: SelectableText(
                      widget.thinking,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.5,
                        color: context.textD,
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
