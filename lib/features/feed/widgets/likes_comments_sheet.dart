import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final messenger = ScaffoldMessenger.of(context);
    final action = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints:
                const BoxConstraints(maxWidth: AppBreakpoints.modalMaxWidth),
            child: Container(
              decoration: BoxDecoration(
                color: semantic.surfaceElevated,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(AppRadius.md),
                ),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    ListTile(
                      leading: Icon(
                        Icons.copy_rounded,
                        color: semantic.textPrimary,
                      ),
                      title: Text(
                        l10n.feedLikesCopyComment,
                        style: textTheme.bodyLarge?.copyWith(
                          color: semantic.textPrimary,
                        ),
                      ),
                      onTap: () => Navigator.of(sheetContext).pop('copy'),
                    ),
                    ListTile(
                      leading: Icon(
                        Icons.delete_outline_rounded,
                        color: semantic.danger,
                      ),
                      title: Text(
                        l10n.feedLikesDeleteComment,
                        style: textTheme.bodyLarge?.copyWith(
                          color: semantic.danger,
                        ),
                      ),
                      onTap: () => Navigator.of(sheetContext).pop('delete'),
                    ),
                  ],
                ),
              ),
            ),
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
              child: Text(
                l10n.feedCancelButton,
                style: TextStyle(color: semantic.textSecondary),
              ),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: FilledButton.styleFrom(
                backgroundColor: semantic.danger,
                foregroundColor: Colors.white,
              ),
              child: Text(l10n.feedLikesDeleteComment),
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
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final viewInsets = MediaQuery.viewInsetsOf(context);
    final isZh = Localizations.localeOf(context).languageCode.startsWith('zh');

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final comments = widget.controller.getComments(widget.mediaId);
        final headerText = isZh
            ? '${comments.length} ${l10n.feedLikesCommentsHeader}'
            : '${l10n.feedLikesCommentsHeader} (${comments.length})';

        return Padding(
          padding: EdgeInsets.only(bottom: viewInsets.bottom),
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: AppBreakpoints.modalMaxWidth,
                maxHeight: MediaQuery.sizeOf(context).height * 0.65,
              ),
              child: Container(
                decoration: BoxDecoration(
                  color: semantic.surfaceElevated,
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(AppRadius.md),
                  ),
                ),
                child: SafeArea(
                  top: false,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: AppSpacing.lg,
                          vertical: AppSpacing.md,
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Text(
                                headerText,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.tabular(
                                  textTheme.titleMedium?.copyWith(
                                    color: semantic.textPrimary,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      if (comments.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: AppSpacing.xxl,
                          ),
                          child: Text(
                            l10n.feedLikesCommentPlaceholder,
                            textAlign: TextAlign.center,
                            style: textTheme.bodyMedium?.copyWith(
                              color: semantic.textSecondary,
                            ),
                          ),
                        )
                      else
                        Flexible(
                          child: ListView.separated(
                            shrinkWrap: true,
                            padding: const EdgeInsets.symmetric(
                              horizontal: AppSpacing.md,
                              vertical: AppSpacing.sm,
                            ),
                            itemCount: comments.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: AppSpacing.xs),
                            itemBuilder: (context, index) {
                              final text = comments[index];
                              return InkWell(
                                key: ValueKey<String>(
                                  'comment_${widget.mediaId}_$index',
                                ),
                                borderRadius: AppRadius.smAll,
                                onLongPress: () =>
                                    _showCommentActions(index, text),
                                child: Padding(
                                  padding: const EdgeInsets.all(AppSpacing.xs),
                                  child: Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      ClipOval(
                                        child: Image.asset(
                                          widget.controller.avatarAssetPath,
                                          width: 34,
                                          height: 34,
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                                      const SizedBox(width: AppSpacing.sm),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              l10n.feedLikesCommentUserMe,
                                              style: textTheme.labelMedium
                                                  ?.copyWith(
                                                color: semantic.textSecondary,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              text,
                                              style: textTheme.bodyMedium
                                                  ?.copyWith(
                                                color: semantic.textPrimary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () =>
                                            _showCommentActions(index, text),
                                        icon: Icon(
                                          Icons.more_horiz_rounded,
                                          color: semantic.textSecondary,
                                        ),
                                        tooltip: l10n.feedLikesDeleteComment,
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(
                          AppSpacing.md,
                          AppSpacing.xs,
                          AppSpacing.md,
                          AppSpacing.md,
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: TextField(
                                controller: _inputController,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: semantic.textPrimary,
                                ),
                                textInputAction: TextInputAction.send,
                                onSubmitted: (_) => _submitComment(),
                                decoration: InputDecoration(
                                  hintText: l10n.feedLikesCommentPlaceholder,
                                  hintStyle: textTheme.bodyMedium?.copyWith(
                                    color: semantic.textSecondary,
                                  ),
                                  filled: true,
                                  fillColor: semantic.surfaceMuted,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: AppSpacing.md,
                                    vertical: 10,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius:
                                        BorderRadius.circular(AppRadius.pill),
                                    borderSide: BorderSide.none,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: AppSpacing.sm),
                            FilledButton(
                              onPressed: _submitComment,
                              style: FilledButton.styleFrom(
                                backgroundColor: semantic.accent,
                                foregroundColor: semantic.onAccent,
                                shape: const StadiumBorder(),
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
            ),
          ),
        );
      },
    );
  }
}
