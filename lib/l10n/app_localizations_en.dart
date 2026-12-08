// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Relive';

  @override
  String get navOrganize => 'Organize';

  @override
  String get navLiveFeed => 'Live Feed';

  @override
  String get navStats => 'Stats';

  @override
  String get navSettings => 'Settings';

  @override
  String get navClean => 'Clean';

  @override
  String get navCompress => 'Compress';

  @override
  String get splashSlogan => 'Privacy-first Photo Organizer';

  @override
  String get uiAppName => 'Relive';

  @override
  String get cleanTitle => 'Clean';

  @override
  String get cleanTabSimilar => 'Similar';

  @override
  String get cleanTabLowQuality => 'Low Quality';

  @override
  String get cleanScanning => 'Scanning…';

  @override
  String get cleanScanningWait => 'Please wait…';

  @override
  String get cleanScanningDescription =>
      'Analyzing photos on your device. This may take a few moments.';

  @override
  String get cleanStop => 'Stop';

  @override
  String get cleanDone => 'Done';

  @override
  String get cleanAllCaughtUp => 'You\'re all caught up!';

  @override
  String get cleanNoSimilarFound => 'No similar photos found';

  @override
  String get cleanSimilarDoneDescription =>
      'Your library is tidy and organized.';

  @override
  String get cleanNoLowQualityFound => 'No low quality photos found';

  @override
  String get cleanLowQualityDoneDescription =>
      'All scanned photos meet clarity standards.';

  @override
  String cleanSimilarCount(int arg1) {
    return 'Similar ($arg1)';
  }

  @override
  String get cleanSelectBest => 'Select the best photo to keep';

  @override
  String get cleanKeepSelected => 'Keep Selected';

  @override
  String get cleanKeepAll => 'Keep All';

  @override
  String get cleanDeleteAll => 'Delete All';

  @override
  String get cleanDelete => 'Delete';

  @override
  String get cleanKeep => 'Keep';

  @override
  String get cleanSkip => 'Skip';

  @override
  String get cleanUndo => 'Undo';

  @override
  String cleanItemsCount(int arg1) {
    return '$arg1 items';
  }

  @override
  String cleanPendingTrashCount(int arg1) {
    return '$arg1';
  }

  @override
  String get cleanTrashButton => 'Clean Trash';

  @override
  String get cleanReasonBlur => 'Blurry';

  @override
  String get cleanReasonUnderexposed => 'Underexposed';

  @override
  String get cleanReasonOverexposed => 'Overexposed';

  @override
  String get cleanReasonSmallFile => 'Small File';

  @override
  String get cleanReasonLowResolution => 'Low Resolution';

  @override
  String get cleanReasonClosedEyes => 'Closed Eyes';

  @override
  String get cleanReasonSolidColor => 'Solid Color';

  @override
  String get cleanConfirmDeleteTitle => 'Clean Photos';

  @override
  String cleanConfirmDeleteMsg(int arg1) {
    return 'Do you want to move $arg1 selected photos to Trash?';
  }

  @override
  String get cleanCancel => 'Cancel';

  @override
  String get cleanConfirm => 'Confirm';

  @override
  String get compressTitle => 'Media Compression';

  @override
  String get compressTabImage => 'Image';

  @override
  String get compressTabVideo => 'Video';

  @override
  String get compressBack => 'Back';

  @override
  String get compressImageTitle => 'Image Compression';

  @override
  String get compressImageSubtitle => 'Compress photos to save space';

  @override
  String get compressImageWarningTitle => 'Quality Notice';

  @override
  String get compressImageWarningBody =>
      'Compression reduces quality. Try a few images first, then batch if satisfied.';

  @override
  String get compressImageThresholdLabel => 'Filter Threshold';

  @override
  String get compressImageResultTitle => 'Compression Complete';

  @override
  String get compressImageResultSaved => 'Space Saved';

  @override
  String get compressImageResultCount => 'Images Compressed';

  @override
  String get compressImageDeleteOriginal => 'Delete Originals';

  @override
  String get compressImageKeepOriginal => 'Keep Originals';

  @override
  String get compressImageBefore => 'Before';

  @override
  String get compressImageAfter => 'After';

  @override
  String get compressImageRatio => 'Compression Ratio';

  @override
  String get compressImageAction => 'Start Compression';

  @override
  String get compressImageCompressing => 'Compressing';

  @override
  String get compressImageSelectHint => 'Select images to compress';

  @override
  String get compressImageError => 'Compression failed';

  @override
  String get compressImageOriginalLabel => 'ORIGINAL';

  @override
  String get compressImageOriginalSize => 'Keep size';

  @override
  String get compressImageSelectAll => 'Select Month';

  @override
  String get compressImageSelected => 'All Selected';

  @override
  String get compressVideoTitle => 'Video Compression';

  @override
  String get compressVideoSubtitle => 'Reduce size with minimal quality loss';

  @override
  String get compressVideoWarningTitle => 'Quality Warning';

  @override
  String get compressVideoWarningBody =>
      'Compression may slightly reduce clarity and bitrate, but most videos still look good on phones and sharing. Try a few first, then batch if you’re satisfied.';

  @override
  String get compressVideoTargetLabel => 'Target Bitrate';

  @override
  String get compressVideoBitrateLow => 'Smaller';

  @override
  String get compressVideoBitrateBalanced => 'Balanced';

  @override
  String get compressVideoBitrateHigh => 'Clearer';

  @override
  String get compressVideoThresholdLabel => 'Filter Threshold';

  @override
  String get compressVideoEstimate => 'Estimated';

  @override
  String compressVideoTimes(int arg1) {
    return 'Compressed $arg1 times';
  }

  @override
  String get compressVideoResultTitle => 'Compression Complete';

  @override
  String get compressVideoResultSaved => 'Space Saved';

  @override
  String get compressVideoResultCount => 'Videos Compressed';

  @override
  String get compressVideoDeleteOriginal => 'Delete Originals';

  @override
  String get compressVideoKeepOriginal => 'Keep Originals';

  @override
  String get compressVideoBefore => 'Original';

  @override
  String get compressVideoAfter => 'Compressed';

  @override
  String get compressVideoRatio => 'Compression Ratio';

  @override
  String get compressVideoAction => 'Start Compression';

  @override
  String get compressVideoCompressing => 'Compressing';

  @override
  String get compressVideoSelectHint => 'Select videos to compress';

  @override
  String get compressVideoError => 'Compression failed';

  @override
  String get feedTitle => 'Live Feed';

  @override
  String get feedFilterAll => 'All';

  @override
  String get feedFilterLive => 'Live';

  @override
  String get feedFilterVideo => 'Video';

  @override
  String get feedEmptyTitle => 'No Media';

  @override
  String get feedEmptySubtitle =>
      'Capture live photos or videos to see them here';

  @override
  String get feedSoundMuted => 'Sound Off';

  @override
  String get feedSoundUnmuted => 'Sound On';

  @override
  String get feedDeleteConfirmTitle => 'Move to Trash';

  @override
  String get feedDeleteConfirmMsg =>
      'Move this item to Trash? You can review and clean it in Organize.';

  @override
  String get feedDeleteButton => 'Move to Trash';

  @override
  String get feedCancelButton => 'Cancel';

  @override
  String get feedDeleteSuccess => 'Moved to Trash, review in Organize';

  @override
  String get feedTagLive => 'LIVE';

  @override
  String get feedTagVideo => 'VIDEO';

  @override
  String get feedShare => 'Share';

  @override
  String get feedLike => 'Favorite';

  @override
  String get feedLikesTitle => 'Likes';

  @override
  String get feedLikesNoItems => 'No liked photos or videos';

  @override
  String get feedLikesFolderNoItems => 'No items in folder';

  @override
  String get feedLikesCommentsHeader => 'Notes & Comments';

  @override
  String get feedLikesCommentUserMe => 'Me';

  @override
  String get feedLikesCopyComment => 'Copy';

  @override
  String get feedLikesCommentCopied => 'Copied to clipboard';

  @override
  String get feedLikesDeleteComment => 'Delete';

  @override
  String get feedLikesDeleteCommentTitle => 'Delete Note';

  @override
  String get feedLikesDeleteCommentMessage =>
      'Are you sure you want to delete this note?';

  @override
  String get feedLikesCommentPlaceholder => 'Add a note…';

  @override
  String get feedLikesSend => 'Send';

  @override
  String get feedLikesRemoveLike => 'Unlike';

  @override
  String get feedLikesRemoveLikeTitle => 'Unlike Photo';

  @override
  String get feedLikesRemoveLikeMessage =>
      'Remove this photo from your liked list?';

  @override
  String get feedLikesRemove => 'Remove';

  @override
  String get feedLikesDanmaku => 'Danmaku';

  @override
  String get feedLikesUnknownLocation => 'Unknown Location';

  @override
  String get feedLikesBack => 'Back';

  @override
  String get organizeTitle => 'Organize';

  @override
  String get organizeFilterTitle => 'Filter Media';

  @override
  String get organizeFilterType => 'Type';

  @override
  String get organizeFilterFolder => 'Folder';

  @override
  String get organizeFilterMonth => 'Month';

  @override
  String get organizeFilterApply => 'Apply';

  @override
  String get organizeFilterAll => 'All';

  @override
  String get organizeFilterImage => 'Images';

  @override
  String get organizeFilterVideo => 'Videos';

  @override
  String get organizeFilterLive => 'Live Photos';

  @override
  String get organizeViewTrash => 'View Trash Queue';

  @override
  String get organizeFilterCompletedTitle => 'Filter Completed';

  @override
  String organizeFilterCompletedSubtitle(String arg1) {
    return 'You\'ve reviewed all items in $arg1.';
  }

  @override
  String get organizeReviewAgain => 'Review Again (Release All)';

  @override
  String get organizeChangeFilter => 'Change Filter';

  @override
  String get organizeSelectMonth => 'Select Month';

  @override
  String get organizeEmptyStateTitle => 'All Caught Up!';

  @override
  String get organizeEmptyStateSubtitle =>
      'You\'ve organized this batch of media.';

  @override
  String get organizeEmptyStateButton => 'Load More';

  @override
  String organizeReadyNextBatch(int arg1) {
    return 'Ready for the next batch? ($arg1 items remaining)';
  }

  @override
  String get organizeContinue => 'Continue Organizing';

  @override
  String get organizeUndoSuccess => 'Undone';

  @override
  String get organizeKeep => 'KEEP';

  @override
  String get organizeTrash => 'TRASH';

  @override
  String get organizeLike => 'LIKE';

  @override
  String get organizeCurrentFolder => 'Current Folder';

  @override
  String organizeComboCount(int arg1) {
    return '$arg1 Combo';
  }

  @override
  String get organizeExifFilename => 'Filename';

  @override
  String get organizeExifResolution => 'Resolution';

  @override
  String get organizeExifSize => 'Size';

  @override
  String get organizeExifCamera => 'Camera';

  @override
  String get organizeExifLocation => 'Location';

  @override
  String get organizeExifIso => 'ISO';

  @override
  String get organizeExifShutter => 'Shutter';

  @override
  String get organizeExifFocal => 'Focal';

  @override
  String get organizeExifAperture => 'Aperture';

  @override
  String get organizeExifUnknownLocation => 'Unknown Location';

  @override
  String get organizeLiveBadge => 'LIVE';

  @override
  String get organizeActionInfo => 'Info';

  @override
  String get organizeActionClose => 'Close';

  @override
  String get organizeActionMute => 'Mute';

  @override
  String get organizeMonthlyTitle => 'Monthly Breakdown';

  @override
  String get organizeMonthlyDoneTitle => 'All organized for this month!';

  @override
  String get organizeMonthlyDoneButton => 'Back';

  @override
  String organizeMonthlyRemaining(int arg1) {
    return '$arg1 left';
  }

  @override
  String get organizeUndo => 'Undo';

  @override
  String get organizeTrashClean => 'Clean';

  @override
  String get organizeBack => 'Back';

  @override
  String get organizeSelected => 'Selected';

  @override
  String get organizeDone => 'Done';

  @override
  String get organizeDeleteReviewTitle => 'Review Trash';

  @override
  String get organizeDeleteReviewSubtitle =>
      'Review items before deleting. Uncheck to keep.';

  @override
  String get organizeCancel => 'Cancel';

  @override
  String organizeDeleteCount(int arg1) {
    return 'Delete ($arg1)';
  }

  @override
  String organizeRemoveCount(int arg1) {
    return 'Remove ($arg1)';
  }

  @override
  String get organizeRemoveFromTrashSuccess => 'Removed from Trash';

  @override
  String get organizeDeleteConfirmTitle => 'Confirm Delete';

  @override
  String organizeDeleteConfirmMessage(int arg1) {
    return 'Are you sure you want to delete $arg1 selected items? They will be moved to Trash.';
  }

  @override
  String get organizeDeleteConfirmButton => 'Delete';

  @override
  String get organizeClearMonth => 'Clear Month';

  @override
  String get organizeSelectSpecificMonth => 'Select a specific month';

  @override
  String get organizeNewFolder => 'New Album';

  @override
  String get organizeFolderNameHint => 'Album name';

  @override
  String get organizeCreate => 'Create';

  @override
  String organizeMoveTo(String arg1) {
    return 'Moved to $arg1';
  }

  @override
  String get organizeDeleteBatchSuccess => 'Items safely deleted';

  @override
  String get organizeDeepTitle => 'Deep Organize';

  @override
  String get organizeDeepScanning => 'Scanning Gallery…';

  @override
  String get organizeDeepComplete => 'Scan Complete';

  @override
  String organizeDeepDescDetailed(int arg1) {
    return 'This may take about $arg1 minutes depending on your gallery size. You can exit and let it run in the background.';
  }

  @override
  String get organizeDeepSimilarTitle => 'Similar Photos';

  @override
  String get organizeDeepSimilarSubtitle => 'Find and clean duplicate shots';

  @override
  String get organizeDeepLowQualityTitle => 'Low Quality';

  @override
  String get organizeDeepLowQualitySubtitle => 'Blurry, dark, and bad photos';

  @override
  String get organizeDeepVideoCompressTitle => 'Video Compression';

  @override
  String get organizeDeepVideoCompressSubtitle =>
      'Reduce size with minimal quality loss';

  @override
  String get organizeDeepImageCompressTitle => 'Photo Compression';

  @override
  String get organizeDeepImageCompressSubtitle =>
      'Compress large photos to save space';

  @override
  String get organizeReleaseDialogTitle => 'Release Kept Photos';

  @override
  String get organizeReleaseDialogContent =>
      'This will reset the photos you kept in this category, allowing you to review them again. Liked, trashed, and moved photos will not be affected.';

  @override
  String get organizeReleaseKeptButton => 'Release Kept Photos';

  @override
  String get organizeReleasedToast => 'Kept photos released';

  @override
  String get organizeViewLikesButton => 'View Favorites';

  @override
  String get organizeConfirm => 'Confirm';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsBack => 'Back';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsSelectLanguage => 'Select Language';

  @override
  String get settingsPrivacyPolicy => 'Privacy Policy';

  @override
  String get settingsTermsOfService => 'Terms of Service';

  @override
  String get settingsMuteVideos => 'Mute Videos by Default';

  @override
  String get settingsSoundEffects => 'Sound Effects';

  @override
  String get settingsHaptics => 'Haptic Feedback';

  @override
  String get settingsDarkTheme => 'Dark Theme';

  @override
  String get settingsBatchSize => 'Batch Size';

  @override
  String get settingsBatchFlowMode => 'Batch Transition Mode';

  @override
  String get settingsBatchFlowPause => 'Pause Per Batch';

  @override
  String get settingsBatchFlowContinuous => 'Continuous Flow';

  @override
  String get settingsBatchFlowDesc =>
      'Pause for batch review or seamlessly load the next batch';

  @override
  String get settingsQueueOrder => 'Queue Order';

  @override
  String get settingsOrderRandom => 'Random';

  @override
  String get settingsOrderTime => 'By Date';

  @override
  String get settingsAvatar => 'Assistant Avatar';

  @override
  String get settingsAvatarGirl => 'Girl';

  @override
  String get settingsAvatarBoy => 'Boy';

  @override
  String get settingsReleaseKept => 'Reset Kept Photos';

  @override
  String get settingsReleaseKeptDesc =>
      'Allow previously kept photos to appear in organize queue again';

  @override
  String get settingsReleased => 'Released';

  @override
  String get settingsReleaseDialogTitle => 'Reset Kept Photos?';

  @override
  String get settingsReleaseDialogContent =>
      'This will clear the kept status and let them appear in your organize queue again.';

  @override
  String get settingsConfirm => 'Confirm';

  @override
  String get settingsCancel => 'Cancel';

  @override
  String get settingsOpenSourceLicenses => 'Open Source Licenses';

  @override
  String get settingsVersion => 'Version';

  @override
  String get settingsCopyright => 'Copyright';

  @override
  String get settingsPrivacySec1Title => 'Local Processing';

  @override
  String get settingsPrivacySec1Content =>
      'Relive processes all your photos and videos completely on your device. We do not upload your media to any server or cloud storage.';

  @override
  String get settingsPrivacySec2Title => 'Storage Permission';

  @override
  String get settingsPrivacySec2Content =>
      'Media read permissions are only used to load photos and videos in your gallery. Silent deletion or file moving requires file access permission.';

  @override
  String get settingsPrivacySec3Title => 'On-device AI Analysis';

  @override
  String get settingsPrivacySec3Content =>
      'Image classification, similarity analysis, and face detection are executed locally using Google ML Kit. No facial data or analysis metadata leaves your device.';

  @override
  String get settingsPrivacySec4Title => 'Zero Data Collection';

  @override
  String get settingsPrivacySec4Content =>
      'We do not collect personal identifying information, tracking IDs, or analytics. Your photos belong to you only.';

  @override
  String get settingsWelcomeTitle => 'Welcome to Relive';

  @override
  String get settingsWelcomeSubtitle =>
      'Your fast, private, on-device gallery organizer';

  @override
  String get settingsWelcomeLangTitle => 'Choose Language';

  @override
  String get settingsWelcomeLangSubtitle =>
      'Select your preferred display language';

  @override
  String get settingsWelcomeTermsTitle => 'Terms & Privacy';

  @override
  String get settingsWelcomeAgree =>
      'I have read and agree to the Terms of Service & Privacy Policy';

  @override
  String get settingsWelcomePermTitle => 'Photo Access';

  @override
  String get settingsWelcomePermSubtitle =>
      'Relive requires access to your photos and videos to organize them';

  @override
  String get settingsWelcomeGrantPerm => 'Grant Permission';

  @override
  String get settingsWelcomeManageStorageTitle => 'Manage Files Permission';

  @override
  String get settingsWelcomeManageStorageDesc =>
      'Enable All Files Access for silent move and instant deletion without continuous system prompts';

  @override
  String get settingsWelcomePermGranted => 'Permission Granted';

  @override
  String get settingsWelcomeStartTitle => 'Ready to Relive';

  @override
  String get settingsWelcomeStartSubtitle =>
      'Start swiping through your photos and declutter your gallery in minutes';

  @override
  String get settingsWelcomeStartButton => 'Get Started';

  @override
  String get settingsWelcomeNext => 'Next';

  @override
  String get statsTitle => 'Shooting Stats';

  @override
  String get statsPeriodYear => 'Year';

  @override
  String get statsPeriodMonth => 'Month';

  @override
  String statsSummaryYear(String arg1, int arg2) {
    return '$arg1: $arg2 items';
  }

  @override
  String statsSummaryMonth(String arg1, int arg2) {
    return '$arg1: $arg2 items';
  }

  @override
  String statsItemsDetail(int arg1, int arg2) {
    return '$arg1 Photos · $arg2 Videos';
  }

  @override
  String statsScreenshotsCount(int arg1) {
    return '$arg1 Screenshots';
  }

  @override
  String get statsVideoTitle => 'Video Recorded';

  @override
  String statsVideoDurationMins(int arg1) {
    return '$arg1 mins';
  }

  @override
  String get statsVideoDurationLessThanOne => '< 1 min';

  @override
  String statsMovieRatio(String arg1, String arg2) {
    return 'Equiv. to $arg1 x $arg2';
  }

  @override
  String statsMovieShortDrama(String arg1) {
    return 'Equiv. to $arg1 short series';
  }

  @override
  String statsMovieTvSeries(String arg1) {
    return 'Equiv. to $arg1 TV episodes';
  }

  @override
  String get statsLocationTitle => 'Locations';

  @override
  String statsLocationCount(int arg1) {
    return '$arg1 Places';
  }

  @override
  String get statsLikesTitle => 'Favorites';

  @override
  String get statsActiveDayTitle => 'Most Active Day';

  @override
  String statsMostActiveDetail(String arg1, int arg2) {
    return '$arg1 ($arg2 items)';
  }

  @override
  String get statsActiveEmpty => '-';

  @override
  String get statsHeatmapTitle => 'Activity Heatmap';

  @override
  String get statsHeatmapLess => 'Less';

  @override
  String get statsHeatmapMore => 'More';

  @override
  String get statsBack => 'Back';

  @override
  String get navTools => 'Clean';

  @override
  String get organizeActionShare => 'Share';

  @override
  String get organizeSelectAll => 'Select All';

  @override
  String get organizeDeselectAll => 'Deselect All';

  @override
  String organizeDeleteCountWithSize(int count, String size) {
    return 'Delete $count ($size)';
  }

  @override
  String organizeReleaseSpaceSummary(String size) {
    return 'Selected $size to free up';
  }

  @override
  String get likesViewGrid => 'Grid View';

  @override
  String get likesViewImmersive => 'Immersive View';

  @override
  String cleanSimilarKeepCount(int kept, int delete) {
    return 'Keep $kept, delete $delete';
  }

  @override
  String get compressSortByDate => 'Latest';

  @override
  String get compressSortBySize => 'Largest';

  @override
  String get statsOrganizeProgressTitle => 'Organize Achievements';

  @override
  String get statsOrganizedCount => 'Organized';

  @override
  String get statsTrashedCount => 'Cleaned';

  @override
  String get statsSavedSpace => 'Space Freed';

  @override
  String get statsOrganizeThisMonth => 'Organize this month';

  @override
  String get settingsDataGroupTitle => 'Data & Queue';

  @override
  String get settingsReplayOnboarding => 'View Quick Guide';
}
