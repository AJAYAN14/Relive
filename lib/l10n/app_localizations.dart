import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Relive'**
  String get appName;

  /// No description provided for @navOrganize.
  ///
  /// In en, this message translates to:
  /// **'Organize'**
  String get navOrganize;

  /// No description provided for @navLiveFeed.
  ///
  /// In en, this message translates to:
  /// **'Live Feed'**
  String get navLiveFeed;

  /// No description provided for @navStats.
  ///
  /// In en, this message translates to:
  /// **'Stats'**
  String get navStats;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @navClean.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get navClean;

  /// No description provided for @navCompress.
  ///
  /// In en, this message translates to:
  /// **'Compress'**
  String get navCompress;

  /// No description provided for @splashSlogan.
  ///
  /// In en, this message translates to:
  /// **'Privacy-first Photo Organizer'**
  String get splashSlogan;

  /// No description provided for @uiAppName.
  ///
  /// In en, this message translates to:
  /// **'Relive'**
  String get uiAppName;

  /// No description provided for @cleanTitle.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get cleanTitle;

  /// No description provided for @cleanTabSimilar.
  ///
  /// In en, this message translates to:
  /// **'Similar'**
  String get cleanTabSimilar;

  /// No description provided for @cleanTabLowQuality.
  ///
  /// In en, this message translates to:
  /// **'Low Quality'**
  String get cleanTabLowQuality;

  /// No description provided for @cleanScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning…'**
  String get cleanScanning;

  /// No description provided for @cleanScanningWait.
  ///
  /// In en, this message translates to:
  /// **'Please wait…'**
  String get cleanScanningWait;

  /// No description provided for @cleanScanningDescription.
  ///
  /// In en, this message translates to:
  /// **'Analyzing photos on your device. This may take a few moments.'**
  String get cleanScanningDescription;

  /// No description provided for @cleanStop.
  ///
  /// In en, this message translates to:
  /// **'Stop'**
  String get cleanStop;

  /// No description provided for @cleanDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get cleanDone;

  /// No description provided for @cleanAllCaughtUp.
  ///
  /// In en, this message translates to:
  /// **'You\'re all caught up!'**
  String get cleanAllCaughtUp;

  /// No description provided for @cleanNoSimilarFound.
  ///
  /// In en, this message translates to:
  /// **'No similar photos found'**
  String get cleanNoSimilarFound;

  /// No description provided for @cleanSimilarDoneDescription.
  ///
  /// In en, this message translates to:
  /// **'Your library is tidy and organized.'**
  String get cleanSimilarDoneDescription;

  /// No description provided for @cleanNoLowQualityFound.
  ///
  /// In en, this message translates to:
  /// **'No low quality photos found'**
  String get cleanNoLowQualityFound;

  /// No description provided for @cleanLowQualityDoneDescription.
  ///
  /// In en, this message translates to:
  /// **'All scanned photos meet clarity standards.'**
  String get cleanLowQualityDoneDescription;

  /// No description provided for @cleanSimilarCount.
  ///
  /// In en, this message translates to:
  /// **'Similar ({arg1})'**
  String cleanSimilarCount(int arg1);

  /// No description provided for @cleanSelectBest.
  ///
  /// In en, this message translates to:
  /// **'Select the best photo to keep'**
  String get cleanSelectBest;

  /// No description provided for @cleanKeepSelected.
  ///
  /// In en, this message translates to:
  /// **'Keep Selected'**
  String get cleanKeepSelected;

  /// No description provided for @cleanKeepAll.
  ///
  /// In en, this message translates to:
  /// **'Keep All'**
  String get cleanKeepAll;

  /// No description provided for @cleanDeleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete All'**
  String get cleanDeleteAll;

  /// No description provided for @cleanDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get cleanDelete;

  /// No description provided for @cleanKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get cleanKeep;

  /// No description provided for @cleanSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get cleanSkip;

  /// No description provided for @cleanUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get cleanUndo;

  /// No description provided for @cleanItemsCount.
  ///
  /// In en, this message translates to:
  /// **'{arg1} items'**
  String cleanItemsCount(int arg1);

  /// No description provided for @cleanPendingTrashCount.
  ///
  /// In en, this message translates to:
  /// **'{arg1}'**
  String cleanPendingTrashCount(int arg1);

  /// No description provided for @cleanTrashButton.
  ///
  /// In en, this message translates to:
  /// **'Clean Trash'**
  String get cleanTrashButton;

  /// No description provided for @cleanReasonBlur.
  ///
  /// In en, this message translates to:
  /// **'Blurry'**
  String get cleanReasonBlur;

  /// No description provided for @cleanReasonUnderexposed.
  ///
  /// In en, this message translates to:
  /// **'Underexposed'**
  String get cleanReasonUnderexposed;

  /// No description provided for @cleanReasonOverexposed.
  ///
  /// In en, this message translates to:
  /// **'Overexposed'**
  String get cleanReasonOverexposed;

  /// No description provided for @cleanReasonSmallFile.
  ///
  /// In en, this message translates to:
  /// **'Small File'**
  String get cleanReasonSmallFile;

  /// No description provided for @cleanReasonLowResolution.
  ///
  /// In en, this message translates to:
  /// **'Low Resolution'**
  String get cleanReasonLowResolution;

  /// No description provided for @cleanReasonClosedEyes.
  ///
  /// In en, this message translates to:
  /// **'Closed Eyes'**
  String get cleanReasonClosedEyes;

  /// No description provided for @cleanReasonSolidColor.
  ///
  /// In en, this message translates to:
  /// **'Solid Color'**
  String get cleanReasonSolidColor;

  /// No description provided for @cleanConfirmDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Clean Photos'**
  String get cleanConfirmDeleteTitle;

  /// No description provided for @cleanConfirmDeleteMsg.
  ///
  /// In en, this message translates to:
  /// **'Do you want to move {arg1} selected photos to Trash?'**
  String cleanConfirmDeleteMsg(int arg1);

  /// No description provided for @cleanCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cleanCancel;

  /// No description provided for @cleanConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get cleanConfirm;

  /// No description provided for @compressTitle.
  ///
  /// In en, this message translates to:
  /// **'Media Compression'**
  String get compressTitle;

  /// No description provided for @compressTabImage.
  ///
  /// In en, this message translates to:
  /// **'Image'**
  String get compressTabImage;

  /// No description provided for @compressTabVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get compressTabVideo;

  /// No description provided for @compressBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get compressBack;

  /// No description provided for @compressImageTitle.
  ///
  /// In en, this message translates to:
  /// **'Image Compression'**
  String get compressImageTitle;

  /// No description provided for @compressImageSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Compress photos to save space'**
  String get compressImageSubtitle;

  /// No description provided for @compressImageWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Quality Notice'**
  String get compressImageWarningTitle;

  /// No description provided for @compressImageWarningBody.
  ///
  /// In en, this message translates to:
  /// **'Compression reduces quality. Try a few images first, then batch if satisfied.'**
  String get compressImageWarningBody;

  /// No description provided for @compressImageThresholdLabel.
  ///
  /// In en, this message translates to:
  /// **'Filter Threshold'**
  String get compressImageThresholdLabel;

  /// No description provided for @compressImageResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Compression Complete'**
  String get compressImageResultTitle;

  /// No description provided for @compressImageResultSaved.
  ///
  /// In en, this message translates to:
  /// **'Space Saved'**
  String get compressImageResultSaved;

  /// No description provided for @compressImageResultCount.
  ///
  /// In en, this message translates to:
  /// **'Images Compressed'**
  String get compressImageResultCount;

  /// No description provided for @compressImageDeleteOriginal.
  ///
  /// In en, this message translates to:
  /// **'Delete Originals'**
  String get compressImageDeleteOriginal;

  /// No description provided for @compressImageKeepOriginal.
  ///
  /// In en, this message translates to:
  /// **'Keep Originals'**
  String get compressImageKeepOriginal;

  /// No description provided for @compressImageBefore.
  ///
  /// In en, this message translates to:
  /// **'Before'**
  String get compressImageBefore;

  /// No description provided for @compressImageAfter.
  ///
  /// In en, this message translates to:
  /// **'After'**
  String get compressImageAfter;

  /// No description provided for @compressImageRatio.
  ///
  /// In en, this message translates to:
  /// **'Compression Ratio'**
  String get compressImageRatio;

  /// No description provided for @compressImageAction.
  ///
  /// In en, this message translates to:
  /// **'Start Compression'**
  String get compressImageAction;

  /// No description provided for @compressImageCompressing.
  ///
  /// In en, this message translates to:
  /// **'Compressing'**
  String get compressImageCompressing;

  /// No description provided for @compressImageSelectHint.
  ///
  /// In en, this message translates to:
  /// **'Select images to compress'**
  String get compressImageSelectHint;

  /// No description provided for @compressImageError.
  ///
  /// In en, this message translates to:
  /// **'Compression failed'**
  String get compressImageError;

  /// No description provided for @compressImageOriginalLabel.
  ///
  /// In en, this message translates to:
  /// **'ORIGINAL'**
  String get compressImageOriginalLabel;

  /// No description provided for @compressImageOriginalSize.
  ///
  /// In en, this message translates to:
  /// **'Keep size'**
  String get compressImageOriginalSize;

  /// No description provided for @compressImageSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select Month'**
  String get compressImageSelectAll;

  /// No description provided for @compressImageSelected.
  ///
  /// In en, this message translates to:
  /// **'All Selected'**
  String get compressImageSelected;

  /// No description provided for @compressVideoTitle.
  ///
  /// In en, this message translates to:
  /// **'Video Compression'**
  String get compressVideoTitle;

  /// No description provided for @compressVideoSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reduce size with minimal quality loss'**
  String get compressVideoSubtitle;

  /// No description provided for @compressVideoWarningTitle.
  ///
  /// In en, this message translates to:
  /// **'Quality Warning'**
  String get compressVideoWarningTitle;

  /// No description provided for @compressVideoWarningBody.
  ///
  /// In en, this message translates to:
  /// **'Compression may slightly reduce clarity and bitrate, but most videos still look good on phones and sharing. Try a few first, then batch if you’re satisfied.'**
  String get compressVideoWarningBody;

  /// No description provided for @compressVideoTargetLabel.
  ///
  /// In en, this message translates to:
  /// **'Target Bitrate'**
  String get compressVideoTargetLabel;

  /// No description provided for @compressVideoBitrateLow.
  ///
  /// In en, this message translates to:
  /// **'Smaller'**
  String get compressVideoBitrateLow;

  /// No description provided for @compressVideoBitrateBalanced.
  ///
  /// In en, this message translates to:
  /// **'Balanced'**
  String get compressVideoBitrateBalanced;

  /// No description provided for @compressVideoBitrateHigh.
  ///
  /// In en, this message translates to:
  /// **'Clearer'**
  String get compressVideoBitrateHigh;

  /// No description provided for @compressVideoThresholdLabel.
  ///
  /// In en, this message translates to:
  /// **'Filter Threshold'**
  String get compressVideoThresholdLabel;

  /// No description provided for @compressVideoEstimate.
  ///
  /// In en, this message translates to:
  /// **'Estimated'**
  String get compressVideoEstimate;

  /// No description provided for @compressVideoTimes.
  ///
  /// In en, this message translates to:
  /// **'Compressed {arg1} times'**
  String compressVideoTimes(int arg1);

  /// No description provided for @compressVideoResultTitle.
  ///
  /// In en, this message translates to:
  /// **'Compression Complete'**
  String get compressVideoResultTitle;

  /// No description provided for @compressVideoResultSaved.
  ///
  /// In en, this message translates to:
  /// **'Space Saved'**
  String get compressVideoResultSaved;

  /// No description provided for @compressVideoResultCount.
  ///
  /// In en, this message translates to:
  /// **'Videos Compressed'**
  String get compressVideoResultCount;

  /// No description provided for @compressVideoDeleteOriginal.
  ///
  /// In en, this message translates to:
  /// **'Delete Originals'**
  String get compressVideoDeleteOriginal;

  /// No description provided for @compressVideoKeepOriginal.
  ///
  /// In en, this message translates to:
  /// **'Keep Originals'**
  String get compressVideoKeepOriginal;

  /// No description provided for @compressVideoBefore.
  ///
  /// In en, this message translates to:
  /// **'Original'**
  String get compressVideoBefore;

  /// No description provided for @compressVideoAfter.
  ///
  /// In en, this message translates to:
  /// **'Compressed'**
  String get compressVideoAfter;

  /// No description provided for @compressVideoRatio.
  ///
  /// In en, this message translates to:
  /// **'Compression Ratio'**
  String get compressVideoRatio;

  /// No description provided for @compressVideoAction.
  ///
  /// In en, this message translates to:
  /// **'Start Compression'**
  String get compressVideoAction;

  /// No description provided for @compressVideoCompressing.
  ///
  /// In en, this message translates to:
  /// **'Compressing'**
  String get compressVideoCompressing;

  /// No description provided for @compressVideoSelectHint.
  ///
  /// In en, this message translates to:
  /// **'Select videos to compress'**
  String get compressVideoSelectHint;

  /// No description provided for @compressVideoError.
  ///
  /// In en, this message translates to:
  /// **'Compression failed'**
  String get compressVideoError;

  /// No description provided for @feedTitle.
  ///
  /// In en, this message translates to:
  /// **'Live Feed'**
  String get feedTitle;

  /// No description provided for @feedFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get feedFilterAll;

  /// No description provided for @feedFilterLive.
  ///
  /// In en, this message translates to:
  /// **'Live'**
  String get feedFilterLive;

  /// No description provided for @feedFilterVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get feedFilterVideo;

  /// No description provided for @feedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No Media'**
  String get feedEmptyTitle;

  /// No description provided for @feedEmptySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Capture live photos or videos to see them here'**
  String get feedEmptySubtitle;

  /// No description provided for @feedSoundMuted.
  ///
  /// In en, this message translates to:
  /// **'Sound Off'**
  String get feedSoundMuted;

  /// No description provided for @feedSoundUnmuted.
  ///
  /// In en, this message translates to:
  /// **'Sound On'**
  String get feedSoundUnmuted;

  /// No description provided for @feedDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Move to Trash'**
  String get feedDeleteConfirmTitle;

  /// No description provided for @feedDeleteConfirmMsg.
  ///
  /// In en, this message translates to:
  /// **'Move this item to Trash? You can review and clean it in Organize.'**
  String get feedDeleteConfirmMsg;

  /// No description provided for @feedDeleteButton.
  ///
  /// In en, this message translates to:
  /// **'Move to Trash'**
  String get feedDeleteButton;

  /// No description provided for @feedCancelButton.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get feedCancelButton;

  /// No description provided for @feedDeleteSuccess.
  ///
  /// In en, this message translates to:
  /// **'Moved to Trash, review in Organize'**
  String get feedDeleteSuccess;

  /// No description provided for @feedTagLive.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get feedTagLive;

  /// No description provided for @feedTagVideo.
  ///
  /// In en, this message translates to:
  /// **'VIDEO'**
  String get feedTagVideo;

  /// No description provided for @feedShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get feedShare;

  /// No description provided for @feedLike.
  ///
  /// In en, this message translates to:
  /// **'Favorite'**
  String get feedLike;

  /// No description provided for @feedLikesTitle.
  ///
  /// In en, this message translates to:
  /// **'Likes'**
  String get feedLikesTitle;

  /// No description provided for @feedLikesNoItems.
  ///
  /// In en, this message translates to:
  /// **'No liked photos or videos'**
  String get feedLikesNoItems;

  /// No description provided for @feedLikesFolderNoItems.
  ///
  /// In en, this message translates to:
  /// **'No items in folder'**
  String get feedLikesFolderNoItems;

  /// No description provided for @feedLikesCommentsHeader.
  ///
  /// In en, this message translates to:
  /// **'Notes & Comments'**
  String get feedLikesCommentsHeader;

  /// No description provided for @feedLikesCommentUserMe.
  ///
  /// In en, this message translates to:
  /// **'Me'**
  String get feedLikesCommentUserMe;

  /// No description provided for @feedLikesCopyComment.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get feedLikesCopyComment;

  /// No description provided for @feedLikesCommentCopied.
  ///
  /// In en, this message translates to:
  /// **'Copied to clipboard'**
  String get feedLikesCommentCopied;

  /// No description provided for @feedLikesDeleteComment.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get feedLikesDeleteComment;

  /// No description provided for @feedLikesDeleteCommentTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete Note'**
  String get feedLikesDeleteCommentTitle;

  /// No description provided for @feedLikesDeleteCommentMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete this note?'**
  String get feedLikesDeleteCommentMessage;

  /// No description provided for @feedLikesCommentPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'Add a note…'**
  String get feedLikesCommentPlaceholder;

  /// No description provided for @feedLikesSend.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get feedLikesSend;

  /// No description provided for @feedLikesRemoveLike.
  ///
  /// In en, this message translates to:
  /// **'Unlike'**
  String get feedLikesRemoveLike;

  /// No description provided for @feedLikesRemoveLikeTitle.
  ///
  /// In en, this message translates to:
  /// **'Unlike Photo'**
  String get feedLikesRemoveLikeTitle;

  /// No description provided for @feedLikesRemoveLikeMessage.
  ///
  /// In en, this message translates to:
  /// **'Remove this photo from your liked list?'**
  String get feedLikesRemoveLikeMessage;

  /// No description provided for @feedLikesRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get feedLikesRemove;

  /// No description provided for @feedLikesDanmaku.
  ///
  /// In en, this message translates to:
  /// **'Danmaku'**
  String get feedLikesDanmaku;

  /// No description provided for @feedLikesUnknownLocation.
  ///
  /// In en, this message translates to:
  /// **'Unknown Location'**
  String get feedLikesUnknownLocation;

  /// No description provided for @feedLikesBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get feedLikesBack;

  /// No description provided for @organizeTitle.
  ///
  /// In en, this message translates to:
  /// **'Organize'**
  String get organizeTitle;

  /// No description provided for @organizeFilterTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter Media'**
  String get organizeFilterTitle;

  /// No description provided for @organizeFilterType.
  ///
  /// In en, this message translates to:
  /// **'Type'**
  String get organizeFilterType;

  /// No description provided for @organizeFilterFolder.
  ///
  /// In en, this message translates to:
  /// **'Folder'**
  String get organizeFilterFolder;

  /// No description provided for @organizeFilterMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get organizeFilterMonth;

  /// No description provided for @organizeFilterApply.
  ///
  /// In en, this message translates to:
  /// **'Apply'**
  String get organizeFilterApply;

  /// No description provided for @organizeFilterAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get organizeFilterAll;

  /// No description provided for @organizeFilterImage.
  ///
  /// In en, this message translates to:
  /// **'Images'**
  String get organizeFilterImage;

  /// No description provided for @organizeFilterVideo.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get organizeFilterVideo;

  /// No description provided for @organizeFilterLive.
  ///
  /// In en, this message translates to:
  /// **'Live Photos'**
  String get organizeFilterLive;

  /// No description provided for @organizeViewTrash.
  ///
  /// In en, this message translates to:
  /// **'View Trash Queue'**
  String get organizeViewTrash;

  /// No description provided for @organizeFilterCompletedTitle.
  ///
  /// In en, this message translates to:
  /// **'Filter Completed'**
  String get organizeFilterCompletedTitle;

  /// No description provided for @organizeFilterCompletedSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You\'ve reviewed all items in {arg1}.'**
  String organizeFilterCompletedSubtitle(String arg1);

  /// No description provided for @organizeReviewAgain.
  ///
  /// In en, this message translates to:
  /// **'Review Again (Release All)'**
  String get organizeReviewAgain;

  /// No description provided for @organizeChangeFilter.
  ///
  /// In en, this message translates to:
  /// **'Change Filter'**
  String get organizeChangeFilter;

  /// No description provided for @organizeSelectMonth.
  ///
  /// In en, this message translates to:
  /// **'Select Month'**
  String get organizeSelectMonth;

  /// No description provided for @organizeEmptyStateTitle.
  ///
  /// In en, this message translates to:
  /// **'All Caught Up!'**
  String get organizeEmptyStateTitle;

  /// No description provided for @organizeEmptyStateSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You\'ve organized this batch of media.'**
  String get organizeEmptyStateSubtitle;

  /// No description provided for @organizeEmptyStateButton.
  ///
  /// In en, this message translates to:
  /// **'Load More'**
  String get organizeEmptyStateButton;

  /// No description provided for @organizeReadyNextBatch.
  ///
  /// In en, this message translates to:
  /// **'Ready for the next batch? ({arg1} items remaining)'**
  String organizeReadyNextBatch(int arg1);

  /// No description provided for @organizeContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue Organizing'**
  String get organizeContinue;

  /// No description provided for @organizeUndoSuccess.
  ///
  /// In en, this message translates to:
  /// **'Undone'**
  String get organizeUndoSuccess;

  /// No description provided for @organizeKeep.
  ///
  /// In en, this message translates to:
  /// **'KEEP'**
  String get organizeKeep;

  /// No description provided for @organizeTrash.
  ///
  /// In en, this message translates to:
  /// **'TRASH'**
  String get organizeTrash;

  /// No description provided for @organizeLike.
  ///
  /// In en, this message translates to:
  /// **'LIKE'**
  String get organizeLike;

  /// No description provided for @organizeCurrentFolder.
  ///
  /// In en, this message translates to:
  /// **'Current Folder'**
  String get organizeCurrentFolder;

  /// No description provided for @organizeComboCount.
  ///
  /// In en, this message translates to:
  /// **'{arg1} Combo'**
  String organizeComboCount(int arg1);

  /// No description provided for @organizeExifFilename.
  ///
  /// In en, this message translates to:
  /// **'Filename'**
  String get organizeExifFilename;

  /// No description provided for @organizeExifResolution.
  ///
  /// In en, this message translates to:
  /// **'Resolution'**
  String get organizeExifResolution;

  /// No description provided for @organizeExifSize.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get organizeExifSize;

  /// No description provided for @organizeExifCamera.
  ///
  /// In en, this message translates to:
  /// **'Camera'**
  String get organizeExifCamera;

  /// No description provided for @organizeExifLocation.
  ///
  /// In en, this message translates to:
  /// **'Location'**
  String get organizeExifLocation;

  /// No description provided for @organizeExifIso.
  ///
  /// In en, this message translates to:
  /// **'ISO'**
  String get organizeExifIso;

  /// No description provided for @organizeExifShutter.
  ///
  /// In en, this message translates to:
  /// **'Shutter'**
  String get organizeExifShutter;

  /// No description provided for @organizeExifFocal.
  ///
  /// In en, this message translates to:
  /// **'Focal'**
  String get organizeExifFocal;

  /// No description provided for @organizeExifAperture.
  ///
  /// In en, this message translates to:
  /// **'Aperture'**
  String get organizeExifAperture;

  /// No description provided for @organizeExifUnknownLocation.
  ///
  /// In en, this message translates to:
  /// **'Unknown Location'**
  String get organizeExifUnknownLocation;

  /// No description provided for @organizeLiveBadge.
  ///
  /// In en, this message translates to:
  /// **'LIVE'**
  String get organizeLiveBadge;

  /// No description provided for @organizeActionInfo.
  ///
  /// In en, this message translates to:
  /// **'Info'**
  String get organizeActionInfo;

  /// No description provided for @organizeActionClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get organizeActionClose;

  /// No description provided for @organizeActionMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get organizeActionMute;

  /// No description provided for @organizeMonthlyTitle.
  ///
  /// In en, this message translates to:
  /// **'Monthly Breakdown'**
  String get organizeMonthlyTitle;

  /// No description provided for @organizeMonthlyDoneTitle.
  ///
  /// In en, this message translates to:
  /// **'All organized for this month!'**
  String get organizeMonthlyDoneTitle;

  /// No description provided for @organizeMonthlyDoneButton.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get organizeMonthlyDoneButton;

  /// No description provided for @organizeMonthlyRemaining.
  ///
  /// In en, this message translates to:
  /// **'{arg1} left'**
  String organizeMonthlyRemaining(int arg1);

  /// No description provided for @organizeUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get organizeUndo;

  /// No description provided for @organizeTrashClean.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get organizeTrashClean;

  /// No description provided for @organizeBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get organizeBack;

  /// No description provided for @organizeSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected'**
  String get organizeSelected;

  /// No description provided for @organizeDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get organizeDone;

  /// No description provided for @organizeDeleteReviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review Trash'**
  String get organizeDeleteReviewTitle;

  /// No description provided for @organizeDeleteReviewSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Review items before deleting. Uncheck to keep.'**
  String get organizeDeleteReviewSubtitle;

  /// No description provided for @organizeCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get organizeCancel;

  /// No description provided for @organizeDeleteCount.
  ///
  /// In en, this message translates to:
  /// **'Delete ({arg1})'**
  String organizeDeleteCount(int arg1);

  /// No description provided for @organizeRemoveCount.
  ///
  /// In en, this message translates to:
  /// **'Remove ({arg1})'**
  String organizeRemoveCount(int arg1);

  /// No description provided for @organizeRemoveFromTrashSuccess.
  ///
  /// In en, this message translates to:
  /// **'Removed from Trash'**
  String get organizeRemoveFromTrashSuccess;

  /// No description provided for @organizeDeleteConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm Delete'**
  String get organizeDeleteConfirmTitle;

  /// No description provided for @organizeDeleteConfirmMessage.
  ///
  /// In en, this message translates to:
  /// **'Are you sure you want to delete {arg1} selected items? They will be moved to Trash.'**
  String organizeDeleteConfirmMessage(int arg1);

  /// No description provided for @organizeDeleteConfirmButton.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get organizeDeleteConfirmButton;

  /// No description provided for @organizeClearMonth.
  ///
  /// In en, this message translates to:
  /// **'Clear Month'**
  String get organizeClearMonth;

  /// No description provided for @organizeSelectSpecificMonth.
  ///
  /// In en, this message translates to:
  /// **'Select a specific month'**
  String get organizeSelectSpecificMonth;

  /// No description provided for @organizeNewFolder.
  ///
  /// In en, this message translates to:
  /// **'New Album'**
  String get organizeNewFolder;

  /// No description provided for @organizeFolderNameHint.
  ///
  /// In en, this message translates to:
  /// **'Album name'**
  String get organizeFolderNameHint;

  /// No description provided for @organizeCreate.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get organizeCreate;

  /// No description provided for @organizeMoveTo.
  ///
  /// In en, this message translates to:
  /// **'Moved to {arg1}'**
  String organizeMoveTo(String arg1);

  /// No description provided for @organizeDeleteBatchSuccess.
  ///
  /// In en, this message translates to:
  /// **'Items safely deleted'**
  String get organizeDeleteBatchSuccess;

  /// No description provided for @organizeDeepTitle.
  ///
  /// In en, this message translates to:
  /// **'Deep Organize'**
  String get organizeDeepTitle;

  /// No description provided for @organizeDeepScanning.
  ///
  /// In en, this message translates to:
  /// **'Scanning Gallery…'**
  String get organizeDeepScanning;

  /// No description provided for @organizeDeepComplete.
  ///
  /// In en, this message translates to:
  /// **'Scan Complete'**
  String get organizeDeepComplete;

  /// No description provided for @organizeDeepDescDetailed.
  ///
  /// In en, this message translates to:
  /// **'This may take about {arg1} minutes depending on your gallery size. You can exit and let it run in the background.'**
  String organizeDeepDescDetailed(int arg1);

  /// No description provided for @organizeDeepSimilarTitle.
  ///
  /// In en, this message translates to:
  /// **'Similar Photos'**
  String get organizeDeepSimilarTitle;

  /// No description provided for @organizeDeepSimilarSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Find and clean duplicate shots'**
  String get organizeDeepSimilarSubtitle;

  /// No description provided for @organizeDeepLowQualityTitle.
  ///
  /// In en, this message translates to:
  /// **'Low Quality'**
  String get organizeDeepLowQualityTitle;

  /// No description provided for @organizeDeepLowQualitySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Blurry, dark, and bad photos'**
  String get organizeDeepLowQualitySubtitle;

  /// No description provided for @organizeDeepVideoCompressTitle.
  ///
  /// In en, this message translates to:
  /// **'Video Compression'**
  String get organizeDeepVideoCompressTitle;

  /// No description provided for @organizeDeepVideoCompressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Reduce size with minimal quality loss'**
  String get organizeDeepVideoCompressSubtitle;

  /// No description provided for @organizeDeepImageCompressTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo Compression'**
  String get organizeDeepImageCompressTitle;

  /// No description provided for @organizeDeepImageCompressSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Compress large photos to save space'**
  String get organizeDeepImageCompressSubtitle;

  /// No description provided for @organizeReleaseDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Release Kept Photos'**
  String get organizeReleaseDialogTitle;

  /// No description provided for @organizeReleaseDialogContent.
  ///
  /// In en, this message translates to:
  /// **'This will reset the photos you kept in this category, allowing you to review them again. Liked, trashed, and moved photos will not be affected.'**
  String get organizeReleaseDialogContent;

  /// No description provided for @organizeReleaseKeptButton.
  ///
  /// In en, this message translates to:
  /// **'Release Kept Photos'**
  String get organizeReleaseKeptButton;

  /// No description provided for @organizeReleasedToast.
  ///
  /// In en, this message translates to:
  /// **'Kept photos released'**
  String get organizeReleasedToast;

  /// No description provided for @organizeViewLikesButton.
  ///
  /// In en, this message translates to:
  /// **'View Favorites'**
  String get organizeViewLikesButton;

  /// No description provided for @organizeConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get organizeConfirm;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get settingsBack;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsSelectLanguage.
  ///
  /// In en, this message translates to:
  /// **'Select Language'**
  String get settingsSelectLanguage;

  /// No description provided for @settingsPrivacyPolicy.
  ///
  /// In en, this message translates to:
  /// **'Privacy Policy'**
  String get settingsPrivacyPolicy;

  /// No description provided for @settingsTermsOfService.
  ///
  /// In en, this message translates to:
  /// **'Terms of Service'**
  String get settingsTermsOfService;

  /// No description provided for @settingsMuteVideos.
  ///
  /// In en, this message translates to:
  /// **'Mute Videos by Default'**
  String get settingsMuteVideos;

  /// No description provided for @settingsSoundEffects.
  ///
  /// In en, this message translates to:
  /// **'Sound Effects'**
  String get settingsSoundEffects;

  /// No description provided for @settingsHaptics.
  ///
  /// In en, this message translates to:
  /// **'Haptic Feedback'**
  String get settingsHaptics;

  /// No description provided for @settingsDarkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark Theme'**
  String get settingsDarkTheme;

  /// No description provided for @settingsBatchSize.
  ///
  /// In en, this message translates to:
  /// **'Batch Size'**
  String get settingsBatchSize;

  /// No description provided for @settingsBatchFlowMode.
  ///
  /// In en, this message translates to:
  /// **'Batch Transition Mode'**
  String get settingsBatchFlowMode;

  /// No description provided for @settingsBatchFlowPause.
  ///
  /// In en, this message translates to:
  /// **'Pause Per Batch'**
  String get settingsBatchFlowPause;

  /// No description provided for @settingsBatchFlowContinuous.
  ///
  /// In en, this message translates to:
  /// **'Continuous Flow'**
  String get settingsBatchFlowContinuous;

  /// No description provided for @settingsBatchFlowDesc.
  ///
  /// In en, this message translates to:
  /// **'Pause for batch review or seamlessly load the next batch'**
  String get settingsBatchFlowDesc;

  /// No description provided for @settingsQueueOrder.
  ///
  /// In en, this message translates to:
  /// **'Queue Order'**
  String get settingsQueueOrder;

  /// No description provided for @settingsOrderRandom.
  ///
  /// In en, this message translates to:
  /// **'Random'**
  String get settingsOrderRandom;

  /// No description provided for @settingsOrderTime.
  ///
  /// In en, this message translates to:
  /// **'By Date'**
  String get settingsOrderTime;

  /// No description provided for @settingsAvatar.
  ///
  /// In en, this message translates to:
  /// **'Assistant Avatar'**
  String get settingsAvatar;

  /// No description provided for @settingsAvatarGirl.
  ///
  /// In en, this message translates to:
  /// **'Girl'**
  String get settingsAvatarGirl;

  /// No description provided for @settingsAvatarBoy.
  ///
  /// In en, this message translates to:
  /// **'Boy'**
  String get settingsAvatarBoy;

  /// No description provided for @settingsReleaseKept.
  ///
  /// In en, this message translates to:
  /// **'Reset Kept Photos'**
  String get settingsReleaseKept;

  /// No description provided for @settingsReleaseKeptDesc.
  ///
  /// In en, this message translates to:
  /// **'Allow previously kept photos to appear in organize queue again'**
  String get settingsReleaseKeptDesc;

  /// No description provided for @settingsReleased.
  ///
  /// In en, this message translates to:
  /// **'Released'**
  String get settingsReleased;

  /// No description provided for @settingsReleaseDialogTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset Kept Photos?'**
  String get settingsReleaseDialogTitle;

  /// No description provided for @settingsReleaseDialogContent.
  ///
  /// In en, this message translates to:
  /// **'This will clear the kept status and let them appear in your organize queue again.'**
  String get settingsReleaseDialogContent;

  /// No description provided for @settingsConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get settingsConfirm;

  /// No description provided for @settingsCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get settingsCancel;

  /// No description provided for @settingsOpenSourceLicenses.
  ///
  /// In en, this message translates to:
  /// **'Open Source Licenses'**
  String get settingsOpenSourceLicenses;

  /// No description provided for @settingsVersion.
  ///
  /// In en, this message translates to:
  /// **'Version'**
  String get settingsVersion;

  /// No description provided for @settingsCopyright.
  ///
  /// In en, this message translates to:
  /// **'Copyright'**
  String get settingsCopyright;

  /// No description provided for @settingsPrivacySec1Title.
  ///
  /// In en, this message translates to:
  /// **'Local Processing'**
  String get settingsPrivacySec1Title;

  /// No description provided for @settingsPrivacySec1Content.
  ///
  /// In en, this message translates to:
  /// **'Relive processes all your photos and videos completely on your device. We do not upload your media to any server or cloud storage.'**
  String get settingsPrivacySec1Content;

  /// No description provided for @settingsPrivacySec2Title.
  ///
  /// In en, this message translates to:
  /// **'Storage Permission'**
  String get settingsPrivacySec2Title;

  /// No description provided for @settingsPrivacySec2Content.
  ///
  /// In en, this message translates to:
  /// **'Media read permissions are only used to load photos and videos in your gallery. Silent deletion or file moving requires file access permission.'**
  String get settingsPrivacySec2Content;

  /// No description provided for @settingsPrivacySec3Title.
  ///
  /// In en, this message translates to:
  /// **'On-device AI Analysis'**
  String get settingsPrivacySec3Title;

  /// No description provided for @settingsPrivacySec3Content.
  ///
  /// In en, this message translates to:
  /// **'Image classification, similarity analysis, and face detection are executed locally using Google ML Kit. No facial data or analysis metadata leaves your device.'**
  String get settingsPrivacySec3Content;

  /// No description provided for @settingsPrivacySec4Title.
  ///
  /// In en, this message translates to:
  /// **'Zero Data Collection'**
  String get settingsPrivacySec4Title;

  /// No description provided for @settingsPrivacySec4Content.
  ///
  /// In en, this message translates to:
  /// **'We do not collect personal identifying information, tracking IDs, or analytics. Your photos belong to you only.'**
  String get settingsPrivacySec4Content;

  /// No description provided for @settingsWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Relive'**
  String get settingsWelcomeTitle;

  /// No description provided for @settingsWelcomeSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Your fast, private, on-device gallery organizer'**
  String get settingsWelcomeSubtitle;

  /// No description provided for @settingsWelcomeLangTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose Language'**
  String get settingsWelcomeLangTitle;

  /// No description provided for @settingsWelcomeLangSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Select your preferred display language'**
  String get settingsWelcomeLangSubtitle;

  /// No description provided for @settingsWelcomeTermsTitle.
  ///
  /// In en, this message translates to:
  /// **'Terms & Privacy'**
  String get settingsWelcomeTermsTitle;

  /// No description provided for @settingsWelcomeAgree.
  ///
  /// In en, this message translates to:
  /// **'I have read and agree to the Terms of Service & Privacy Policy'**
  String get settingsWelcomeAgree;

  /// No description provided for @settingsWelcomePermTitle.
  ///
  /// In en, this message translates to:
  /// **'Photo Access'**
  String get settingsWelcomePermTitle;

  /// No description provided for @settingsWelcomePermSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Relive requires access to your photos and videos to organize them'**
  String get settingsWelcomePermSubtitle;

  /// No description provided for @settingsWelcomeGrantPerm.
  ///
  /// In en, this message translates to:
  /// **'Grant Permission'**
  String get settingsWelcomeGrantPerm;

  /// No description provided for @settingsWelcomeManageStorageTitle.
  ///
  /// In en, this message translates to:
  /// **'Manage Files Permission'**
  String get settingsWelcomeManageStorageTitle;

  /// No description provided for @settingsWelcomeManageStorageDesc.
  ///
  /// In en, this message translates to:
  /// **'Enable All Files Access for silent move and instant deletion without continuous system prompts'**
  String get settingsWelcomeManageStorageDesc;

  /// No description provided for @settingsWelcomePermGranted.
  ///
  /// In en, this message translates to:
  /// **'Permission Granted'**
  String get settingsWelcomePermGranted;

  /// No description provided for @settingsWelcomeStartTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to Relive'**
  String get settingsWelcomeStartTitle;

  /// No description provided for @settingsWelcomeStartSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Start swiping through your photos and declutter your gallery in minutes'**
  String get settingsWelcomeStartSubtitle;

  /// No description provided for @settingsWelcomeStartButton.
  ///
  /// In en, this message translates to:
  /// **'Get Started'**
  String get settingsWelcomeStartButton;

  /// No description provided for @settingsWelcomeNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get settingsWelcomeNext;

  /// No description provided for @statsTitle.
  ///
  /// In en, this message translates to:
  /// **'Shooting Stats'**
  String get statsTitle;

  /// No description provided for @statsPeriodYear.
  ///
  /// In en, this message translates to:
  /// **'Year'**
  String get statsPeriodYear;

  /// No description provided for @statsPeriodMonth.
  ///
  /// In en, this message translates to:
  /// **'Month'**
  String get statsPeriodMonth;

  /// No description provided for @statsSummaryYear.
  ///
  /// In en, this message translates to:
  /// **'{arg1}: {arg2} items'**
  String statsSummaryYear(String arg1, int arg2);

  /// No description provided for @statsSummaryMonth.
  ///
  /// In en, this message translates to:
  /// **'{arg1}: {arg2} items'**
  String statsSummaryMonth(String arg1, int arg2);

  /// No description provided for @statsItemsDetail.
  ///
  /// In en, this message translates to:
  /// **'{arg1} Photos · {arg2} Videos'**
  String statsItemsDetail(int arg1, int arg2);

  /// No description provided for @statsScreenshotsCount.
  ///
  /// In en, this message translates to:
  /// **'{arg1} Screenshots'**
  String statsScreenshotsCount(int arg1);

  /// No description provided for @statsVideoTitle.
  ///
  /// In en, this message translates to:
  /// **'Video Recorded'**
  String get statsVideoTitle;

  /// No description provided for @statsVideoDurationMins.
  ///
  /// In en, this message translates to:
  /// **'{arg1} mins'**
  String statsVideoDurationMins(int arg1);

  /// No description provided for @statsVideoDurationLessThanOne.
  ///
  /// In en, this message translates to:
  /// **'< 1 min'**
  String get statsVideoDurationLessThanOne;

  /// No description provided for @statsMovieRatio.
  ///
  /// In en, this message translates to:
  /// **'Equiv. to {arg1} x {arg2}'**
  String statsMovieRatio(String arg1, String arg2);

  /// No description provided for @statsMovieShortDrama.
  ///
  /// In en, this message translates to:
  /// **'Equiv. to {arg1} short series'**
  String statsMovieShortDrama(String arg1);

  /// No description provided for @statsMovieTvSeries.
  ///
  /// In en, this message translates to:
  /// **'Equiv. to {arg1} TV episodes'**
  String statsMovieTvSeries(String arg1);

  /// No description provided for @statsLocationTitle.
  ///
  /// In en, this message translates to:
  /// **'Locations'**
  String get statsLocationTitle;

  /// No description provided for @statsLocationCount.
  ///
  /// In en, this message translates to:
  /// **'{arg1} Places'**
  String statsLocationCount(int arg1);

  /// No description provided for @statsLikesTitle.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get statsLikesTitle;

  /// No description provided for @statsActiveDayTitle.
  ///
  /// In en, this message translates to:
  /// **'Most Active Day'**
  String get statsActiveDayTitle;

  /// No description provided for @statsMostActiveDetail.
  ///
  /// In en, this message translates to:
  /// **'{arg1} ({arg2} items)'**
  String statsMostActiveDetail(String arg1, int arg2);

  /// No description provided for @statsActiveEmpty.
  ///
  /// In en, this message translates to:
  /// **'-'**
  String get statsActiveEmpty;

  /// No description provided for @statsHeatmapTitle.
  ///
  /// In en, this message translates to:
  /// **'Activity Heatmap'**
  String get statsHeatmapTitle;

  /// No description provided for @statsHeatmapLess.
  ///
  /// In en, this message translates to:
  /// **'Less'**
  String get statsHeatmapLess;

  /// No description provided for @statsHeatmapMore.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get statsHeatmapMore;

  /// No description provided for @statsBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get statsBack;

  /// No description provided for @navTools.
  ///
  /// In en, this message translates to:
  /// **'Clean'**
  String get navTools;

  /// No description provided for @organizeActionShare.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get organizeActionShare;

  /// No description provided for @organizeSelectAll.
  ///
  /// In en, this message translates to:
  /// **'Select All'**
  String get organizeSelectAll;

  /// No description provided for @organizeDeselectAll.
  ///
  /// In en, this message translates to:
  /// **'Deselect All'**
  String get organizeDeselectAll;

  /// No description provided for @organizeDeleteCountWithSize.
  ///
  /// In en, this message translates to:
  /// **'Delete {count} ({size})'**
  String organizeDeleteCountWithSize(int count, String size);

  /// No description provided for @organizeReleaseSpaceSummary.
  ///
  /// In en, this message translates to:
  /// **'Selected {size} to free up'**
  String organizeReleaseSpaceSummary(String size);

  /// No description provided for @likesViewGrid.
  ///
  /// In en, this message translates to:
  /// **'Grid View'**
  String get likesViewGrid;

  /// No description provided for @likesViewImmersive.
  ///
  /// In en, this message translates to:
  /// **'Immersive View'**
  String get likesViewImmersive;

  /// No description provided for @cleanSimilarKeepCount.
  ///
  /// In en, this message translates to:
  /// **'Keep {kept}, delete {delete}'**
  String cleanSimilarKeepCount(int kept, int delete);

  /// No description provided for @compressSortByDate.
  ///
  /// In en, this message translates to:
  /// **'Latest'**
  String get compressSortByDate;

  /// No description provided for @compressSortBySize.
  ///
  /// In en, this message translates to:
  /// **'Largest'**
  String get compressSortBySize;

  /// No description provided for @statsOrganizeProgressTitle.
  ///
  /// In en, this message translates to:
  /// **'Organize Achievements'**
  String get statsOrganizeProgressTitle;

  /// No description provided for @statsOrganizedCount.
  ///
  /// In en, this message translates to:
  /// **'Organized'**
  String get statsOrganizedCount;

  /// No description provided for @statsTrashedCount.
  ///
  /// In en, this message translates to:
  /// **'Cleaned'**
  String get statsTrashedCount;

  /// No description provided for @statsSavedSpace.
  ///
  /// In en, this message translates to:
  /// **'Space Freed'**
  String get statsSavedSpace;

  /// No description provided for @statsOrganizeThisMonth.
  ///
  /// In en, this message translates to:
  /// **'Organize this month'**
  String get statsOrganizeThisMonth;

  /// No description provided for @settingsDataGroupTitle.
  ///
  /// In en, this message translates to:
  /// **'Data & Queue'**
  String get settingsDataGroupTitle;

  /// No description provided for @settingsReplayOnboarding.
  ///
  /// In en, this message translates to:
  /// **'View Quick Guide'**
  String get settingsReplayOnboarding;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
