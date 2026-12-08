// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => 'Relive';

  @override
  String get navOrganize => '整理';

  @override
  String get navLiveFeed => '实况';

  @override
  String get navStats => '统计';

  @override
  String get navSettings => '设置';

  @override
  String get navClean => '清理';

  @override
  String get navCompress => '压缩';

  @override
  String get splashSlogan => '隐私至上的本地相册整理';

  @override
  String get uiAppName => 'Relive';

  @override
  String get cleanTitle => '清理';

  @override
  String get cleanTabSimilar => '相似照片';

  @override
  String get cleanTabLowQuality => '低质照片';

  @override
  String get cleanScanning => '正在扫描…';

  @override
  String get cleanScanningWait => '请稍候…';

  @override
  String get cleanScanningDescription => '正在分析设备照片，可能需要片刻时间。您也可退出到后台运行。';

  @override
  String get cleanStop => '停止';

  @override
  String get cleanDone => '完成';

  @override
  String get cleanAllCaughtUp => '全部整理完毕！';

  @override
  String get cleanNoSimilarFound => '未发现相似照片';

  @override
  String get cleanSimilarDoneDescription => '您的相册整洁有序，没有发现重复冗余的照片。';

  @override
  String get cleanNoLowQualityFound => '未发现低质照片';

  @override
  String get cleanLowQualityDoneDescription => '所有已扫描的照片均符合清晰度标准。';

  @override
  String cleanSimilarCount(int arg1) {
    return '相似照片 ($arg1)';
  }

  @override
  String get cleanSelectBest => '点击选择想要保留的最佳照片';

  @override
  String get cleanKeepSelected => '保留选中照片';

  @override
  String get cleanKeepAll => '全部保留';

  @override
  String get cleanDeleteAll => '全部删除';

  @override
  String get cleanDelete => '删除';

  @override
  String get cleanKeep => '保留';

  @override
  String get cleanSkip => '跳过';

  @override
  String get cleanUndo => '撤销';

  @override
  String cleanItemsCount(int arg1) {
    return '$arg1 张';
  }

  @override
  String cleanPendingTrashCount(int arg1) {
    return '$arg1';
  }

  @override
  String get cleanTrashButton => '确认清理';

  @override
  String get cleanReasonBlur => '画面模糊';

  @override
  String get cleanReasonUnderexposed => '画面过暗';

  @override
  String get cleanReasonOverexposed => '画面过曝';

  @override
  String get cleanReasonSmallFile => '体积过小';

  @override
  String get cleanReasonLowResolution => '分辨率偏低';

  @override
  String get cleanReasonClosedEyes => '人物闭眼';

  @override
  String get cleanReasonSolidColor => '纯色无效';

  @override
  String get cleanConfirmDeleteTitle => '清理照片';

  @override
  String cleanConfirmDeleteMsg(int arg1) {
    return '确定要将选中的 $arg1 张照片移入回收站吗？';
  }

  @override
  String get cleanCancel => '取消';

  @override
  String get cleanConfirm => '确定移入';

  @override
  String get compressTitle => '媒体压缩';

  @override
  String get compressTabImage => '图片';

  @override
  String get compressTabVideo => '视频';

  @override
  String get compressBack => '返回';

  @override
  String get compressImageTitle => '图片压缩';

  @override
  String get compressImageSubtitle => '压缩图片，释放空间';

  @override
  String get compressImageWarningTitle => '清晰度提示';

  @override
  String get compressImageWarningBody => '压缩会降低清晰度，建议先试少量图片，满意后再批量处理。';

  @override
  String get compressImageThresholdLabel => '筛选阈值';

  @override
  String get compressImageResultTitle => '压缩完成';

  @override
  String get compressImageResultSaved => '节省空间';

  @override
  String get compressImageResultCount => '已压缩图片';

  @override
  String get compressImageDeleteOriginal => '删除原图片';

  @override
  String get compressImageKeepOriginal => '保留原图片';

  @override
  String get compressImageBefore => '原大小';

  @override
  String get compressImageAfter => '压缩后';

  @override
  String get compressImageRatio => '压缩比例';

  @override
  String get compressImageAction => '开始压缩';

  @override
  String get compressImageCompressing => '压缩中';

  @override
  String get compressImageSelectHint => '请选择要压缩的图片';

  @override
  String get compressImageError => '图片压缩失败';

  @override
  String get compressImageOriginalLabel => '原尺寸';

  @override
  String get compressImageOriginalSize => '保持尺寸';

  @override
  String get compressImageSelectAll => '全选本月';

  @override
  String get compressImageSelected => '已全选';

  @override
  String get compressVideoTitle => '视频压缩';

  @override
  String get compressVideoSubtitle => '显著减小体积且不损失太多画质';

  @override
  String get compressVideoWarningTitle => '清晰度提示';

  @override
  String get compressVideoWarningBody =>
      '压缩会降低清晰度与码率，但多数场景仍可接受。建议先试少量视频，满意后再批量处理；画面越复杂，节省空间越多。';

  @override
  String get compressVideoTargetLabel => '目标码率';

  @override
  String get compressVideoBitrateLow => '更小体积';

  @override
  String get compressVideoBitrateBalanced => '均衡';

  @override
  String get compressVideoBitrateHigh => '更清晰';

  @override
  String get compressVideoThresholdLabel => '筛选阈值';

  @override
  String get compressVideoEstimate => '预计';

  @override
  String compressVideoTimes(int arg1) {
    return '已压缩 $arg1 次';
  }

  @override
  String get compressVideoResultTitle => '压缩完成';

  @override
  String get compressVideoResultSaved => '节省空间';

  @override
  String get compressVideoResultCount => '已压缩视频';

  @override
  String get compressVideoDeleteOriginal => '删除原视频';

  @override
  String get compressVideoKeepOriginal => '保留原视频';

  @override
  String get compressVideoBefore => '原大小';

  @override
  String get compressVideoAfter => '压缩后';

  @override
  String get compressVideoRatio => '压缩比例';

  @override
  String get compressVideoAction => '开始压缩';

  @override
  String get compressVideoCompressing => '压缩中';

  @override
  String get compressVideoSelectHint => '请选择要压缩的视频';

  @override
  String get compressVideoError => '视频压缩失败';

  @override
  String get feedTitle => '实况流';

  @override
  String get feedFilterAll => '全部';

  @override
  String get feedFilterLive => '实况';

  @override
  String get feedFilterVideo => '视频';

  @override
  String get feedEmptyTitle => '暂无内容';

  @override
  String get feedEmptySubtitle => '拍摄实况照片或录制视频即可在此沉浸浏览';

  @override
  String get feedSoundMuted => '静音';

  @override
  String get feedSoundUnmuted => '声音开启';

  @override
  String get feedDeleteConfirmTitle => '移入废纸篓';

  @override
  String get feedDeleteConfirmMsg => '确定要将此项放入废纸篓吗？可在【整理】页面集中查看与清理。';

  @override
  String get feedDeleteButton => '移入废纸篓';

  @override
  String get feedCancelButton => '取消';

  @override
  String get feedDeleteSuccess => '已放入废纸篓，可在【整理】页面集中清理';

  @override
  String get feedTagLive => '实况';

  @override
  String get feedTagVideo => '视频';

  @override
  String get feedShare => '分享';

  @override
  String get feedLike => '喜欢';

  @override
  String get feedLikesTitle => '喜欢';

  @override
  String get feedLikesNoItems => '还没有喜欢的照片或视频';

  @override
  String get feedLikesFolderNoItems => '此相册中暂无媒体';

  @override
  String get feedLikesCommentsHeader => '条评论与随记';

  @override
  String get feedLikesCommentUserMe => '我';

  @override
  String get feedLikesCopyComment => '复制内容';

  @override
  String get feedLikesCommentCopied => '已复制到剪贴板';

  @override
  String get feedLikesDeleteComment => '删除';

  @override
  String get feedLikesDeleteCommentTitle => '删除随记';

  @override
  String get feedLikesDeleteCommentMessage => '确定要删除这条随记吗？';

  @override
  String get feedLikesCommentPlaceholder => '添加一条随记…';

  @override
  String get feedLikesSend => '发送';

  @override
  String get feedLikesRemoveLike => '取消喜欢';

  @override
  String get feedLikesRemoveLikeTitle => '取消喜欢';

  @override
  String get feedLikesRemoveLikeMessage => '确定要将此项从喜欢列表中移除吗？';

  @override
  String get feedLikesRemove => '移除';

  @override
  String get feedLikesDanmaku => '弹幕';

  @override
  String get feedLikesUnknownLocation => '未知地点';

  @override
  String get feedLikesBack => '返回';

  @override
  String get organizeTitle => '整理';

  @override
  String get organizeFilterTitle => '筛选';

  @override
  String get organizeFilterType => '媒体类型';

  @override
  String get organizeFilterFolder => '文件夹';

  @override
  String get organizeFilterMonth => '月份';

  @override
  String get organizeFilterApply => '应用';

  @override
  String get organizeFilterAll => '全部';

  @override
  String get organizeFilterImage => '图片';

  @override
  String get organizeFilterVideo => '视频';

  @override
  String get organizeFilterLive => '实况';

  @override
  String get organizeViewTrash => '查看删除队列';

  @override
  String get organizeFilterCompletedTitle => '筛选完成';

  @override
  String organizeFilterCompletedSubtitle(String arg1) {
    return '您已整理完 $arg1 中的所有项目。';
  }

  @override
  String get organizeReviewAgain => '重新整理（释放全部）';

  @override
  String get organizeChangeFilter => '更换筛选';

  @override
  String get organizeSelectMonth => '选择月份';

  @override
  String get organizeEmptyStateTitle => '全部搞定！';

  @override
  String get organizeEmptyStateSubtitle => '你已整理完这一批媒体文件。';

  @override
  String get organizeEmptyStateButton => '加载更多';

  @override
  String organizeReadyNextBatch(int arg1) {
    return '准备好下一批了吗？(还剩 $arg1 项)';
  }

  @override
  String get organizeContinue => '继续整理';

  @override
  String get organizeUndoSuccess => '已撤回';

  @override
  String get organizeKeep => '保留';

  @override
  String get organizeTrash => '删除';

  @override
  String get organizeLike => '喜欢';

  @override
  String get organizeCurrentFolder => '当前文件夹';

  @override
  String organizeComboCount(int arg1) {
    return '$arg1 连击';
  }

  @override
  String get organizeExifFilename => '文件名';

  @override
  String get organizeExifResolution => '分辨率';

  @override
  String get organizeExifSize => '大小';

  @override
  String get organizeExifCamera => '相机';

  @override
  String get organizeExifLocation => '位置';

  @override
  String get organizeExifIso => 'ISO';

  @override
  String get organizeExifShutter => '快门';

  @override
  String get organizeExifFocal => '焦距';

  @override
  String get organizeExifAperture => '光圈';

  @override
  String get organizeExifUnknownLocation => '未知位置';

  @override
  String get organizeLiveBadge => '实况';

  @override
  String get organizeActionInfo => '详情';

  @override
  String get organizeActionClose => '关闭';

  @override
  String get organizeActionMute => '静音';

  @override
  String get organizeMonthlyTitle => '按月整理';

  @override
  String get organizeMonthlyDoneTitle => '本月已全部整理完成！';

  @override
  String get organizeMonthlyDoneButton => '返回';

  @override
  String organizeMonthlyRemaining(int arg1) {
    return '还剩 $arg1 项';
  }

  @override
  String get organizeUndo => '撤销';

  @override
  String get organizeTrashClean => '清理';

  @override
  String get organizeBack => '返回';

  @override
  String get organizeSelected => '已选择';

  @override
  String get organizeDone => '完成';

  @override
  String get organizeDeleteReviewTitle => '审核废纸篓';

  @override
  String get organizeDeleteReviewSubtitle => '在删除前核对照片。取消勾选以保留。';

  @override
  String get organizeCancel => '取消';

  @override
  String organizeDeleteCount(int arg1) {
    return '删除 ($arg1)';
  }

  @override
  String organizeRemoveCount(int arg1) {
    return '移除 ($arg1)';
  }

  @override
  String get organizeRemoveFromTrashSuccess => '已从废纸篓移除';

  @override
  String get organizeDeleteConfirmTitle => '确认删除';

  @override
  String organizeDeleteConfirmMessage(int arg1) {
    return '确定要删除选中的 $arg1 张照片吗？此操作将移入系统废纸篓。';
  }

  @override
  String get organizeDeleteConfirmButton => '删除';

  @override
  String get organizeClearMonth => '清除月份';

  @override
  String get organizeSelectSpecificMonth => '选择特定月份';

  @override
  String get organizeNewFolder => '新建相册';

  @override
  String get organizeFolderNameHint => '相册名称';

  @override
  String get organizeCreate => '创建';

  @override
  String organizeMoveTo(String arg1) {
    return '已移动至 $arg1';
  }

  @override
  String get organizeDeleteBatchSuccess => '已安全删除所选照片';

  @override
  String get organizeDeepTitle => '深度整理';

  @override
  String get organizeDeepScanning => '正在分析相册…';

  @override
  String get organizeDeepComplete => '分析完成';

  @override
  String organizeDeepDescDetailed(int arg1) {
    return '根据相册大小，预计耗时约 $arg1 分钟。您可以退出并让其在后台运行。';
  }

  @override
  String get organizeDeepSimilarTitle => '相似照片';

  @override
  String get organizeDeepSimilarSubtitle => '查找并清理重复连拍';

  @override
  String get organizeDeepLowQualityTitle => '低质照片';

  @override
  String get organizeDeepLowQualitySubtitle => '模糊、过暗或废片';

  @override
  String get organizeDeepVideoCompressTitle => '视频压缩';

  @override
  String get organizeDeepVideoCompressSubtitle => '画质近无损大幅节省体积';

  @override
  String get organizeDeepImageCompressTitle => '照片压缩';

  @override
  String get organizeDeepImageCompressSubtitle => '压缩超大相片节省空间';

  @override
  String get organizeReleaseDialogTitle => '释放已保留照片';

  @override
  String get organizeReleaseDialogContent =>
      '这将重置此分类下保留的照片，允许您重新整理。已收藏、待删除及移动的照片不受影响。';

  @override
  String get organizeReleaseKeptButton => '释放已保留照片';

  @override
  String get organizeReleasedToast => '已重置保留照片';

  @override
  String get organizeViewLikesButton => '查看我喜欢的相片';

  @override
  String get organizeConfirm => '确认';

  @override
  String get settingsTitle => '设置';

  @override
  String get settingsBack => '返回';

  @override
  String get settingsLanguage => '语言';

  @override
  String get settingsSelectLanguage => '选择语言';

  @override
  String get settingsPrivacyPolicy => '隐私政策';

  @override
  String get settingsTermsOfService => '服务条款';

  @override
  String get settingsMuteVideos => '视频默认静音';

  @override
  String get settingsSoundEffects => '音效';

  @override
  String get settingsHaptics => '触觉震动反馈';

  @override
  String get settingsDarkTheme => '深色模式';

  @override
  String get settingsBatchSize => '整理批次数量';

  @override
  String get settingsBatchFlowMode => '整理流转节奏';

  @override
  String get settingsBatchFlowPause => '分组停顿';

  @override
  String get settingsBatchFlowContinuous => '自动连续';

  @override
  String get settingsBatchFlowDesc => '刷完一组后展示小结卡片，或自动无缝加载下一批';

  @override
  String get settingsQueueOrder => '排序模式';

  @override
  String get settingsOrderRandom => '随机乱序';

  @override
  String get settingsOrderTime => '按拍摄时间';

  @override
  String get settingsAvatar => '助手头像';

  @override
  String get settingsAvatarGirl => '女生';

  @override
  String get settingsAvatarBoy => '男生';

  @override
  String get settingsReleaseKept => '释放已保留标记';

  @override
  String get settingsReleaseKeptDesc => '允许之前滑卡保留的照片重新进入整理队列';

  @override
  String get settingsReleased => '已释放';

  @override
  String get settingsReleaseDialogTitle => '释放已保留照片？';

  @override
  String get settingsReleaseDialogContent => '这将清除照片的保留标记，使它们重新回到滑卡整理队列中。';

  @override
  String get settingsConfirm => '确定';

  @override
  String get settingsCancel => '取消';

  @override
  String get settingsOpenSourceLicenses => '开源协议声明';

  @override
  String get settingsVersion => '版本';

  @override
  String get settingsCopyright => '版权所有';

  @override
  String get settingsPrivacySec1Title => '本地数据处理';

  @override
  String get settingsPrivacySec1Content =>
      'Relive 所有的照片与视频处理均 100% 在您的设备端离线运行。我们绝不会将您的任何媒体内容上传至任何云端服务器。';

  @override
  String get settingsPrivacySec2Title => '存储权限说明';

  @override
  String get settingsPrivacySec2Content =>
      '相册读取权限仅用于加载您本地图库的照片与视频；批量删除与整理归档需要获取对应的文件管理权限。';

  @override
  String get settingsPrivacySec3Title => '端侧离线视觉分析';

  @override
  String get settingsPrivacySec3Content =>
      '图像分类、相似照片对比及人脸检测均使用 Google ML Kit 在设备端独立离线计算，绝无任何人脸特征或元数据离开您的设备。';

  @override
  String get settingsPrivacySec4Title => '零隐私数据收集';

  @override
  String get settingsPrivacySec4Content =>
      '我们不收集任何个人身份信息、广告追踪 ID 或行为埋点。您的媒体资产永远仅属于您自己。';

  @override
  String get settingsWelcomeTitle => '欢迎使用 Relive';

  @override
  String get settingsWelcomeSubtitle => '极速、纯净、端侧离线的相册整理神器';

  @override
  String get settingsWelcomeLangTitle => '选择语言';

  @override
  String get settingsWelcomeLangSubtitle => '选择您的首选显示语言';

  @override
  String get settingsWelcomeTermsTitle => '服务协议与隐私条款';

  @override
  String get settingsWelcomeAgree => '我已阅读并同意服务条款与隐私政策';

  @override
  String get settingsWelcomePermTitle => '相册访问授权';

  @override
  String get settingsWelcomePermSubtitle => 'Relive 需要获取照片与视频访问权限以开展相册整理';

  @override
  String get settingsWelcomeGrantPerm => '立即授权';

  @override
  String get settingsWelcomeManageStorageTitle => '所有文件管理权限';

  @override
  String get settingsWelcomeManageStorageDesc =>
      '授权所有文件访问权限以开启静默删除与瞬间移动，无需频繁弹窗确认';

  @override
  String get settingsWelcomePermGranted => '已获得访问权限';

  @override
  String get settingsWelcomeStartTitle => '准备开启整理';

  @override
  String get settingsWelcomeStartSubtitle => '左右轻滑，几分钟内轻松清理臃肿相册';

  @override
  String get settingsWelcomeStartButton => '开始体验';

  @override
  String get settingsWelcomeNext => '下一步';

  @override
  String get statsTitle => '拍摄统计';

  @override
  String get statsPeriodYear => '年度';

  @override
  String get statsPeriodMonth => '月度';

  @override
  String statsSummaryYear(String arg1, int arg2) {
    return '$arg1: $arg2 项';
  }

  @override
  String statsSummaryMonth(String arg1, int arg2) {
    return '$arg1: $arg2 项';
  }

  @override
  String statsItemsDetail(int arg1, int arg2) {
    return '$arg1 张照片 · $arg2 个视频';
  }

  @override
  String statsScreenshotsCount(int arg1) {
    return '$arg1 张截屏';
  }

  @override
  String get statsVideoTitle => '视频总录制';

  @override
  String statsVideoDurationMins(int arg1) {
    return '$arg1 分钟';
  }

  @override
  String get statsVideoDurationLessThanOne => '< 1 分钟';

  @override
  String statsMovieRatio(String arg1, String arg2) {
    return '相当于 $arg1 部《$arg2》';
  }

  @override
  String statsMovieShortDrama(String arg1) {
    return '相当于 $arg1 部短剧';
  }

  @override
  String statsMovieTvSeries(String arg1) {
    return '相当于 $arg1 集电视剧';
  }

  @override
  String get statsLocationTitle => '拍摄足迹';

  @override
  String statsLocationCount(int arg1) {
    return '$arg1 个地点';
  }

  @override
  String get statsLikesTitle => '喜欢标记';

  @override
  String get statsActiveDayTitle => '最活跃单日';

  @override
  String statsMostActiveDetail(String arg1, int arg2) {
    return '$arg1 ($arg2 张)';
  }

  @override
  String get statsActiveEmpty => '-';

  @override
  String get statsHeatmapTitle => '足迹热力图';

  @override
  String get statsHeatmapLess => '少';

  @override
  String get statsHeatmapMore => '多';

  @override
  String get statsBack => '返回';

  @override
  String get navTools => '清理';

  @override
  String get organizeActionShare => '分享';

  @override
  String get organizeSelectAll => '全选';

  @override
  String get organizeDeselectAll => '取消全选';

  @override
  String organizeDeleteCountWithSize(int count, String size) {
    return '删除 $count 项 ($size)';
  }

  @override
  String organizeReleaseSpaceSummary(String size) {
    return '已选预计释放 $size';
  }

  @override
  String get likesViewGrid => '网格视图';

  @override
  String get likesViewImmersive => '沉浸视图';

  @override
  String cleanSimilarKeepCount(int kept, int delete) {
    return '保留 $kept 张，删除 $delete 张';
  }

  @override
  String get compressSortByDate => '按时间';

  @override
  String get compressSortBySize => '按体积';

  @override
  String get statsOrganizeProgressTitle => '整理战绩';

  @override
  String get statsOrganizedCount => '已整理';

  @override
  String get statsTrashedCount => '已清理';

  @override
  String get statsSavedSpace => '已释放空间';

  @override
  String get statsOrganizeThisMonth => '整理该月';

  @override
  String get settingsDataGroupTitle => '数据与队列';

  @override
  String get settingsReplayOnboarding => '重看新手引导';
}
