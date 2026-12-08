import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/common/context_extensions.dart';
import '../../../core/common/media_format_extensions.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/ui/relive_bounce_tap.dart';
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
    required this.isScanning,
    required this.scanProgress,
    super.key,
  });

  /// 清理控制器。
  final CleanController controller;

  /// 当前待处理相似照片分组列表。
  final List<SimilarPhotoGroup> similarGroups;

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

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colorScheme = Theme.of(context).colorScheme;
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
        onDoneTap: widget.controller.loadAndStartScan,
      );
    }

    final pair = currentGroup.photos.take(2).toList(growable: false);

    return ColoredBox(
      color: colorScheme.surfaceContainerHighest,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                children: <Widget>[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: <Widget>[
                      Text(
                        l10n.cleanSimilarCount(widget.similarGroups.length),
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      if (widget.isScanning)
                        Text(
                          l10n.cleanScanning,
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.reliveGray600,
                          ),
                        ),
                    ],
                  ),
                  if (widget.isScanning) ...<Widget>[
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: widget.scanProgress.clamp(0.0, 1.0),
                        minHeight: 3,
                        color: AppColors.reliveBlue500,
                        backgroundColor: AppColors.reliveGray200,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                l10n.cleanSelectBest,
                style: const TextStyle(
                  fontSize: 13,
                  color: AppColors.reliveGray600,
                ),
              ),
            ),
            Expanded(
              child: Center(
                child: Row(
                  children: <Widget>[
                    for (var i = 0; i < pair.length; i++) ...<Widget>[
                      if (i > 0) const SizedBox(width: 12),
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
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(
                children: <Widget>[
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton(
                      onPressed: _keptId == null
                          ? null
                          : () {
                              final unkept = pair
                                  .where((item) => item.id != _keptId)
                                  .map((item) => item.id)
                                  .toSet();
                              widget.controller.onSimilarDecision(
                                unkept,
                                currentGroup,
                              );
                            },
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.relivePrimary,
                        foregroundColor: AppColors.reliveWhite,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(26),
                        ),
                      ),
                      child: Text(
                        l10n.cleanKeepSelected,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: ElevatedButton(
                            onPressed: () {
                              widget.controller.onSimilarDecision(
                                const <int>{},
                                currentGroup,
                              );
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: colorScheme.surface,
                              foregroundColor: colorScheme.onSurface,
                              elevation: 2,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            child: Text(
                              l10n.cleanKeepAll,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: SizedBox(
                          height: 48,
                          child: FilledButton.icon(
                            onPressed: () {
                              final allIds =
                                  pair.map((item) => item.id).toSet();
                              widget.controller.onSimilarDecision(
                                allIds,
                                currentGroup,
                              );
                            },
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.reliveWarningRedBg,
                              foregroundColor: AppColors.reliveRed600,
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(24),
                              ),
                            ),
                            icon: const Icon(Icons.delete_outline, size: 16),
                            label: Text(
                              l10n.cleanDeleteAll,
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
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
  });

  final bool isSelected;
  final int dateAddedSeconds;
  final int fileSizeBytes;
  final String cacheKey;
  final Future<Uint8List?> Function() loader;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final dateText = DateFormat('yyyy-MM-dd HH:mm').format(
      DateTime.fromMillisecondsSinceEpoch(dateAddedSeconds * 1000),
    );

    return AspectRatio(
      aspectRatio: 9 / 16,
      child: ReliveBounceTap(
        onTap: onTap,
        child: Material(
          color: colorScheme.surface,
          elevation: 8,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: isSelected
                ? const BorderSide(color: AppColors.reliveBlue500, width: 3)
                : BorderSide.none,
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
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(20),
                      ),
                    ),
                    if (isSelected)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          width: 24,
                          height: 24,
                          decoration: const BoxDecoration(
                            color: AppColors.reliveBlue500,
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: const Icon(
                            Icons.check,
                            size: 16,
                            color: AppColors.reliveWhite,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                width: double.infinity,
                color: colorScheme.surface,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Column(
                  children: <Widget>[
                    Text(
                      dateText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.reliveGray600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      fileSizeBytes.toFormattedFileSize(),
                      maxLines: 1,
                      style: const TextStyle(
                        fontSize: 10,
                        color: AppColors.reliveGray400,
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
}
