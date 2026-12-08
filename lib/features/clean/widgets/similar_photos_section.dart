import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/common/media_format_extensions.dart';
import '../../../core/model/media_item.dart';
import '../../../core/theme/app_design_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/ui/full_screen_image_viewer.dart';
import '../../../core/ui/relive_bounce_tap.dart';
import '../../../core/ui/relive_button.dart';
import '../../../core/ui/relive_responsive_scaffold.dart';
import '../../../core/ui/relive_thumbnail.dart';
import '../clean_controller.dart';
import '../model/clean_models.dart';
import 'clean_shared_components.dart';

/// 相似照片智能对比与排重操作区域。
class SimilarPhotosSection extends StatefulWidget {
  /// 创建一个相似照片对比区域。
  const SimilarPhotosSection({
    required this.controller,
    required this.similarGroups,
    required this.pendingTrashCount,
    required this.isScanning,
    required this.scanProgress,
    super.key,
  });

  /// 清理控制器。
  final CleanController controller;

  /// 当前待处理相似照片分组列表。
  final List<SimilarPhotoGroup> similarGroups;

  /// 当前等待移入回收站的照片数量。
  final int pendingTrashCount;

  /// 是否仍在后台扫描中。
  final bool isScanning;

  /// 当前扫描整体进度。
  final double scanProgress;

  @override
  State<SimilarPhotosSection> createState() => _SimilarPhotosSectionState();
}

class _SimilarPhotosSectionState extends State<SimilarPhotosSection> {
  int? _keptId;

  @override
  void didUpdateWidget(covariant SimilarPhotosSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    final oldId = oldWidget.similarGroups.firstOrNull?.id;
    final newId = widget.similarGroups.firstOrNull?.id;
    if (oldId != newId) {
      _keptId = null;
    }
  }

  void _openPreview(BuildContext context, MediaItem item) {
    final routeDuration = AppMotion.resolveDuration(context, AppMotion.fast);
    Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        transitionDuration: routeDuration,
        reverseTransitionDuration: routeDuration,
        pageBuilder: (routeContext, _, _) {
          return Scaffold(
            backgroundColor: Colors.transparent,
            body: FullScreenImageViewer(
              onDismiss: () => Navigator.of(routeContext).pop(),
              child: ReliveThumbnail(
                cacheKey: 'clean_sim_full_${item.id}',
                fit: BoxFit.contain,
                loader: () => widget.controller.loadThumbnail(
                  item,
                  width: 1440,
                  height: 1920,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final currentGroup = widget.similarGroups.firstOrNull;

    if (currentGroup == null) {
      if (widget.isScanning) {
        return CleanScanningWaitView(
          progress: widget.scanProgress,
          onStopTap: widget.controller.stopScan,
        );
      }
      return CleanEmptyStateView(
        title: l10n.cleanNoSimilarFound,
        description: l10n.cleanSimilarDoneDescription,
        pendingTrashCount: widget.pendingTrashCount,
        onTrashTap: () => widget.controller.setConfirmingDelete(true),
        onDoneTap: widget.controller.loadAndStartScan,
      );
    }

    final pair = currentGroup.photos.take(2).toList(growable: false);

    return ColoredBox(
      color: semantic.canvas,
      child: ReliveResponsiveContainer(
        maxWidth: AppBreakpoints.contentMaxWidth,
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          AppSpacing.sm,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: Column(
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        l10n.cleanSimilarCount(widget.similarGroups.length),
                        style: AppTypography.tabular(
                          textTheme.titleMedium?.copyWith(
                            color: semantic.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        l10n.cleanSelectBest,
                        style: textTheme.bodySmall?.copyWith(
                          color: semantic.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                if (widget.pendingTrashCount > 0) ...<Widget>[
                  const SizedBox(width: AppSpacing.xs),
                  CleanPendingTrashButton(
                    count: widget.pendingTrashCount,
                    onTap: () => widget.controller.setConfirmingDelete(true),
                  ),
                ] else if (widget.isScanning)
                  Text(
                    l10n.cleanScanning,
                    style: textTheme.labelMedium?.copyWith(
                      color: semantic.textSecondary,
                    ),
                  ),
              ],
            ),
            if (widget.isScanning) ...<Widget>[
              const SizedBox(height: AppSpacing.xs),
              ClipRRect(
                borderRadius: const BorderRadius.all(
                  Radius.circular(AppRadius.pill),
                ),
                child: LinearProgressIndicator(
                  value: widget.scanProgress.clamp(0.0, 1.0),
                  minHeight: 3,
                  color: semantic.accent,
                  backgroundColor: semantic.surfaceMuted,
                ),
              ),
            ],
            const SizedBox(height: AppSpacing.md),
            Expanded(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final maxPairWidth =
                      constraints.maxWidth.clamp(0.0, 620.0);
                  final cardMaxHeight =
                      constraints.maxHeight.clamp(220.0, 520.0);
                  return Center(
                    child: SizedBox(
                      width: maxPairWidth,
                      height: cardMaxHeight,
                      child: Row(
                        children: <Widget>[
                          for (var i = 0; i < pair.length; i++) ...<Widget>[
                            if (i > 0) const SizedBox(width: AppSpacing.sm),
                            Expanded(
                              child: _ComparePhotoCard(
                                key: ValueKey<int>(pair[i].id),
                                isSelected: _keptId == pair[i].id,
                                dateAddedSeconds: pair[i].dateAdded,
                                fileSizeBytes: pair[i].size,
                                cacheKey: 'clean_sim_${pair[i].id}',
                                loader: () => widget.controller.loadThumbnail(
                                  pair[i],
                                  width: 640,
                                  height: 960,
                                ),
                                onTap: () {
                                  setState(() {
                                    _keptId = _keptId == pair[i].id
                                        ? null
                                        : pair[i].id;
                                  });
                                },
                                onPreviewTap: () =>
                                    _openPreview(context, pair[i]),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 520),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  ReliveButton(
                    isPrimary: true,
                    expandWidth: true,
                    height: 52,
                    enabled: _keptId != null,
                    onTap: () {
                      final unkept = pair
                          .where((item) => item.id != _keptId)
                          .map((item) => item.id)
                          .toSet();
                      widget.controller.onSimilarDecision(
                        unkept,
                        currentGroup,
                      );
                    },
                    child: Text(l10n.cleanKeepSelected),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: ReliveButton(
                          expandWidth: true,
                          onTap: () {
                            widget.controller.onSimilarDecision(
                              const <int>{},
                              currentGroup,
                            );
                          },
                          child: Text(
                            l10n.cleanKeepAll,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: ReliveButton(
                          expandWidth: true,
                          backgroundColor: semantic.dangerSoft,
                          foregroundColor: semantic.onDangerSoft,
                          borderColor: semantic.danger.withValues(alpha: 0.25),
                          onTap: () {
                            final allIds = pair.map((item) => item.id).toSet();
                            widget.controller.onSimilarDecision(
                              allIds,
                              currentGroup,
                            );
                          },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              const Icon(
                                Icons.delete_outline_rounded,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  l10n.cleanDeleteAll,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ComparePhotoCard extends StatelessWidget {
  const _ComparePhotoCard({
    super.key,
    required this.isSelected,
    required this.dateAddedSeconds,
    required this.fileSizeBytes,
    required this.cacheKey,
    required this.loader,
    required this.onTap,
    required this.onPreviewTap,
  });

  final bool isSelected;
  final int dateAddedSeconds;
  final int fileSizeBytes;
  final String cacheKey;
  final Future<Uint8List?> Function() loader;
  final VoidCallback onTap;
  final VoidCallback onPreviewTap;

  @override
  Widget build(BuildContext context) {
    final semantic = context.semanticColors;
    final textTheme = context.textTheme;
    final dateText = DateFormat('yyyy-MM-dd HH:mm').format(
      DateTime.fromMillisecondsSinceEpoch(dateAddedSeconds * 1000),
    );

    return ReliveBounceTap(
      onTap: onTap,
      semanticsButton: true,
      semanticsSelected: isSelected,
      semanticsLabel: '$dateText, ${fileSizeBytes.toFormattedFileSize()}',
      focusBorderRadius: AppRadius.mdAll,
      child: Material(
        color: semantic.surface,
        elevation: isSelected ? 4 : 1,
        shadowColor: semantic.textPrimary.withValues(alpha: 0.10),
        shape: RoundedRectangleBorder(
          borderRadius: AppRadius.mdAll,
          side: BorderSide(
            color: isSelected ? semantic.accent : semantic.borderSubtle,
            width: isSelected ? 2.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: <Widget>[
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  ReliveThumbnail(
                    cacheKey: cacheKey,
                    loader: loader,
                    cacheWidth: 640,
                  ),
                  if (isSelected)
                    Positioned(
                      top: AppSpacing.sm,
                      right: AppSpacing.sm,
                      child: Container(
                        width: 26,
                        height: 26,
                        decoration: BoxDecoration(
                          color: semantic.accent,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        child: Icon(
                          Icons.check_rounded,
                          size: 16,
                          color: semantic.onAccent,
                        ),
                      ),
                    ),
                  Positioned(
                    right: AppSpacing.xs,
                    bottom: AppSpacing.xs,
                    child: Material(
                      color: semantic.scrim.withValues(alpha: 0.72),
                      shape: const CircleBorder(),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: onPreviewTap,
                        child: const SizedBox(
                          width: 34,
                          height: 34,
                          child: Icon(
                            Icons.zoom_out_map_rounded,
                            size: 17,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: double.infinity,
              color: semantic.surface,
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.sm,
                vertical: AppSpacing.sm,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    dateText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.tabular(
                      textTheme.labelMedium?.copyWith(
                        color: semantic.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    fileSizeBytes.toFormattedFileSize(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.tabular(
                      textTheme.labelSmall?.copyWith(
                        color: semantic.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
