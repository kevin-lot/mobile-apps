import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'podkast_texts_en.dart';
import 'podkast_texts_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of PodkastTexts
/// returned by `PodkastTexts.of(context)`.
///
/// Applications need to include `PodkastTexts.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/podkast_texts.dart';
///
/// return MaterialApp(
///   localizationsDelegates: PodkastTexts.localizationsDelegates,
///   supportedLocales: PodkastTexts.supportedLocales,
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
/// be consistent with the languages listed in the PodkastTexts.supportedLocales
/// property.
abstract class PodkastTexts {
  PodkastTexts(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static PodkastTexts of(BuildContext context) {
    return Localizations.of<PodkastTexts>(context, PodkastTexts)!;
  }

  static const LocalizationsDelegate<PodkastTexts> delegate =
      _PodkastTextsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @access.
  ///
  /// In en, this message translates to:
  /// **'Access'**
  String get access;

  /// No description provided for @accessText.
  ///
  /// In en, this message translates to:
  /// **'Podkast can read and write only this folder'**
  String get accessText;

  /// No description provided for @addPodcasts.
  ///
  /// In en, this message translates to:
  /// **'Add podcasts'**
  String get addPodcasts;

  /// No description provided for @addPodcastsButton.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =0{Add} =1{Add 1 podcast} other{Add {count} podcasts}}'**
  String addPodcastsButton({required int count});

  /// All the episodes of a podcast.
  ///
  /// In en, this message translates to:
  /// **'All {total} played'**
  String allPlayed({required int total});

  /// No description provided for @alreadyInLibrary.
  ///
  /// In en, this message translates to:
  /// **'Already in your library'**
  String get alreadyInLibrary;

  /// No description provided for @alreadySubscribed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Already subscribed to all 1 podcast.} other{Already subscribed to all {count} podcasts.}}'**
  String alreadySubscribed({required int count});

  /// No description provided for @apiKey.
  ///
  /// In en, this message translates to:
  /// **'API key'**
  String get apiKey;

  /// No description provided for @apiSecret.
  ///
  /// In en, this message translates to:
  /// **'API secret'**
  String get apiSecret;

  /// No description provided for @appleRating.
  ///
  /// In en, this message translates to:
  /// **'Apple Podcasts rating (France)'**
  String get appleRating;

  /// The servers of the audio files.
  ///
  /// In en, this message translates to:
  /// **'Audio: {hosts}'**
  String audioFrom({required String hosts});

  /// No description provided for @backedUp.
  ///
  /// In en, this message translates to:
  /// **'Backed up to {file}.'**
  String backedUp({required String file});

  /// No description provided for @backingUp.
  ///
  /// In en, this message translates to:
  /// **'Backing up…'**
  String get backingUp;

  /// No description provided for @backSeconds.
  ///
  /// In en, this message translates to:
  /// **'Back {seconds} seconds'**
  String backSeconds({required int seconds});

  /// No description provided for @backUp.
  ///
  /// In en, this message translates to:
  /// **'Back up'**
  String get backUp;

  /// No description provided for @backupAndRestore.
  ///
  /// In en, this message translates to:
  /// **'Backup and restore'**
  String get backupAndRestore;

  /// No description provided for @backupAndRestoreText.
  ///
  /// In en, this message translates to:
  /// **'Keep your data in a file, or get it back'**
  String get backupAndRestoreText;

  /// No description provided for @backupDamaged.
  ///
  /// In en, this message translates to:
  /// **'This backup is damaged.'**
  String get backupDamaged;

  /// No description provided for @backupExplanation.
  ///
  /// In en, this message translates to:
  /// **'A backup is one file with all your data. Use it to change phones, or before you uninstall Podkast.'**
  String get backupExplanation;

  /// No description provided for @backupFailed.
  ///
  /// In en, this message translates to:
  /// **'Backup failed: {cause}'**
  String backupFailed({required String cause});

  /// No description provided for @backupHas.
  ///
  /// In en, this message translates to:
  /// **'In the backup'**
  String get backupHas;

  /// No description provided for @backupHasNot.
  ///
  /// In en, this message translates to:
  /// **'Not in the backup'**
  String get backupHasNot;

  /// No description provided for @backupHasNotText.
  ///
  /// In en, this message translates to:
  /// **'Audio files and the Podcast Index key'**
  String get backupHasNotText;

  /// No description provided for @backupHasText.
  ///
  /// In en, this message translates to:
  /// **'Subscriptions, progress, queue and settings'**
  String get backupHasText;

  /// No description provided for @backUpNow.
  ///
  /// In en, this message translates to:
  /// **'Back up now'**
  String get backUpNow;

  /// No description provided for @backUpText.
  ///
  /// In en, this message translates to:
  /// **'Podkast writes the file in the Download folder. Copy it to a safe place: another phone or a computer.'**
  String get backUpText;

  /// No description provided for @backupTooNew.
  ///
  /// In en, this message translates to:
  /// **'This backup comes from a newer Podkast. Update the app first.'**
  String get backupTooNew;

  /// No description provided for @boost.
  ///
  /// In en, this message translates to:
  /// **'Boost'**
  String get boost;

  /// No description provided for @byPodcast.
  ///
  /// In en, this message translates to:
  /// **'By podcast'**
  String get byPodcast;

  /// No description provided for @cancelDownload.
  ///
  /// In en, this message translates to:
  /// **'Cancel download'**
  String get cancelDownload;

  /// No description provided for @cast.
  ///
  /// In en, this message translates to:
  /// **'Cast'**
  String get cast;

  /// No description provided for @castContinueHere.
  ///
  /// In en, this message translates to:
  /// **'Stop casting and continue on this phone?'**
  String get castContinueHere;

  /// No description provided for @castFailed.
  ///
  /// In en, this message translates to:
  /// **'Can’t play on {speaker}'**
  String castFailed({required String speaker});

  /// No description provided for @castFileOnPhone.
  ///
  /// In en, this message translates to:
  /// **'Can’t cast an episode stored on this phone'**
  String get castFileOnPhone;

  /// No description provided for @castKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep casting'**
  String get castKeep;

  /// No description provided for @castPlayingOn.
  ///
  /// In en, this message translates to:
  /// **'Playing on {speaker}'**
  String castPlayingOn({required String speaker});

  /// No description provided for @castPlayOn.
  ///
  /// In en, this message translates to:
  /// **'Play on'**
  String get castPlayOn;

  /// No description provided for @castSameWifi.
  ///
  /// In en, this message translates to:
  /// **'On the same Wi-Fi as this phone'**
  String get castSameWifi;

  /// No description provided for @castSearching.
  ///
  /// In en, this message translates to:
  /// **'Searching for speakers…'**
  String get castSearching;

  /// No description provided for @castStop.
  ///
  /// In en, this message translates to:
  /// **'Stop casting'**
  String get castStop;

  /// No description provided for @changeFolder.
  ///
  /// In en, this message translates to:
  /// **'Change the folder'**
  String get changeFolder;

  /// No description provided for @changeFolderText.
  ///
  /// In en, this message translates to:
  /// **'Podkast shows the podcasts of the new folder. Your files stay in the old one: choose it again to resume where you were.'**
  String get changeFolderText;

  /// The name of the notifications of the player, in the settings of Android.
  ///
  /// In en, this message translates to:
  /// **'Playback'**
  String get channelPlayback;

  /// No description provided for @chapters.
  ///
  /// In en, this message translates to:
  /// **'Chapters'**
  String get chapters;

  /// No description provided for @chooseABackup.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup'**
  String get chooseABackup;

  /// No description provided for @chooseAFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get chooseAFile;

  /// No description provided for @chooseAFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose a folder'**
  String get chooseAFolder;

  /// No description provided for @chooseFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose folder'**
  String get chooseFolder;

  /// No description provided for @chooseFolderText.
  ///
  /// In en, this message translates to:
  /// **'Choose the folder where Podkast keeps your podcasts. Podkast can read and write only this folder.'**
  String get chooseFolderText;

  /// No description provided for @choosePodcasts.
  ///
  /// In en, this message translates to:
  /// **'Choose podcasts'**
  String get choosePodcasts;

  /// No description provided for @chooseTheFolder.
  ///
  /// In en, this message translates to:
  /// **'Choose the folder'**
  String get chooseTheFolder;

  /// No description provided for @chooseTheFolderText.
  ///
  /// In en, this message translates to:
  /// **'Each subfolder is a podcast. Podkast can read and write only the folder that you choose.'**
  String get chooseTheFolderText;

  /// No description provided for @chosenPodcasts.
  ///
  /// In en, this message translates to:
  /// **'{chosen} of {total} podcasts'**
  String chosenPodcasts({required int chosen, required int total});

  /// Empties the queue.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get clear;

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy the link'**
  String get copyLink;

  /// No description provided for @daily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get daily;

  /// A short date: "24 Nov 2026".
  ///
  /// In en, this message translates to:
  /// **'{date}'**
  String date({required DateTime date});

  /// A number with one decimal: "4.6".
  ///
  /// In en, this message translates to:
  /// **'{value}'**
  String decimal({required double value});

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @deleteAll.
  ///
  /// In en, this message translates to:
  /// **'Delete all'**
  String get deleteAll;

  /// No description provided for @deleteAllQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete all from this phone?'**
  String get deleteAllQuestion;

  /// No description provided for @deleteFilesText.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 episode} other{{count} episodes}}, {size}. Their files go from this phone.'**
  String deleteFilesText({required int count, required String size});

  /// No description provided for @deleteFromPhone.
  ///
  /// In en, this message translates to:
  /// **'Delete from phone'**
  String get deleteFromPhone;

  /// No description provided for @deleteQuestion.
  ///
  /// In en, this message translates to:
  /// **'Delete from this phone?'**
  String get deleteQuestion;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @downloadAnyway.
  ///
  /// In en, this message translates to:
  /// **'Download anyway'**
  String get downloadAnyway;

  /// No description provided for @downloaded.
  ///
  /// In en, this message translates to:
  /// **'Downloaded'**
  String get downloaded;

  /// No description provided for @downloadFailed.
  ///
  /// In en, this message translates to:
  /// **'Download failed'**
  String get downloadFailed;

  /// No description provided for @downloading.
  ///
  /// In en, this message translates to:
  /// **'Downloading'**
  String get downloading;

  /// No description provided for @downloadingPercent.
  ///
  /// In en, this message translates to:
  /// **'Downloading · {percent} %'**
  String downloadingPercent({required int percent});

  /// No description provided for @endOfEpisode.
  ///
  /// In en, this message translates to:
  /// **'End of episode'**
  String get endOfEpisode;

  /// No description provided for @endSelection.
  ///
  /// In en, this message translates to:
  /// **'End selection'**
  String get endSelection;

  /// No description provided for @enterKey.
  ///
  /// In en, this message translates to:
  /// **'Enter the key'**
  String get enterKey;

  /// No description provided for @enterKeyText.
  ///
  /// In en, this message translates to:
  /// **'Enter your Podcast Index key for more results and the trending podcasts.'**
  String get enterKeyText;

  /// No description provided for @episodeCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 episode} other{{count} episodes}}'**
  String episodeCount({required int count});

  /// No description provided for @episodesDeleted.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 episode deleted} other{{count} episodes deleted}}'**
  String episodesDeleted({required int count});

  /// No description provided for @episodesDeleteQuestion.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Delete 1 episode?} other{Delete {count} episodes?}}'**
  String episodesDeleteQuestion({required int count});

  /// No description provided for @episodesDownloading.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Downloading 1 episode} other{Downloading {count} episodes}}'**
  String episodesDownloading({required int count});

  /// No description provided for @episodesDownloadQuestion.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Download 1 episode?} other{Download {count} episodes?}}'**
  String episodesDownloadQuestion({required int count});

  /// No description provided for @episodesNotLoaded.
  ///
  /// In en, this message translates to:
  /// **'Can’t load episodes.'**
  String get episodesNotLoaded;

  /// No description provided for @episodesPlayed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 episode marked as played} other{{count} episodes marked as played}}'**
  String episodesPlayed({required int count});

  /// No description provided for @episodesPlayedQuestion.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Mark as played 1 episode?} other{Mark as played {count} episodes?}}'**
  String episodesPlayedQuestion({required int count});

  /// No description provided for @episodesUnplayed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 episode marked as unplayed} other{{count} episodes marked as unplayed}}'**
  String episodesUnplayed({required int count});

  /// No description provided for @episodesUnplayedQuestion.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Mark as unplayed 1 episode?} other{Mark as unplayed {count} episodes?}}'**
  String episodesUnplayedQuestion({required int count});

  /// No description provided for @everyDays.
  ///
  /// In en, this message translates to:
  /// **'Every ~{days} days'**
  String everyDays({required int days});

  /// No description provided for @everyEpisodePlayed.
  ///
  /// In en, this message translates to:
  /// **'Every episode is played.'**
  String get everyEpisodePlayed;

  /// No description provided for @everyTwoWeeks.
  ///
  /// In en, this message translates to:
  /// **'Every 2 weeks'**
  String get everyTwoWeeks;

  /// No description provided for @export.
  ///
  /// In en, this message translates to:
  /// **'Export'**
  String get export;

  /// No description provided for @exported.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 podcast exported to {file}.} other{{count} podcasts exported to {file}.}}'**
  String exported({required int count, required String file});

  /// No description provided for @exportFailed.
  ///
  /// In en, this message translates to:
  /// **'Export failed: {cause}'**
  String exportFailed({required String cause});

  /// No description provided for @exportNow.
  ///
  /// In en, this message translates to:
  /// **'Export now'**
  String get exportNow;

  /// No description provided for @exportPodcasts.
  ///
  /// In en, this message translates to:
  /// **'Export podcasts'**
  String get exportPodcasts;

  /// The server of the feed.
  ///
  /// In en, this message translates to:
  /// **'Feed: {host}'**
  String feedFrom({required String host});

  /// No description provided for @fileNotRead.
  ///
  /// In en, this message translates to:
  /// **'Can’t read it: {cause}'**
  String fileNotRead({required String cause});

  /// No description provided for @filesGo.
  ///
  /// In en, this message translates to:
  /// **'Their files go from this phone.'**
  String get filesGo;

  /// No description provided for @findPodcasts.
  ///
  /// In en, this message translates to:
  /// **'Find podcasts'**
  String get findPodcasts;

  /// No description provided for @folderGone.
  ///
  /// In en, this message translates to:
  /// **'{folder} is gone, or has another name. Choose it again, or choose another folder.'**
  String folderGone({required String folder});

  /// No description provided for @folderLost.
  ///
  /// In en, this message translates to:
  /// **'{folder}\nNo more access: choose the folder again'**
  String folderLost({required String folder});

  /// No description provided for @folderLostCard.
  ///
  /// In en, this message translates to:
  /// **'Podkast has no more access to {folder}. Choose the folder again to see its podcasts.'**
  String folderLostCard({required String folder});

  /// No description provided for @folderLostText.
  ///
  /// In en, this message translates to:
  /// **'Podkast cannot open {folder}. Choose the folder again to get your podcasts back.'**
  String folderLostText({required String folder});

  /// No description provided for @folderNotChosen.
  ///
  /// In en, this message translates to:
  /// **'Not chosen'**
  String get folderNotChosen;

  /// No description provided for @folderNotFound.
  ///
  /// In en, this message translates to:
  /// **'Folder not found'**
  String get folderNotFound;

  /// No description provided for @folderNotFoundCard.
  ///
  /// In en, this message translates to:
  /// **'Folder not found: {folder}'**
  String folderNotFoundCard({required String folder});

  /// No description provided for @folderNow.
  ///
  /// In en, this message translates to:
  /// **'Folder now'**
  String get folderNow;

  /// No description provided for @folderRefused.
  ///
  /// In en, this message translates to:
  /// **'Can’t use this folder: {cause}'**
  String folderRefused({required String cause});

  /// No description provided for @folderText.
  ///
  /// In en, this message translates to:
  /// **'Podkast saves your downloads in this folder, and plays the audio files that you put there.'**
  String get folderText;

  /// No description provided for @forwardSeconds.
  ///
  /// In en, this message translates to:
  /// **'Forward {seconds} seconds'**
  String forwardSeconds({required int seconds});

  /// The new episodes of a podcast.
  ///
  /// In en, this message translates to:
  /// **'{count} new'**
  String freshCount({required int count});

  /// No description provided for @hidePlayed.
  ///
  /// In en, this message translates to:
  /// **'Hide played'**
  String get hidePlayed;

  /// A duration: "1 h 05 min".
  ///
  /// In en, this message translates to:
  /// **'{hours} h {minutes} min'**
  String hoursMinutes({required int hours, required String minutes});

  /// No description provided for @importAndExport.
  ///
  /// In en, this message translates to:
  /// **'Import and export'**
  String get importAndExport;

  /// No description provided for @importAndExportSubscriptions.
  ///
  /// In en, this message translates to:
  /// **'Import and export subscriptions'**
  String get importAndExportSubscriptions;

  /// No description provided for @importAndExportText.
  ///
  /// In en, this message translates to:
  /// **'Move your podcasts from or to another app'**
  String get importAndExportText;

  /// No description provided for @indexKeyNotSet.
  ///
  /// In en, this message translates to:
  /// **'Podcast Index: not set'**
  String get indexKeyNotSet;

  /// No description provided for @indexKeySet.
  ///
  /// In en, this message translates to:
  /// **'Podcast Index: set'**
  String get indexKeySet;

  /// No description provided for @indexRefusedKey.
  ///
  /// In en, this message translates to:
  /// **'Podcast Index refused your key.'**
  String get indexRefusedKey;

  /// No description provided for @inProgressCount.
  ///
  /// In en, this message translates to:
  /// **'{count} in progress'**
  String inProgressCount({required int count});

  /// No description provided for @inQueue.
  ///
  /// In en, this message translates to:
  /// **'In queue (#{position})'**
  String inQueue({required int position});

  /// No description provided for @keyExplanation.
  ///
  /// In en, this message translates to:
  /// **'Podkast finds podcasts with your own free key. It stays on this phone, encrypted.'**
  String get keyExplanation;

  /// No description provided for @keyGiftResults.
  ///
  /// In en, this message translates to:
  /// **'More results in the search'**
  String get keyGiftResults;

  /// No description provided for @keyGiftResultsText.
  ///
  /// In en, this message translates to:
  /// **'Also the podcasts that Apple does not have'**
  String get keyGiftResultsText;

  /// No description provided for @keyGiftShare.
  ///
  /// In en, this message translates to:
  /// **'More podcasts to share'**
  String get keyGiftShare;

  /// No description provided for @keyGiftShareText.
  ///
  /// In en, this message translates to:
  /// **'It tells which podcasts are public'**
  String get keyGiftShareText;

  /// No description provided for @keyGiftTrendingText.
  ///
  /// In en, this message translates to:
  /// **'The podcasts that people listen to now'**
  String get keyGiftTrendingText;

  /// No description provided for @keyLoss.
  ///
  /// In en, this message translates to:
  /// **'The search uses Apple only, and there is no Trending, until you enter a key again.'**
  String get keyLoss;

  /// No description provided for @keyMissing.
  ///
  /// In en, this message translates to:
  /// **'Add your Podcast Index key in the settings.'**
  String get keyMissing;

  /// No description provided for @keyStepCopy.
  ///
  /// In en, this message translates to:
  /// **'Copy the key and the secret, and paste them here'**
  String get keyStepCopy;

  /// No description provided for @keyStepSignUp.
  ///
  /// In en, this message translates to:
  /// **'Sign up'**
  String get keyStepSignUp;

  /// No description provided for @keyText.
  ///
  /// In en, this message translates to:
  /// **'An open directory of podcasts. Without this key, the search uses Apple only.'**
  String get keyText;

  /// No description provided for @latestEpisodes.
  ///
  /// In en, this message translates to:
  /// **'Latest episodes'**
  String get latestEpisodes;

  /// No description provided for @latestEpisodesNone.
  ///
  /// In en, this message translates to:
  /// **'No episodes yet. Subscribe to podcasts to see their latest episodes here.'**
  String get latestEpisodesNone;

  /// No description provided for @libraryEmpty.
  ///
  /// In en, this message translates to:
  /// **'No podcasts yet.\n\nTap the search icon to find podcasts and subscribe from their page, or choose a folder of audio files in the settings.'**
  String get libraryEmpty;

  /// No description provided for @libraryEmptyFolder.
  ///
  /// In en, this message translates to:
  /// **'No podcasts yet.\n\nTap the search icon to find podcasts and subscribe from their page, or copy audio files into {folder}, one subfolder per podcast, then pull down.'**
  String libraryEmptyFolder({required String folder});

  /// No description provided for @linkAllKnown.
  ///
  /// In en, this message translates to:
  /// **'You already have all the podcasts of this link.'**
  String get linkAllKnown;

  /// No description provided for @linkCopied.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Link copied, with 1 podcast.} other{Link copied, with {count} podcasts.}}'**
  String linkCopied({required int count});

  /// No description provided for @linkDamaged.
  ///
  /// In en, this message translates to:
  /// **'This link is damaged. Copy the whole message.'**
  String get linkDamaged;

  /// No description provided for @linkHas.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This link has 1 podcast. Choose the ones to add.} other{This link has {count} podcasts. Choose the ones to add.}}'**
  String linkHas({required int count});

  /// No description provided for @linkNone.
  ///
  /// In en, this message translates to:
  /// **'No link of Podkast to paste. Copy the message first.'**
  String get linkNone;

  /// No description provided for @linkTooNew.
  ///
  /// In en, this message translates to:
  /// **'This link comes from a newer Podkast. Update the app first.'**
  String get linkTooNew;

  /// No description provided for @markAsPlayed.
  ///
  /// In en, this message translates to:
  /// **'Mark as played'**
  String get markAsPlayed;

  /// No description provided for @markAsUnplayed.
  ///
  /// In en, this message translates to:
  /// **'Mark as unplayed'**
  String get markAsUnplayed;

  /// A choice of the sleep timer: 5, 10 or 15.
  ///
  /// In en, this message translates to:
  /// **'{minutes} minutes'**
  String minutesLong({required int minutes});

  /// No description provided for @minutesShort.
  ///
  /// In en, this message translates to:
  /// **'{minutes} min'**
  String minutesShort({required int minutes});

  /// No description provided for @monthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get monthly;

  /// Opens the menu of an episode.
  ///
  /// In en, this message translates to:
  /// **'More'**
  String get more;

  /// No description provided for @moveLeft.
  ///
  /// In en, this message translates to:
  /// **'Move left'**
  String get moveLeft;

  /// No description provided for @moveRight.
  ///
  /// In en, this message translates to:
  /// **'Move right'**
  String get moveRight;

  /// No description provided for @newestFirst.
  ///
  /// In en, this message translates to:
  /// **'Newest first'**
  String get newestFirst;

  /// No description provided for @noEpisodes.
  ///
  /// In en, this message translates to:
  /// **'No episodes yet.'**
  String get noEpisodes;

  /// No description provided for @noMoreAccess.
  ///
  /// In en, this message translates to:
  /// **'No more access'**
  String get noMoreAccess;

  /// No description provided for @noPodcastsFound.
  ///
  /// In en, this message translates to:
  /// **'No podcasts found for “{query}”.'**
  String noPodcastsFound({required String query});

  /// No description provided for @noPodcastsInFile.
  ///
  /// In en, this message translates to:
  /// **'No podcasts in this file.'**
  String get noPodcastsInFile;

  /// No description provided for @noSubscriptionsToExport.
  ///
  /// In en, this message translates to:
  /// **'No subscriptions to export.'**
  String get noSubscriptionsToExport;

  /// No description provided for @noSubscriptionsToShare.
  ///
  /// In en, this message translates to:
  /// **'No subscriptions to share.'**
  String get noSubscriptionsToShare;

  /// No description provided for @notABackup.
  ///
  /// In en, this message translates to:
  /// **'Not a Podkast backup.'**
  String get notABackup;

  /// No description provided for @nothingOnPhone.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this phone'**
  String get nothingOnPhone;

  /// No description provided for @nothingPlaying.
  ///
  /// In en, this message translates to:
  /// **'Nothing playing'**
  String get nothingPlaying;

  /// No description provided for @nothingToDelete.
  ///
  /// In en, this message translates to:
  /// **'Nothing to delete'**
  String get nothingToDelete;

  /// No description provided for @nothingToDownload.
  ///
  /// In en, this message translates to:
  /// **'Nothing to download'**
  String get nothingToDownload;

  /// No description provided for @nothingToPlay.
  ///
  /// In en, this message translates to:
  /// **'Nothing to play'**
  String get nothingToPlay;

  /// No description provided for @nothingTrending.
  ///
  /// In en, this message translates to:
  /// **'Nothing trending right now.'**
  String get nothingTrending;

  /// No description provided for @notInLink.
  ///
  /// In en, this message translates to:
  /// **'Not in the link'**
  String get notInLink;

  /// No description provided for @notInLinkText.
  ///
  /// In en, this message translates to:
  /// **'Private or paid podcasts, and podcasts that Podcast Index does not know or could not check.'**
  String get notInLinkText;

  /// No description provided for @notOpml.
  ///
  /// In en, this message translates to:
  /// **'Not an OPML file.'**
  String get notOpml;

  /// No description provided for @nowPlaying.
  ///
  /// In en, this message translates to:
  /// **'Now playing'**
  String get nowPlaying;

  /// No description provided for @offlineBanner.
  ///
  /// In en, this message translates to:
  /// **'Offline · episodes as of {date}. Downloaded ones play without network.'**
  String offlineBanner({required String date});

  /// No description provided for @offlineCount.
  ///
  /// In en, this message translates to:
  /// **'{count} offline'**
  String offlineCount({required int count});

  /// No description provided for @onSpeaker.
  ///
  /// In en, this message translates to:
  /// **'On {speaker}'**
  String onSpeaker({required String speaker});

  /// No description provided for @otherFiles.
  ///
  /// In en, this message translates to:
  /// **'Other files on this phone'**
  String get otherFiles;

  /// No description provided for @pasteLink.
  ///
  /// In en, this message translates to:
  /// **'Paste the link'**
  String get pasteLink;

  /// No description provided for @pause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get pause;

  /// No description provided for @pickEpisode.
  ///
  /// In en, this message translates to:
  /// **'Pick an episode to listen'**
  String get pickEpisode;

  /// No description provided for @play.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get play;

  /// No description provided for @playbackFailed.
  ///
  /// In en, this message translates to:
  /// **'Playback failed'**
  String get playbackFailed;

  /// No description provided for @playbackSpeed.
  ///
  /// In en, this message translates to:
  /// **'Playback speed'**
  String get playbackSpeed;

  /// No description provided for @playbackStopped.
  ///
  /// In en, this message translates to:
  /// **'Playback stopped: {cause}'**
  String playbackStopped({required String cause});

  /// No description provided for @played.
  ///
  /// In en, this message translates to:
  /// **'Played'**
  String get played;

  /// For a screen reader.
  ///
  /// In en, this message translates to:
  /// **'{played} of {total} episodes played'**
  String playedOf({required int played, required int total});

  /// After the number of the played episodes: "3 / 12 played".
  ///
  /// In en, this message translates to:
  /// **'/ {total} played'**
  String playedOfTotal({required int total});

  /// No description provided for @playNext.
  ///
  /// In en, this message translates to:
  /// **'Play next'**
  String get playNext;

  /// No description provided for @podcasts.
  ///
  /// In en, this message translates to:
  /// **'Podcasts'**
  String get podcasts;

  /// No description provided for @podcastsAdded.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 podcast added.} other{{count} podcasts added.}}'**
  String podcastsAdded({required int count});

  /// No description provided for @podcastsAddedAndKnown.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 podcast added, {known} already subscribed.} other{{count} podcasts added, {known} already subscribed.}}'**
  String podcastsAddedAndKnown({required int count, required int known});

  /// No description provided for @podcastsFolder.
  ///
  /// In en, this message translates to:
  /// **'Podcasts folder'**
  String get podcastsFolder;

  /// No description provided for @queueEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing queued.\n\nUse “Play next” in an episode’s menu. Then drag to reorder, or swipe to remove.'**
  String get queueEmpty;

  /// No description provided for @readOnlyHint.
  ///
  /// In en, this message translates to:
  /// **'Subscribe, then open it from your podcasts to play or download episodes.'**
  String get readOnlyHint;

  /// No description provided for @removeFromQueue.
  ///
  /// In en, this message translates to:
  /// **'Remove from queue'**
  String get removeFromQueue;

  /// No description provided for @requestRejected.
  ///
  /// In en, this message translates to:
  /// **'Request rejected'**
  String get requestRejected;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore'**
  String get restore;

  /// No description provided for @restoreConfirmText.
  ///
  /// In en, this message translates to:
  /// **'It replaces all the data on this phone. Podkast closes: open it again to finish.'**
  String get restoreConfirmText;

  /// No description provided for @restoreFailed.
  ///
  /// In en, this message translates to:
  /// **'Restore failed: {cause}'**
  String restoreFailed({required String cause});

  /// No description provided for @restoreQuestion.
  ///
  /// In en, this message translates to:
  /// **'Restore this backup?'**
  String get restoreQuestion;

  /// No description provided for @restoreText.
  ///
  /// In en, this message translates to:
  /// **'Choose a backup file. It replaces all the data on this phone. Podkast then closes: open it again to finish.'**
  String get restoreText;

  /// No description provided for @results.
  ///
  /// In en, this message translates to:
  /// **'Results'**
  String get results;

  /// No description provided for @resume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get resume;

  /// No description provided for @retryDownload.
  ///
  /// In en, this message translates to:
  /// **'Retry download'**
  String get retryDownload;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search podcasts (3+ letters)'**
  String get searchHint;

  /// No description provided for @searchNotReached.
  ///
  /// In en, this message translates to:
  /// **'Can’t reach the podcast directory.'**
  String get searchNotReached;

  /// No description provided for @secondsShort.
  ///
  /// In en, this message translates to:
  /// **'{seconds} s'**
  String secondsShort({required int seconds});

  /// No description provided for @sectionData.
  ///
  /// In en, this message translates to:
  /// **'Your data'**
  String get sectionData;

  /// No description provided for @sectionOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get sectionOnline;

  /// No description provided for @sectionPhone.
  ///
  /// In en, this message translates to:
  /// **'On this phone'**
  String get sectionPhone;

  /// No description provided for @selectAll.
  ///
  /// In en, this message translates to:
  /// **'Select all'**
  String get selectAll;

  /// No description provided for @selectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String selectedCount({required int count});

  /// No description provided for @selectionApplies.
  ///
  /// In en, this message translates to:
  /// **'This applies to every selected episode.'**
  String get selectionApplies;

  /// No description provided for @selectNone.
  ///
  /// In en, this message translates to:
  /// **'Select none'**
  String get selectNone;

  /// The message that the user sends to a friend. It names three texts of the settings.
  ///
  /// In en, this message translates to:
  /// **'My podcasts on Podkast:\n{link}\n\nIf the link does not open, copy this message. Then in Podkast: Settings, Import and export subscriptions, Paste the link.'**
  String shareMessage({required String link});

  /// No description provided for @sharePodcasts.
  ///
  /// In en, this message translates to:
  /// **'Share podcasts'**
  String get sharePodcasts;

  /// No description provided for @showPlayed.
  ///
  /// In en, this message translates to:
  /// **'Show played'**
  String get showPlayed;

  /// No description provided for @showPlayedCount.
  ///
  /// In en, this message translates to:
  /// **'Show {count} played'**
  String showPlayedCount({required int count});

  /// The year of the first episode.
  ///
  /// In en, this message translates to:
  /// **'Since {year}'**
  String since({required int year});

  /// No description provided for @sizeBytes.
  ///
  /// In en, this message translates to:
  /// **'{size} B'**
  String sizeBytes({required String size});

  /// No description provided for @sizeGigabytes.
  ///
  /// In en, this message translates to:
  /// **'{size} GB'**
  String sizeGigabytes({required String size});

  /// No description provided for @sizeKilobytes.
  ///
  /// In en, this message translates to:
  /// **'{size} KB'**
  String sizeKilobytes({required String size});

  /// No description provided for @sizeMegabytes.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String sizeMegabytes({required String size});

  /// No description provided for @sizeTerabytes.
  ///
  /// In en, this message translates to:
  /// **'{size} TB'**
  String sizeTerabytes({required String size});

  /// No description provided for @sleep.
  ///
  /// In en, this message translates to:
  /// **'Sleep'**
  String get sleep;

  /// No description provided for @sleepTimer.
  ///
  /// In en, this message translates to:
  /// **'Sleep timer'**
  String get sleepTimer;

  /// No description provided for @sourceEpisodes.
  ///
  /// In en, this message translates to:
  /// **'Episodes, artwork and audio: the servers of each podcast'**
  String get sourceEpisodes;

  /// No description provided for @sourceRatings.
  ///
  /// In en, this message translates to:
  /// **'Search and ratings: Apple Podcasts, podcasts.apple.com'**
  String get sourceRatings;

  /// No description provided for @sourceTrending.
  ///
  /// In en, this message translates to:
  /// **'Search and trending: Podcast Index, podcastindex.org'**
  String get sourceTrending;

  /// No description provided for @spaceLittle.
  ///
  /// In en, this message translates to:
  /// **'Little space left'**
  String get spaceLittle;

  /// No description provided for @spaceLittleText.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This episode} other{{count} episodes}}: about {size}. Only {left} would be left on this phone.'**
  String spaceLittleText({
    required int count,
    required String left,
    required String size,
  });

  /// No description provided for @spaceMissing.
  ///
  /// In en, this message translates to:
  /// **'Not enough space'**
  String get spaceMissing;

  /// No description provided for @spaceMissingText.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{This episode} other{{count} episodes}}: about {size}, but only {free} is free on this phone.'**
  String spaceMissingText({
    required int count,
    required String free,
    required String size,
  });

  /// No description provided for @speed.
  ///
  /// In en, this message translates to:
  /// **'Speed'**
  String get speed;

  /// No description provided for @stopUsing.
  ///
  /// In en, this message translates to:
  /// **'Stop using'**
  String get stopUsing;

  /// No description provided for @stopUsingFolder.
  ///
  /// In en, this message translates to:
  /// **'Stop using this folder'**
  String get stopUsingFolder;

  /// No description provided for @stopUsingFolderText.
  ///
  /// In en, this message translates to:
  /// **'Podkast gives up its access, and the podcasts of the folder leave the list. Your files stay on this phone.'**
  String get stopUsingFolderText;

  /// No description provided for @stopUsingQuestion.
  ///
  /// In en, this message translates to:
  /// **'Stop using this folder?'**
  String get stopUsingQuestion;

  /// No description provided for @stopUsingQuestionText.
  ///
  /// In en, this message translates to:
  /// **'Podkast gives up its access to {folder}, and its podcasts leave the list. Your files stay on this phone. Choose the folder again to resume where you were.'**
  String stopUsingQuestionText({required String folder});

  /// No description provided for @storage.
  ///
  /// In en, this message translates to:
  /// **'Storage'**
  String get storage;

  /// No description provided for @storageEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing on this phone.\n\nDownload episodes from a podcast’s menu (⋮), or select them with a long press.'**
  String get storageEmpty;

  /// No description provided for @storageUsed.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 episode} other{{count} episodes}} · {size} on this phone'**
  String storageUsed({required int count, required String size});

  /// No description provided for @subscribe.
  ///
  /// In en, this message translates to:
  /// **'Subscribe'**
  String get subscribe;

  /// No description provided for @subscribed.
  ///
  /// In en, this message translates to:
  /// **'Subscribed'**
  String get subscribed;

  /// A number of thousands: "1.2K".
  ///
  /// In en, this message translates to:
  /// **'{count}K'**
  String thousands({required String count});

  /// A part of the tooltip of a podcast.
  ///
  /// In en, this message translates to:
  /// **'now playing'**
  String get tileNowPlaying;

  /// A part of the tooltip of a podcast.
  ///
  /// In en, this message translates to:
  /// **'on this phone'**
  String get tileOnPhone;

  /// No description provided for @timeLeft.
  ///
  /// In en, this message translates to:
  /// **'{time} left'**
  String timeLeft({required String time});

  /// No description provided for @timeLeftAtLeast.
  ///
  /// In en, this message translates to:
  /// **'≥ {time} left'**
  String timeLeftAtLeast({required String time});

  /// No description provided for @trending.
  ///
  /// In en, this message translates to:
  /// **'Trending'**
  String get trending;

  /// No description provided for @turnOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off'**
  String get turnOff;

  /// No description provided for @unexpectedFormat.
  ///
  /// In en, this message translates to:
  /// **'Unexpected response format'**
  String get unexpectedFormat;

  /// No description provided for @unplayedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} unplayed'**
  String unplayedCount({required int count});

  /// No description provided for @upNext.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get upNext;

  /// No description provided for @upNextCount.
  ///
  /// In en, this message translates to:
  /// **'Up next ({count})'**
  String upNextCount({required int count});

  /// No description provided for @volumeBoost.
  ///
  /// In en, this message translates to:
  /// **'Volume boost'**
  String get volumeBoost;

  /// No description provided for @weekly.
  ///
  /// In en, this message translates to:
  /// **'Weekly'**
  String get weekly;

  /// No description provided for @withFile.
  ///
  /// In en, this message translates to:
  /// **'With a file'**
  String get withFile;

  /// No description provided for @withFileText.
  ///
  /// In en, this message translates to:
  /// **'An OPML file is a list of podcasts that any podcast app can read. Use it to change apps. An import adds podcasts and removes none. An export goes in the Download folder.'**
  String get withFileText;

  /// No description provided for @withLink.
  ///
  /// In en, this message translates to:
  /// **'With a link'**
  String get withLink;

  /// No description provided for @withLinkText.
  ///
  /// In en, this message translates to:
  /// **'Share podcasts with a friend who has Podkast. The link has the podcasts that you choose, and nothing else.'**
  String get withLinkText;
}

class _PodkastTextsDelegate extends LocalizationsDelegate<PodkastTexts> {
  const _PodkastTextsDelegate();

  @override
  Future<PodkastTexts> load(Locale locale) {
    return SynchronousFuture<PodkastTexts>(lookupPodkastTexts(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_PodkastTextsDelegate old) => false;
}

PodkastTexts lookupPodkastTexts(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return PodkastTextsEn();
    case 'fr':
      return PodkastTextsFr();
  }

  throw FlutterError(
    'PodkastTexts.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
