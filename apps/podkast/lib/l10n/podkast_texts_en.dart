// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'podkast_texts.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class PodkastTextsEn extends PodkastTexts {
  PodkastTextsEn([String locale = 'en']) : super(locale);

  @override
  String get access => 'Access';

  @override
  String get accessText => 'Podkast can read and write only this folder';

  @override
  String get addPodcasts => 'Add podcasts';

  @override
  String addPodcastsButton({required int count}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Add $count podcasts',
      one: 'Add 1 podcast',
      zero: 'Add',
    );
    return '$_temp0';
  }

  @override
  String allPlayed({required int total}) {
    return 'All $total played';
  }

  @override
  String get alreadyInLibrary => 'Already in your library';

  @override
  String alreadySubscribed({required int count}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Already subscribed to all $count podcasts.',
      one: 'Already subscribed to all 1 podcast.',
    );
    return '$_temp0';
  }

  @override
  String get apiKey => 'API key';

  @override
  String get apiSecret => 'API secret';

  @override
  String get appleRating => 'Apple Podcasts rating (France)';

  @override
  String audioFrom({required String hosts}) {
    return 'Audio: $hosts';
  }

  @override
  String backedUp({required String file}) {
    return 'Backed up to $file.';
  }

  @override
  String get backingUp => 'Backing up…';

  @override
  String backSeconds({required int seconds}) {
    return 'Back $seconds seconds';
  }

  @override
  String get backUp => 'Back up';

  @override
  String get backupAndRestore => 'Backup and restore';

  @override
  String get backupAndRestoreText => 'Keep your data in a file, or get it back';

  @override
  String get backupDamaged => 'This backup is damaged.';

  @override
  String get backupExplanation =>
      'A backup is one file with all your data. Use it to change phones, or before you uninstall Podkast.';

  @override
  String backupFailed({required String cause}) {
    return 'Backup failed: $cause';
  }

  @override
  String get backupHas => 'In the backup';

  @override
  String get backupHasNot => 'Not in the backup';

  @override
  String get backupHasNotText => 'Audio files and the Podcast Index key';

  @override
  String get backupHasText => 'Subscriptions, progress, queue and settings';

  @override
  String get backUpNow => 'Back up now';

  @override
  String get backUpText =>
      'Podkast writes the file in the Download folder. Copy it to a safe place: another phone or a computer.';

  @override
  String get backupTooNew =>
      'This backup comes from a newer Podkast. Update the app first.';

  @override
  String get boost => 'Boost';

  @override
  String get byPodcast => 'By podcast';

  @override
  String get cancelDownload => 'Cancel download';

  @override
  String get cast => 'Cast';

  @override
  String get castContinueHere => 'Stop casting and continue on this phone?';

  @override
  String castFailed({required String speaker}) {
    return 'Can’t play on $speaker';
  }

  @override
  String get castFileOnPhone => 'Can’t cast an episode stored on this phone';

  @override
  String get castKeep => 'Keep casting';

  @override
  String castPlayingOn({required String speaker}) {
    return 'Playing on $speaker';
  }

  @override
  String get castPlayOn => 'Play on';

  @override
  String get castSameWifi => 'On the same Wi-Fi as this phone';

  @override
  String get castSearching => 'Searching for speakers…';

  @override
  String get castStop => 'Stop casting';

  @override
  String get changeFolder => 'Change the folder';

  @override
  String get changeFolderText =>
      'Podkast shows the podcasts of the new folder. Your files stay in the old one: choose it again to resume where you were.';

  @override
  String get channelPlayback => 'Playback';

  @override
  String get chapters => 'Chapters';

  @override
  String get chooseABackup => 'Choose a backup';

  @override
  String get chooseAFile => 'Choose a file';

  @override
  String get chooseAFolder => 'Choose a folder';

  @override
  String get chooseFolder => 'Choose folder';

  @override
  String get chooseFolderText =>
      'Choose the folder where Podkast keeps your podcasts. Podkast can read and write only this folder.';

  @override
  String get choosePodcasts => 'Choose podcasts';

  @override
  String get chooseTheFolder => 'Choose the folder';

  @override
  String get chooseTheFolderText =>
      'Each subfolder is a podcast. Podkast can read and write only the folder that you choose.';

  @override
  String chosenPodcasts({required int chosen, required int total}) {
    return '$chosen of $total podcasts';
  }

  @override
  String get clear => 'Clear';

  @override
  String get copyLink => 'Copy the link';

  @override
  String get daily => 'Daily';

  @override
  String date({required DateTime date}) {
    final intl.DateFormat dateDateFormat = intl.DateFormat(
      'd MMM y',
      localeName,
    );
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String decimal({required double value}) {
    final intl.NumberFormat valueNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String valueString = valueNumberFormat.format(value);

    return '$valueString';
  }

  @override
  String get delete => 'Delete';

  @override
  String get deleteAll => 'Delete all';

  @override
  String get deleteAllQuestion => 'Delete all from this phone?';

  @override
  String deleteFilesText({required int count, required String size}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: '1 episode',
    );
    return '$_temp0, $size. Their files go from this phone.';
  }

  @override
  String get deleteFromPhone => 'Delete from phone';

  @override
  String get deleteQuestion => 'Delete from this phone?';

  @override
  String get download => 'Download';

  @override
  String get downloadAnyway => 'Download anyway';

  @override
  String get downloaded => 'Downloaded';

  @override
  String get downloadFailed => 'Download failed';

  @override
  String get downloading => 'Downloading';

  @override
  String downloadingPercent({required int percent}) {
    return 'Downloading · $percent %';
  }

  @override
  String get endOfEpisode => 'End of episode';

  @override
  String get endSelection => 'End selection';

  @override
  String get enterKey => 'Enter the key';

  @override
  String get enterKeyText =>
      'Enter your Podcast Index key for more results and the trending podcasts.';

  @override
  String episodeCount({required int count}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: '1 episode',
    );
    return '$_temp0';
  }

  @override
  String episodesDeleted({required int count}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes deleted',
      one: '1 episode deleted',
    );
    return '$_temp0';
  }

  @override
  String episodesDeleteQuestion({required int count}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Delete $count episodes?',
      one: 'Delete 1 episode?',
    );
    return '$_temp0';
  }

  @override
  String episodesDownloading({required int count}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Downloading $count episodes',
      one: 'Downloading 1 episode',
    );
    return '$_temp0';
  }

  @override
  String episodesDownloadQuestion({required int count}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Download $count episodes?',
      one: 'Download 1 episode?',
    );
    return '$_temp0';
  }

  @override
  String get episodesNotLoaded => 'Can’t load episodes.';

  @override
  String episodesPlayed({required int count}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes marked as played',
      one: '1 episode marked as played',
    );
    return '$_temp0';
  }

  @override
  String episodesPlayedQuestion({required int count}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mark as played $count episodes?',
      one: 'Mark as played 1 episode?',
    );
    return '$_temp0';
  }

  @override
  String episodesUnplayed({required int count}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes marked as unplayed',
      one: '1 episode marked as unplayed',
    );
    return '$_temp0';
  }

  @override
  String episodesUnplayedQuestion({required int count}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Mark as unplayed $count episodes?',
      one: 'Mark as unplayed 1 episode?',
    );
    return '$_temp0';
  }

  @override
  String everyDays({required int days}) {
    return 'Every ~$days days';
  }

  @override
  String get everyEpisodePlayed => 'Every episode is played.';

  @override
  String get everyTwoWeeks => 'Every 2 weeks';

  @override
  String get export => 'Export';

  @override
  String exported({required int count, required String file}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts exported to $file.',
      one: '1 podcast exported to $file.',
    );
    return '$_temp0';
  }

  @override
  String exportFailed({required String cause}) {
    return 'Export failed: $cause';
  }

  @override
  String get exportNow => 'Export now';

  @override
  String get exportPodcasts => 'Export podcasts';

  @override
  String feedFrom({required String host}) {
    return 'Feed: $host';
  }

  @override
  String fileNotRead({required String cause}) {
    return 'Can’t read it: $cause';
  }

  @override
  String get filesGo => 'Their files go from this phone.';

  @override
  String get findPodcasts => 'Find podcasts';

  @override
  String folderGone({required String folder}) {
    return '$folder is gone, or has another name. Choose it again, or choose another folder.';
  }

  @override
  String folderLost({required String folder}) {
    return '$folder\nNo more access: choose the folder again';
  }

  @override
  String folderLostCard({required String folder}) {
    return 'Podkast has no more access to $folder. Choose the folder again to see its podcasts.';
  }

  @override
  String folderLostText({required String folder}) {
    return 'Podkast cannot open $folder. Choose the folder again to get your podcasts back.';
  }

  @override
  String get folderNotChosen => 'Not chosen';

  @override
  String get folderNotFound => 'Folder not found';

  @override
  String folderNotFoundCard({required String folder}) {
    return 'Folder not found: $folder';
  }

  @override
  String get folderNow => 'Folder now';

  @override
  String folderRefused({required String cause}) {
    return 'Can’t use this folder: $cause';
  }

  @override
  String get folderText =>
      'Podkast saves your downloads in this folder, and plays the audio files that you put there.';

  @override
  String forwardSeconds({required int seconds}) {
    return 'Forward $seconds seconds';
  }

  @override
  String freshCount({required int count}) {
    return '$count new';
  }

  @override
  String get hidePlayed => 'Hide played';

  @override
  String hoursMinutes({required int hours, required String minutes}) {
    return '$hours h $minutes min';
  }

  @override
  String get importAndExport => 'Import and export';

  @override
  String get importAndExportSubscriptions => 'Import and export subscriptions';

  @override
  String get importAndExportText => 'Move your podcasts from or to another app';

  @override
  String get indexKeyNotSet => 'Podcast Index: not set';

  @override
  String get indexKeySet => 'Podcast Index: set';

  @override
  String get indexRefusedKey => 'Podcast Index refused your key.';

  @override
  String inProgressCount({required int count}) {
    return '$count in progress';
  }

  @override
  String inQueue({required int position}) {
    return 'In queue (#$position)';
  }

  @override
  String get keyExplanation =>
      'Podkast finds podcasts with your own free key. It stays on this phone, encrypted.';

  @override
  String get keyGiftResults => 'More results in the search';

  @override
  String get keyGiftResultsText => 'Also the podcasts that Apple does not have';

  @override
  String get keyGiftShare => 'More podcasts to share';

  @override
  String get keyGiftShareText => 'It tells which podcasts are public';

  @override
  String get keyGiftTrendingText => 'The podcasts that people listen to now';

  @override
  String get keyLoss =>
      'The search uses Apple only, and there is no Trending, until you enter a key again.';

  @override
  String get keyMissing => 'Add your Podcast Index key in the settings.';

  @override
  String get keyStepCopy => 'Copy the key and the secret, and paste them here';

  @override
  String get keyStepSignUp => 'Sign up';

  @override
  String get keyText =>
      'An open directory of podcasts. Without this key, the search uses Apple only.';

  @override
  String get latestEpisodes => 'Latest episodes';

  @override
  String get latestEpisodesNone =>
      'No episodes yet. Subscribe to podcasts to see their latest episodes here.';

  @override
  String get libraryEmpty =>
      'No podcasts yet.\n\nTap the search icon to find podcasts and subscribe from their page, or choose a folder of audio files in the settings.';

  @override
  String libraryEmptyFolder({required String folder}) {
    return 'No podcasts yet.\n\nTap the search icon to find podcasts and subscribe from their page, or copy audio files into $folder, one subfolder per podcast, then pull down.';
  }

  @override
  String get linkAllKnown => 'You already have all the podcasts of this link.';

  @override
  String linkCopied({required int count}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Link copied, with $count podcasts.',
      one: 'Link copied, with 1 podcast.',
    );
    return '$_temp0';
  }

  @override
  String get linkDamaged => 'This link is damaged. Copy the whole message.';

  @override
  String linkHas({required int count}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This link has $count podcasts. Choose the ones to add.',
      one: 'This link has 1 podcast. Choose the ones to add.',
    );
    return '$_temp0';
  }

  @override
  String get linkNone => 'No link of Podkast to paste. Copy the message first.';

  @override
  String get linkTooNew =>
      'This link comes from a newer Podkast. Update the app first.';

  @override
  String get markAsPlayed => 'Mark as played';

  @override
  String get markAsUnplayed => 'Mark as unplayed';

  @override
  String minutesLong({required int minutes}) {
    return '$minutes minutes';
  }

  @override
  String minutesShort({required int minutes}) {
    return '$minutes min';
  }

  @override
  String get monthly => 'Monthly';

  @override
  String get more => 'More';

  @override
  String get moveLeft => 'Move left';

  @override
  String get moveRight => 'Move right';

  @override
  String get newestFirst => 'Newest first';

  @override
  String get noEpisodes => 'No episodes yet.';

  @override
  String get noMoreAccess => 'No more access';

  @override
  String noPodcastsFound({required String query}) {
    return 'No podcasts found for “$query”.';
  }

  @override
  String get noPodcastsInFile => 'No podcasts in this file.';

  @override
  String get noSubscriptionsToExport => 'No subscriptions to export.';

  @override
  String get noSubscriptionsToShare => 'No subscriptions to share.';

  @override
  String get notABackup => 'Not a Podkast backup.';

  @override
  String get nothingOnPhone => 'Nothing on this phone';

  @override
  String get nothingPlaying => 'Nothing playing';

  @override
  String get nothingToDelete => 'Nothing to delete';

  @override
  String get nothingToDownload => 'Nothing to download';

  @override
  String get nothingToPlay => 'Nothing to play';

  @override
  String get nothingTrending => 'Nothing trending right now.';

  @override
  String get notInLink => 'Not in the link';

  @override
  String get notInLinkText =>
      'Private or paid podcasts, and podcasts that Podcast Index does not know or could not check.';

  @override
  String get notOpml => 'Not an OPML file.';

  @override
  String get nowPlaying => 'Now playing';

  @override
  String offlineBanner({required String date}) {
    return 'Offline · episodes as of $date. Downloaded ones play without network.';
  }

  @override
  String offlineCount({required int count}) {
    return '$count offline';
  }

  @override
  String onSpeaker({required String speaker}) {
    return 'On $speaker';
  }

  @override
  String get otherFiles => 'Other files on this phone';

  @override
  String get pasteLink => 'Paste the link';

  @override
  String get pause => 'Pause';

  @override
  String get pickEpisode => 'Pick an episode to listen';

  @override
  String get play => 'Play';

  @override
  String get playbackFailed => 'Playback failed';

  @override
  String get playbackSpeed => 'Playback speed';

  @override
  String playbackStopped({required String cause}) {
    return 'Playback stopped: $cause';
  }

  @override
  String get played => 'Played';

  @override
  String playedOf({required int played, required int total}) {
    return '$played of $total episodes played';
  }

  @override
  String playedOfTotal({required int total}) {
    return '/ $total played';
  }

  @override
  String get playNext => 'Play next';

  @override
  String get podcasts => 'Podcasts';

  @override
  String podcastsAdded({required int count}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts added.',
      one: '1 podcast added.',
    );
    return '$_temp0';
  }

  @override
  String podcastsAddedAndKnown({required int count, required int known}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count podcasts added, $known already subscribed.',
      one: '1 podcast added, $known already subscribed.',
    );
    return '$_temp0';
  }

  @override
  String get podcastsFolder => 'Podcasts folder';

  @override
  String get queueEmpty =>
      'Nothing queued.\n\nUse “Play next” in an episode’s menu. Then drag to reorder, or swipe to remove.';

  @override
  String get readOnlyHint =>
      'Subscribe, then open it from your podcasts to play or download episodes.';

  @override
  String get removeFromQueue => 'Remove from queue';

  @override
  String get requestRejected => 'Request rejected';

  @override
  String get restore => 'Restore';

  @override
  String get restoreConfirmText =>
      'It replaces all the data on this phone. Podkast closes: open it again to finish.';

  @override
  String restoreFailed({required String cause}) {
    return 'Restore failed: $cause';
  }

  @override
  String get restoreQuestion => 'Restore this backup?';

  @override
  String get restoreText =>
      'Choose a backup file. It replaces all the data on this phone. Podkast then closes: open it again to finish.';

  @override
  String get results => 'Results';

  @override
  String get resume => 'Resume';

  @override
  String get retryDownload => 'Retry download';

  @override
  String get searchHint => 'Search podcasts (3+ letters)';

  @override
  String get searchNotReached => 'Can’t reach the podcast directory.';

  @override
  String secondsShort({required int seconds}) {
    return '$seconds s';
  }

  @override
  String get sectionData => 'Your data';

  @override
  String get sectionOnline => 'Online';

  @override
  String get sectionPhone => 'On this phone';

  @override
  String get selectAll => 'Select all';

  @override
  String selectedCount({required int count}) {
    return '$count selected';
  }

  @override
  String get selectionApplies => 'This applies to every selected episode.';

  @override
  String get selectNone => 'Select none';

  @override
  String shareMessage({required String link}) {
    return 'My podcasts on Podkast:\n$link\n\nIf the link does not open, copy this message. Then in Podkast: Settings, Import and export subscriptions, Paste the link.';
  }

  @override
  String get sharePodcasts => 'Share podcasts';

  @override
  String get showPlayed => 'Show played';

  @override
  String showPlayedCount({required int count}) {
    return 'Show $count played';
  }

  @override
  String since({required int year}) {
    return 'Since $year';
  }

  @override
  String sizeBytes({required String size}) {
    return '$size B';
  }

  @override
  String sizeGigabytes({required String size}) {
    return '$size GB';
  }

  @override
  String sizeKilobytes({required String size}) {
    return '$size KB';
  }

  @override
  String sizeMegabytes({required String size}) {
    return '$size MB';
  }

  @override
  String sizeTerabytes({required String size}) {
    return '$size TB';
  }

  @override
  String get sleep => 'Sleep';

  @override
  String get sleepTimer => 'Sleep timer';

  @override
  String get sourceEpisodes =>
      'Episodes, artwork and audio: the servers of each podcast';

  @override
  String get sourceRatings =>
      'Search and ratings: Apple Podcasts, podcasts.apple.com';

  @override
  String get sourceTrending =>
      'Search and trending: Podcast Index, podcastindex.org';

  @override
  String get spaceLittle => 'Little space left';

  @override
  String spaceLittleText({
    required int count,
    required String left,
    required String size,
  }) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: 'This episode',
    );
    return '$_temp0: about $size. Only $left would be left on this phone.';
  }

  @override
  String get spaceMissing => 'Not enough space';

  @override
  String spaceMissingText({
    required int count,
    required String free,
    required String size,
  }) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: 'This episode',
    );
    return '$_temp0: about $size, but only $free is free on this phone.';
  }

  @override
  String get speed => 'Speed';

  @override
  String get stopUsing => 'Stop using';

  @override
  String get stopUsingFolder => 'Stop using this folder';

  @override
  String get stopUsingFolderText =>
      'Podkast gives up its access, and the podcasts of the folder leave the list. Your files stay on this phone.';

  @override
  String get stopUsingQuestion => 'Stop using this folder?';

  @override
  String stopUsingQuestionText({required String folder}) {
    return 'Podkast gives up its access to $folder, and its podcasts leave the list. Your files stay on this phone. Choose the folder again to resume where you were.';
  }

  @override
  String get storage => 'Storage';

  @override
  String get storageEmpty =>
      'Nothing on this phone.\n\nDownload episodes from a podcast’s menu (⋮), or select them with a long press.';

  @override
  String storageUsed({required int count, required String size}) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count episodes',
      one: '1 episode',
    );
    return '$_temp0 · $size on this phone';
  }

  @override
  String get subscribe => 'Subscribe';

  @override
  String get subscribed => 'Subscribed';

  @override
  String thousands({required String count}) {
    return '${count}K';
  }

  @override
  String get tileNowPlaying => 'now playing';

  @override
  String get tileOnPhone => 'on this phone';

  @override
  String timeLeft({required String time}) {
    return '$time left';
  }

  @override
  String timeLeftAtLeast({required String time}) {
    return '≥ $time left';
  }

  @override
  String get trending => 'Trending';

  @override
  String get turnOff => 'Turn off';

  @override
  String get unexpectedFormat => 'Unexpected response format';

  @override
  String unplayedCount({required int count}) {
    return '$count unplayed';
  }

  @override
  String get upNext => 'Up next';

  @override
  String upNextCount({required int count}) {
    return 'Up next ($count)';
  }

  @override
  String get volumeBoost => 'Volume boost';

  @override
  String get weekly => 'Weekly';

  @override
  String get withFile => 'With a file';

  @override
  String get withFileText =>
      'An OPML file is a list of podcasts that any podcast app can read. Use it to change apps. An import adds podcasts and removes none. An export goes in the Download folder.';

  @override
  String get withLink => 'With a link';

  @override
  String get withLinkText =>
      'Share podcasts with a friend who has Podkast. The link has the podcasts that you choose, and nothing else.';
}
