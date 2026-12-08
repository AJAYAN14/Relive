import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../feed_controller.dart';

/// 喜欢详情页随记评论底部弹窗面板。
class LikesCommentsSheet extends StatefulWidget {
  /// 创建一个随记评论弹窗。
  const LikesCommentsSheet({
    required this.mediaId,
    required this.controller,
    super.key,
  });

  /// 目标媒体标识符。
  final int mediaId;

  /// 回顾控制器，用于读写与订阅评论增删。
  final FeedController controller;

  @override
  State<LikesCommentsSheet> createState() => _LikesCommentsSheetState();
}

class _LikesCommentsSheetState extends State<LikesCommentsSheet> {
  final TextEditingController _inputController = TextEditingController();

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  Future<void> _submitComment() async {
    final text = _inputController.text.trim();
    if (text.isEmpty) {
      return;
    }
    _inputController.clear();
    await widget.controller.addComment(widget.mediaId, text);
  }

  Future<void> _showCommentActions(int index, String text) async {
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: AppColors.reliveGray900,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (sheetContext) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.copy_rounded, color: AppColors.reliveWhite),
                title: Text(
                  l10n.feedLikesCopyComment,
                  style: const TextStyle(color: AppColors.reliveWhite),
                ),
                onTap: () => Navigator.of(sheetContext).pop('copy'),
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline_rounded,
                  color: AppColors.reliveRed500,
                ),
                title: Text(
                  l10n.feedLikesDeleteComment,
                  style: const TextStyle(color: AppColors.reliveRed500),
                ),
                onTap: () => Navigator.of(sheetContext).pop('delete'),
              ),
            ],
          ),
        );
      },
    );

    if (!mounted || action == null) {
      return;
    }

    if (action == 'copy') {
      await Clipboard.setData(ClipboardData(text: text));
      messenger.showSnackBar(
        SnackBar(content: Text(l10n.feedLikesCommentCopied)),
      );
      return;
    }

    if (action == 'delete') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.feedLikesDeleteCommentTitle),
          content: Text(l10n.feedLikesDeleteCommentMessage),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: Text(l10n.feedCancelButton),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: Text(
                l10n.feedLikesDeleteComment,
                style: const TextStyle(color: AppColors.reliveRed500),
              ),
            ),
          ],
        ),
      );
      if (confirmed == true) {
        await widget.controller.deleteComment(widget.mediaId, index);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final viewInsets = MediaQuery.viewInsetsOf(context);

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final comments = widget.controller.getComments(widget.mediaId);
        return Padding(
          padding: EdgeInsets.only(bottom: viewInsets.bottom),
          child: Container(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(context).height * 0.65,
            ),
            decoration: const BoxDecoration(
              color: AppColors.reliveGray900,
              borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: SafeArea(
              top: false,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 16,
                    ),
                    child: Row(
                      children: <Widget>[
                        Text(
                          '${l10n.feedLikesCommentsHeader} (${comments.length})',
                          style: const TextStyle(
                            color: AppColors.reliveWhite,
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1, color: AppColors.reliveGray800),
                  if (comments.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 36),
                      child: Text(
                        l10n.feedLikesCommentPlaceholder,
                        style: TextStyle(
                          color: AppColors.reliveWhite.withValues(alpha: 0.45),
                          fontSize: 14,
                        ),
                      ),
                    )
                  else
                    Flexible(
                      child: ListView.separated(
                        shrinkWrap: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                        itemCount: comments.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) {
                          final text = comments[index];
                          return InkWell(
                            key: ValueKey<String>('comment_${widget.mediaId}_$index'),
                            borderRadius: BorderRadius.circular(14),
                            onLongPress: () => _showCommentActions(index, text),
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  ClipOval(
                                    child: Image.asset(
                                      widget.controller.avatarAssetPath,
                                      width: 34,
                                      height: 34,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: <Widget>[
                                        Text(
                                          l10n.feedLikesCommentUserMe,
                                          style: TextStyle(
                                            color: AppColors.reliveWhite
                                                .withValues(alpha: 0.6),
                                            fontSize: 12,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          text,
                                          style: const TextStyle(
                                            color: AppColors.reliveWhite,
                                            fontSize: 14,
                                            height: 1.35,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: TextField(
                            controller: _inputController,
                            style: const TextStyle(color: AppColors.reliveWhite),
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _submitComment(),
                            decoration: InputDecoration(
                              hintText: l10n.feedLikesCommentPlaceholder,
                              hintStyle: TextStyle(
                                color: AppColors.reliveWhite
                                    .withValues(alpha: 0.45),
                              ),
                              filled: true,
                              fillColor: AppColors.reliveGray800,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(22),
                                borderSide: BorderSide.none,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        FilledButton(
                          onPressed: _submitComment,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.relivePrimary,
                            foregroundColor: AppColors.reliveWhite,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(22),
                            ),
                          ),
                          child: Text(l10n.feedLikesSend),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
