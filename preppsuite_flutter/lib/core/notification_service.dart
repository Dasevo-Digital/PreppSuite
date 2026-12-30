import 'dart:async';
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../features/warnings/application/warning_translations.dart';
import '../l10n/generated/app_localizations.dart';
import '../local_db/database.dart' show Warning;
import '../model/categories.dart' show WarningSeverity;

import 'package:timezone/timezone.dart' as tz;

import '../features/inventory/application/expiry_reminder_planner.dart';
import '../features/inventory/application/device_charge.dart';
import '../features/inventory/application/refill_reminder_planner.dart';
import 'notification_capabilities.dart';
import '../features/knowledge/application/document_deadline.dart';

/// How insistently a warning may interrupt on iOS (#101).
///
/// Severe and extreme warnings are time-sensitive: they reach the lock
/// screen through a Focus mode and "Do not disturb", which is the whole
/// point of a warning that arrives at night. Everything below stays an
/// ordinary notification -- a minor one is announced only where somebody
/// chose that level (see `WarningNotificationScope`), and letting a
/// moderate one through every Focus would teach people to switch the
/// channel off.
///
/// Time-sensitive and not critical: a critical alert also overrides the
/// mute switch, and needs Apple's approval case by case.
///
/// **Without effect for now.** Time-sensitive delivery needs the
/// `com.apple.developer.usernotifications.time-sensitive` entitlement, and
/// a personal development team cannot have it: Xcode refuses to create a
/// profile, and with the entitlement in place no device build signs at all
/// (tried 2026-10-04). Without it iOS treats the level as `active`, so this
/// is harmless today and takes effect once the app is signed by a paid
/// developer account -- add the entitlement then (#101). macOS keeps the
/// default: its packages are signed ad hoc, and a restricted entitlement
/// there stops the app from starting at all.
InterruptionLevel warningInterruptionLevel(WarningSeverity severity) =>
    switch (severity) {
      WarningSeverity.severe ||
      WarningSeverity.extreme => InterruptionLevel.timeSensitive,
      WarningSeverity.minor ||
      WarningSeverity.moderate ||
      WarningSeverity.unknown => InterruptionLevel.active,
    };

/// The level [warning] is notified at.
///
/// An all-clear is for whoever is still waiting for it, not for anybody who
/// has gone back to sleep: whatever its own level, it neither breaks through
/// a focus nor takes the channel for extreme warnings (#555).
@visibleForTesting
WarningSeverity warningNotificationLevel(Warning warning) => warning.isAllClear
    ? WarningSeverity.minor
    : WarningSeverity.fromName(warning.severity);

/// The Android channel for extreme warnings, apart from the others (#264).
///
/// Android decides per channel whether a notification may come through
/// "Do not disturb", and only the person holding the telephone can allow
/// it: an app that sets it itself needs access to the whole policy,
/// which is more than a warning app should ask for. With every warning
/// in one channel the choice was all or nothing, and nobody lets a
/// moderate frost warning wake them at three. Extreme warnings -- the
/// ones that say leave now -- have this channel to themselves, so it can
/// be let through on its own. The settings screen opens it.
///
/// The name here is German, and is what a channel first made in the
/// background is called; the open app names every channel in its own
/// language with [androidNotificationChannels] (#344).
const extremeWarningChannel = AndroidNotificationChannel(
  'warnings_extreme',
  'Extreme Warnungen',
  description: 'Warnungen der höchsten Stufe, zum Beispiel Evakuierungen.',
  importance: Importance.max,
);

/// Every Android channel the app posts to, named in [l10n]'s language.
///
/// Android shows a channel under the name it was made with and keeps it,
/// so the names given with each notification -- German, because the
/// background worker posts some of them -- were what a household saw in
/// the system settings in every language (#344). The open app hands these
/// to Android, which renames a channel it already has and leaves its
/// importance and the household's own choices alone. The importance of
/// each is the one its notifications ask for, in case this is the first.
List<AndroidNotificationChannel> androidNotificationChannels(
  AppLocalizations l10n,
) => [
  AndroidNotificationChannel(
    'warnings',
    l10n.notificationChannelWarnings,
    importance: Importance.high,
  ),
  AndroidNotificationChannel(
    extremeWarningChannel.id,
    l10n.notificationChannelExtremeWarnings,
    description: l10n.notificationChannelExtremeWarningsBody,
    importance: extremeWarningChannel.importance,
  ),
  AndroidNotificationChannel('expiry', l10n.notificationChannelExpiry),
  AndroidNotificationChannel(
    'document-deadlines',
    l10n.notificationChannelDocumentDeadlines,
  ),
  AndroidNotificationChannel('refill', l10n.notificationChannelRefill),
  AndroidNotificationChannel('charge', l10n.notificationChannelCharge),
  AndroidNotificationChannel(
    'equipment-checks',
    l10n.notificationChannelEquipmentChecks,
  ),
  AndroidNotificationChannel('backup-reminder', l10n.notificationChannelBackup),
  AndroidNotificationChannel('review-reminder', l10n.notificationChannelReview),
  AndroidNotificationChannel('outage', l10n.notificationChannelOutage),
  AndroidNotificationChannel(
    'outage-devices',
    l10n.notificationChannelOutageDevices,
    importance: Importance.high,
  ),
  AndroidNotificationChannel(
    'outage-running',
    l10n.notificationChannelOutageRunning,
    importance: Importance.low,
  ),
  AndroidNotificationChannel('warning-day', l10n.notificationChannelWarningDay),
];

/// What a warning of [severity] looks like on Android.
///
/// [mayBeUp] is a notification that a poll which was ended may already have
/// shown (#479): if it is still there, putting it up again is silent. Never
/// for a warning that rose to a higher level, which has to ring again
/// although it replaces the one that is up.
@visibleForTesting
AndroidNotificationDetails warningAndroidDetails(
  WarningSeverity severity, {
  bool mayBeUp = false,
}) => severity == WarningSeverity.extreme
    ? AndroidNotificationDetails(
        extremeWarningChannel.id,
        extremeWarningChannel.name,
        channelDescription: extremeWarningChannel.description,
        importance: Importance.max,
        priority: Priority.max,
        // A warning is public information, and the lock screen is where
        // it is read at night.
        visibility: NotificationVisibility.public,
        onlyAlertOnce: mayBeUp,
      )
    : AndroidNotificationDetails(
        'warnings',
        'Warnungen',
        importance: Importance.high,
        priority: Priority.high,
        onlyAlertOnce: mayBeUp,
      );

/// The title of a warning's notification: what the app calls it in
/// [language] (#357).
@visibleForTesting
String warningNotificationTitle(Warning warning, String language) {
  AppLocalizations? l10n;
  try {
    l10n = lookupAppLocalizations(Locale(language));
  } on FlutterError {
    l10n = null;
  }
  return warning.titleIn(language, allClear: l10n?.warningAllClearTitle);
}

/// The line beneath: the event where it says more than the title, the
/// area otherwise. It was the event always, and for a BBK warning that is
/// its headline once more, or the German "Gefahreninformation" beneath a
/// translated title (#357).
@visibleForTesting
String? warningNotificationBody(Warning warning, String language) {
  final text = warning.textIn(language);
  final title = text.headline.toLowerCase();
  final event = text.event.trim();
  if (event.isNotEmpty && !title.contains(event.toLowerCase())) return event;
  final area = warning.areaDescription?.trim();
  if (area == null || area.isEmpty) return null;
  return area.split('\n').map((line) => line.trim()).join(', ');
}

/// One notification of a running blackout (#444).
class OutageNotice {
  const OutageNotice({
    required this.id,
    required this.at,
    required this.title,
    required this.body,
    this.ownDevice = false,
  });

  /// One of [NotificationService.outageReminderIds].
  final int id;
  final DateTime at;

  /// Read on a locked screen: never what is in the stock, and never the
  /// name of a device.
  final String title;
  final String body;

  /// About a battery and not about food (#488). On Android a channel of
  /// its own, louder and apart in the system's settings.
  final bool ownDevice;
}

/// A stretch of a running blackout that Android counts down (#444).
class OutageCountdown {
  const OutageCountdown({
    required this.id,
    required this.from,
    required this.until,
    required this.title,
    required this.body,
  });

  final int id;
  final DateTime from;
  final DateTime until;
  final String title;
  final String body;
}

/// On-device notifications.
///
/// Warnings are announced from two places that have to produce the same
/// notification: `WarningSyncController` while a screen is open, and the
/// Android background worker while the app is closed. Expiry reminders are
/// scheduled ahead of time and need nothing running at all.
class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  /// One that has not set anything up yet: [instance] does that once for
  /// a whole test file.
  @visibleForTesting
  NotificationService.fresh();

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  /// The setup under way, shared by everyone who asks meanwhile (#517).
  Future<void>? _initializing;

  final _taps = StreamController<String>.broadcast();
  bool _launchTaken = false;

  /// The payloads of the notifications tapped while the app runs (#382).
  /// Until then a tap only opened the app, on every platform: nothing
  /// listened for it.
  Stream<String> get taps => _taps.stream;

  /// The payload of the notification whose tap started the app, once;
  /// null for a start any other way, and on every later call.
  Future<String?> takeLaunchPayload() async {
    if (_launchTaken) return null;
    _launchTaken = true;
    try {
      await _ensureInitialized();
      final details = await _plugin.getNotificationAppLaunchDetails();
      if (!(details?.didNotificationLaunchApp ?? false)) return null;
      final payload = details?.notificationResponse?.payload;
      return payload == null || payload.isEmpty ? null : payload;
    } on Object {
      // A platform without launch details, or a plugin that is not there:
      // the app started, which is what it would have done anyway.
      return null;
    }
  }

  void _tapped(NotificationResponse response) {
    final payload = response.payload;
    if (payload != null && payload.isNotEmpty) _taps.add(payload);
  }

  /// Sets the plugin up once; every call waits until it is ready (#517).
  ///
  /// The flag used to be set before the wait, and only the first caller
  /// waited. On Windows the plugin has set itself up on a thread of its
  /// own since 4.1.0, and refuses everything until that is done: the
  /// schedulers of the shell all start together, so all but one of them
  /// ran into it. A setup that failed is forgotten, so that the next call
  /// tries again instead of being without a plugin until the next start.
  ///
  /// A flag beside the future: a test's clock ends with the test, and a
  /// future it completed never answers anybody afterwards.
  Future<void> _ensureInitialized() async {
    if (_initialized) return;
    await (_initializing ??= _initialize().whenComplete(
      () => _initializing = null,
    ));
  }

  /// Nothing in here may go through [_ensureInitialized]: it would wait
  /// for itself.
  Future<void> _initialize() async {
    final ready = await _plugin.initialize(
      onDidReceiveNotificationResponse: _tapped,
      settings: const InitializationSettings(
        // Permission is requested explicitly when the user enables
        // notifications in Settings (see [requestPermission]), not here —
        // asking at every app start regardless of intent is bad practice
        // and is exactly what these `request*Permission: false` flags
        // avoid (per the plugin's own guidance).
        macOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        // Both desktops refuse to initialise without their own settings,
        // and the failure is an unhandled exception from the timer that
        // schedules expiry reminders — not a missing notification. It
        // took running the app on Linux to see it.
        //
        // The action name is the app's own, which is a proper noun and
        // needs no translation. GNOME and KDE do not display it anyway;
        // it names the action that clicking the notification triggers.
        linux: LinuxInitializationSettings(defaultActionName: 'PreppSuite'),
        windows: WindowsInitializationSettings(
          appName: 'PreppSuite',
          // Company.Product form, and stable: Windows ties delivered
          // notifications to it, so changing it orphans the ones already
          // scheduled. Changed once, with the identifier (it was
          // `Status403.PreppSuite`); the reminders are scheduled again
          // from the inventory, so what is orphaned is only what was
          // already pending at the update.
          appUserModelId: 'Dasevo.PreppSuite',
          guid: '9E1A6D86-E8D0-4CEB-897C-8D7E50D5BEE7',
        ),
      ),
    );
    // Windows reports a failure as false. macOS and iOS answer false as
    // well, about a permission that was not asked for.
    if (ready == false &&
        !kIsWeb &&
        defaultTargetPlatform == TargetPlatform.windows) {
      throw StateError('The notification plugin could not be set up');
    }
    await _makeExtremeWarningChannel();
    _initialized = true;
  }

  Future<void> _makeExtremeWarningChannel() async {
    // Made up front rather than with the first extreme warning, so that
    // the settings screen has a channel to open before there ever was one.
    // Only where it is missing: making it again would rename it back to
    // German, in the background worker as well (#344).
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;
    try {
      final existing = await android.getNotificationChannels() ?? const [];
      if (!existing.any((channel) => channel.id == extremeWarningChannel.id)) {
        await android.createNotificationChannel(extremeWarningChannel);
      }
    } on Object {
      // No reason to be without any notification: the first extreme
      // warning brings its channel along, and so does [nameAndroidChannels].
    }
  }

  /// Names every Android channel in [l10n]'s language, see
  /// [androidNotificationChannels]. Nothing anywhere else.
  Future<void> nameAndroidChannels(AppLocalizations l10n) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _ensureInitialized();
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (android == null) return;
    for (final channel in androidNotificationChannels(l10n)) {
      await android.createNotificationChannel(channel);
    }
  }

  static const _androidSettings = MethodChannel('preppsuite/notifications');

  /// Opens Android's settings for [extremeWarningChannel], where "Do not
  /// disturb" can be let through for it. False where that did not open.
  Future<bool> openExtremeWarningSettings() async {
    try {
      await _ensureInitialized();
      return await _androidSettings.invokeMethod<bool>('openChannelSettings', {
            'channel': extremeWarningChannel.id,
          }) ??
          false;
    } on Object {
      return false;
    }
  }

  /// Requests OS notification permission. Returns whether it was granted —
  /// callers should only flip their "notifications enabled" preference on
  /// if this returns `true`.
  Future<bool> requestPermission() async {
    await _ensureInitialized();

    final macOSGranted = await _plugin
        .resolvePlatformSpecificImplementation<
          MacOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    if (macOSGranted != null) return macOSGranted;

    final iOSGranted = await _plugin
        .resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin
        >()
        ?.requestPermissions(alert: true, badge: true, sound: true);
    if (iOSGranted != null) return iOSGranted;

    final androidGranted = await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
    if (androidGranted != null) return androidGranted;

    // No platform-specific implementation resolved (e.g. desktop other
    // than macOS) — assume granted, `show()` will just no-op if not.
    return true;
  }

  /// Whether the system would show a notification right now.
  ///
  /// Asked again every time, because the answer is the person's to change
  /// in the system settings at any moment, and a notification posted
  /// without permission disappears without a word (#333). True where the
  /// platform cannot say, and when asking fails: then showing it is the
  /// better guess.
  Future<bool> systemAllowsNotifications() async {
    try {
      await _ensureInitialized();
      final android = await _plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.areNotificationsEnabled();
      if (android != null) return android;
      final iOS = await _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >()
          ?.checkPermissions();
      if (iOS != null) return iOS.isEnabled;
      final macOS = await _plugin
          .resolvePlatformSpecificImplementation<
            MacOSFlutterLocalNotificationsPlugin
          >()
          ?.checkPermissions();
      if (macOS != null) return macOS.isEnabled;
    } on Object {
      // A plugin that cannot answer says nothing about the permission.
    }
    return true;
  }

  /// Opens this app's page in the system's notification settings, for a
  /// permission that can no longer be asked for. False where it did not
  /// open.
  ///
  /// All three systems that keep such a page. Only Android's was asked,
  /// and on a Mac or an iPad the button that should lead there did nothing
  /// at all (#333).
  Future<bool> openSystemNotificationSettings() async {
    try {
      await _ensureInitialized();
      final opened =
          await _plugin
              .resolvePlatformSpecificImplementation<
                AndroidFlutterLocalNotificationsPlugin
              >()
              ?.openAppNotificationSettings() ??
          await _plugin
              .resolvePlatformSpecificImplementation<
                IOSFlutterLocalNotificationsPlugin
              >()
              ?.openAppNotificationSettings() ??
          await _plugin
              .resolvePlatformSpecificImplementation<
                MacOSFlutterLocalNotificationsPlugin
              >()
              ?.openAppNotificationSettings();
      return opened ?? false;
    } on Object {
      return false;
    }
  }

  /// Announces [warning] in [language] where the BBK sent a translation
  /// into it, in German otherwise (#357).
  Future<void> showLocalWarning(
    Warning warning, {
    String language = 'de',
  }) async {
    await _ensureInitialized();
    final level = warningNotificationLevel(warning);
    await _plugin.show(
      // Stable per-warning id so re-notifying the same warning (e.g. after
      // an unrelated field update) replaces rather than stacks.
      id: warning.externalId.hashCode,
      title: warningNotificationTitle(warning, language),
      body: warningNotificationBody(warning, language),
      payload: '$warningPayloadPrefix${warning.externalId}',
      notificationDetails: NotificationDetails(
        macOS: const DarwinNotificationDetails(),
        iOS: DarwinNotificationDetails(
          interruptionLevel: warningInterruptionLevel(level),
        ),
        android: warningAndroidDetails(
          level,
          // A claim that ran out: the poll that held it was ended before
          // it could say whether the notification was up. A rise in level
          // clears the claim, so it is never taken for that.
          mayBeUp: warning.claimedAt != null,
        ),
      ),
    );
  }

  /// Payload prefix marking a notification as an expiry reminder, so
  /// [scheduleExpiryReminders] can clear exactly its own pending ones and
  /// leave anything else (warnings) alone.
  static const expiryPayloadPrefix = 'expiry:';
  static const refillPayloadPrefix = 'refill:';
  static const deviceChargePayloadPrefix = 'charge-item:';
  static const documentPayloadPrefix = 'document-deadline:';

  /// The payloads of the reminders that come one at a time, and the
  /// prefix of a warning's. Public because a tapped notification is taken
  /// back to its page by them (#382).
  static const chargeReminderPayload = 'charge-reminder';
  static const backupReminderPayload = 'backup-reminder';
  static const reviewReminderPayload = 'review-reminder';
  static const warningDayPayload = 'warning-day';
  static const outagePayload = 'outage';
  static const warningPayloadPrefix = 'warning:';
  static const _chargeReminderId = 90407;
  static const _warningDayId = 90408;
  static const _backupReminderId = 90409;
  static const _reviewReminderId = 90410;

  /// A blackout's notifications have fixed ids, a dozen of them, so that
  /// "the power is back" finds every one without asking what is pending
  /// (#444). Twelve and the single ones above are what
  /// `maxScheduledExpiryReminders` leaves free of the 64 iOS keeps.
  static const firstOutageReminderId = 90420;
  static const outageReminderCount = 12;
  static final outageReminderIds = {
    for (var i = 0; i < outageReminderCount; i++) firstOutageReminderId + i,
  };

  /// Android's running notification, one per stretch of the blackout: a
  /// second one planned under the same id would replace the first.
  static const firstOutageCountdownId = 90440;
  static const _outageCountdownIds = {90440, 90441, 90442};

  /// Adds the expiry reminders [reminders]; [cancelReminders] clears the
  /// old ones first.
  ///
  /// Rescheduling wholesale rather than diffing: the planner already
  /// produces the complete set that should be pending, and an item's
  /// expiration date, name or existence can change between runs. Cancel-
  /// then-schedule is a few more platform calls but cannot leave a
  /// reminder behind for an item that no longer expires then.
  ///
  /// [title] and [body] build the user-facing text, so this stays free of
  /// localization concerns — see `expiry_reminder_scheduler.dart`.
  Future<void> scheduleExpiryReminders(
    List<ExpiryReminder> reminders, {
    required String Function(ExpiryReminder) title,
    required String Function(ExpiryReminder) body,
  }) async {
    // Nothing to schedule with where the platform cannot hold a
    // notification until a date. Returning quietly rather than throwing:
    // the scheduler runs on a timer behind every tab, so a failure here
    // is an unhandled exception every few minutes and no notification
    // either way.
    if (!supportsScheduledNotifications) return;

    await _ensureInitialized();

    for (final reminder in reminders) {
      await _plugin.zonedSchedule(
        id: reminder.id,
        title: title(reminder),
        body: body(reminder),
        payload: '$expiryPayloadPrefix${reminder.itemClientId}',
        // `fireAt` is local wall-clock time; converting it to UTC gives the
        // right absolute instant without needing the timezone database and
        // a platform channel to name the local zone. The only cost is that
        // a reminder scheduled across a DST change fires an hour off its
        // intended hour, which does not matter for a date-based nudge.
        scheduledDate: tz.TZDateTime.from(reminder.fireAt.toUtc(), tz.UTC),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: const NotificationDetails(
          macOS: DarwinNotificationDetails(),
          iOS: DarwinNotificationDetails(),
          android: AndroidNotificationDetails(
            'expiry',
            'Ablaufende Vorräte',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
      );
    }
  }

  /// Cancels every pending reminder the inventory and the documents plan
  /// -- expiry, prescription, device battery, document deadline -- with
  /// one look at what is pending rather than one per kind.
  ///
  /// The four `schedule…Reminders` below only add; this clears the way for
  /// them. Until #343 each kind could also clear itself, by payload, and
  /// nothing used that any more -- and on Windows it could not work.
  Future<void> cancelReminders() async {
    if (!supportsScheduledNotifications) return;

    await _ensureInitialized();
    final pending = await _plugin.pendingNotificationRequests();
    for (final id in plannedReminderIds(
      pending,
      payloadsKept: pendingNotificationsKeepPayload,
    )) {
      await _plugin.cancel(id: id);
    }
  }

  static const _plannedPayloadPrefixes = [
    expiryPayloadPrefix,
    refillPayloadPrefix,
    deviceChargePayloadPrefix,
    documentPayloadPrefix,
  ];

  /// The reminders with one fixed id each, which their own schedulers
  /// look after and [cancelReminders] leaves alone.
  static const _singleReminderIds = {
    _chargeReminderId,
    _warningDayId,
    _backupReminderId,
    _reviewReminderId,
  };

  /// The ids [cancelReminders] cancels out of [pending], once per entry
  /// (#343).
  ///
  /// Told apart by payload rather than by recomputing ids: the ids are
  /// hashes that differ from one run to the next, and the reminders were
  /// scheduled by an earlier one. Where [payloadsKept] is false -- Windows
  /// -- a pending entry is a bare id. There every scheduled notification
  /// is a reminder (warnings are shown, never scheduled), so every one
  /// that is neither a [_singleReminderIds] nor a blackout's
  /// ([outageReminderIds]) is a planned one. An id listed
  /// twice is cancelled twice: Windows keeps a second toast under the same
  /// id, and its cancel removes one per call. Until #343 nothing matched
  /// there, and each start scheduled the whole set once more.
  @visibleForTesting
  static List<int> plannedReminderIds(
    Iterable<PendingNotificationRequest> pending, {
    required bool payloadsKept,
  }) => [
    for (final request in pending)
      if (payloadsKept
          ? _plannedPayloadPrefixes.any(
              (request.payload ?? '').startsWith,
            )
          : !_singleReminderIds.contains(request.id) &&
                !outageReminderIds.contains(request.id))
        request.id,
  ];

  /// Cancels the notification [id], as often as it is pending.
  ///
  /// One call where scheduling replaces the same id. On Windows each call
  /// removes one of possibly several toasts under it (#343), so it is
  /// called once per pending entry, and [atLeast] times regardless: one
  /// call also takes a notification already shown off the screen.
  Future<void> _cancelEvery(int id, {int atLeast = 1}) async {
    var times = atLeast;
    if (!schedulingReplacesSameId) {
      final pending = await _plugin.pendingNotificationRequests();
      final listed = pending.where((request) => request.id == id).length;
      if (listed > times) times = listed;
    }
    for (var i = 0; i < times; i++) {
      await _plugin.cancel(id: id);
    }
  }

  /// Schedules under [id] only after taking what is pending under it off,
  /// where scheduling would otherwise add a second one (#343).
  Future<void> _clearForFixedId(int id) async {
    if (!schedulingReplacesSameId) await _cancelEvery(id, atLeast: 0);
  }

  /// Adds [reminders]; [cancelReminders] clears the old ones first.
  Future<void> scheduleDocumentReminders(
    List<DocumentReminder> reminders, {
    required String title,
    required String body,
  }) async {
    if (!supportsScheduledNotifications) return;
    await _ensureInitialized();
    for (final reminder in reminders) {
      await _plugin.zonedSchedule(
        id: reminder.id,
        title: title,
        // A lock-screen notification must not disclose document names,
        // deadlines or where somebody keeps the original.
        body: body,
        payload: '$documentPayloadPrefix${reminder.documentId}',
        scheduledDate: tz.TZDateTime.from(reminder.fireAt.toUtc(), tz.UTC),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: NotificationDetails(
          macOS: const DarwinNotificationDetails(),
          iOS: const DarwinNotificationDetails(),
          android: const AndroidNotificationDetails(
            'document-deadlines',
            // The channel's name, not this notification's: it was the
            // title, and the channel kept the first one for good (#344).
            'Fristen für Dokumente',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
      );
    }
  }

  /// Adds prescription reminders (#150); [cancelReminders] clears the old
  /// ones first. Wholesale, like [scheduleExpiryReminders], and for the
  /// same reason.
  Future<void> scheduleRefillReminders(
    List<RefillReminder> reminders, {
    required String title,
    required String Function(RefillReminder) body,
  }) async {
    if (!supportsScheduledNotifications) return;

    await _ensureInitialized();

    for (final reminder in reminders) {
      await _plugin.zonedSchedule(
        id: reminder.id,
        title: title,
        body: body(reminder),
        payload: '$refillPayloadPrefix${reminder.itemClientId}',
        // Local wall-clock time to UTC; see [scheduleExpiryReminders].
        scheduledDate: tz.TZDateTime.from(reminder.fireAt.toUtc(), tz.UTC),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: const NotificationDetails(
          macOS: DarwinNotificationDetails(),
          iOS: DarwinNotificationDetails(),
          android: AndroidNotificationDetails(
            'refill',
            'Rezepte',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
      );
    }
  }

  /// Adds battery checks for single devices (#179); [cancelReminders]
  /// clears the old ones first. Wholesale, like [scheduleExpiryReminders],
  /// and for the same reason.
  Future<void> scheduleDeviceChargeReminders(
    List<DeviceChargeReminder> reminders, {
    required String title,
    required String Function(DeviceChargeReminder) body,
  }) async {
    if (!supportsScheduledNotifications) return;

    await _ensureInitialized();

    for (final reminder in reminders) {
      await _plugin.zonedSchedule(
        id: reminder.id,
        title: title,
        body: body(reminder),
        payload: '$deviceChargePayloadPrefix${reminder.itemClientId}',
        // Local wall-clock time to UTC; see [scheduleExpiryReminders].
        scheduledDate: tz.TZDateTime.from(reminder.fireAt.toUtc(), tz.UTC),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: const NotificationDetails(
          macOS: DarwinNotificationDetails(),
          iOS: DarwinNotificationDetails(),
          android: AndroidNotificationDetails(
            'charge',
            'Akkus',
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
          ),
        ),
      );
    }
  }

  /// Schedules the next routine check for rechargeable emergency equipment.
  /// Its fixed id means selecting another interval replaces the old check.
  Future<void> scheduleChargeReminder({
    required DateTime fireAt,
    required String title,
    required String body,
  }) async {
    if (!supportsScheduledNotifications) return;
    await _ensureInitialized();
    await _clearForFixedId(_chargeReminderId);
    await _plugin.zonedSchedule(
      id: _chargeReminderId,
      title: title,
      body: body,
      payload: chargeReminderPayload,
      scheduledDate: tz.TZDateTime.from(fireAt.toUtc(), tz.UTC),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: const NotificationDetails(
        macOS: DarwinNotificationDetails(),
        iOS: DarwinNotificationDetails(),
        android: AndroidNotificationDetails(
          'equipment-checks',
          'Akkus und Geräte prüfen',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
    );
  }

  Future<void> cancelChargeReminder() async {
    if (!supportsScheduledNotifications) return;
    await _ensureInitialized();
    await _cancelEvery(_chargeReminderId);
  }

  /// Schedules the reminder to write a backup again (#122). One fixed id,
  /// so a new backup or a new interval replaces the pending one.
  Future<void> scheduleBackupReminder({
    required DateTime fireAt,
    required String title,
    required String body,
  }) async {
    if (!supportsScheduledNotifications) return;
    await _ensureInitialized();
    await _clearForFixedId(_backupReminderId);
    await _plugin.zonedSchedule(
      id: _backupReminderId,
      title: title,
      body: body,
      payload: backupReminderPayload,
      scheduledDate: tz.TZDateTime.from(fireAt.toUtc(), tz.UTC),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: const NotificationDetails(
        macOS: DarwinNotificationDetails(),
        iOS: DarwinNotificationDetails(),
        android: AndroidNotificationDetails(
          'backup-reminder',
          'Datensicherung',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
    );
  }

  Future<void> cancelBackupReminder() async {
    if (!supportsScheduledNotifications) return;
    await _ensureInitialized();
    await _cancelEvery(_backupReminderId);
  }

  /// Schedules the reminder to go through the household's own details
  /// (#486). One fixed id, so a confirmation replaces the pending one.
  Future<void> scheduleReviewReminder({
    required DateTime fireAt,
    required String title,
    // Read on a locked screen: never a name, and nothing about what is due.
    required String body,
  }) async {
    if (!supportsScheduledNotifications) return;
    await _ensureInitialized();
    await _clearForFixedId(_reviewReminderId);
    await _plugin.zonedSchedule(
      id: _reviewReminderId,
      title: title,
      body: body,
      payload: reviewReminderPayload,
      scheduledDate: tz.TZDateTime.from(fireAt.toUtc(), tz.UTC),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: const NotificationDetails(
        macOS: DarwinNotificationDetails(),
        iOS: DarwinNotificationDetails(),
        android: AndroidNotificationDetails(
          'review-reminder',
          'Durchsicht der eigenen Angaben',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
    );
  }

  Future<void> cancelReviewReminder() async {
    if (!supportsScheduledNotifications) return;
    await _ensureInitialized();
    await _cancelEvery(_reviewReminderId);
  }

  /// Plans [notices] for a running blackout (#444) in place of the ones
  /// pending. One already shown stays: it is still true.
  Future<void> scheduleOutageNotices(List<OutageNotice> notices) async {
    if (!supportsScheduledNotifications) return;
    await _ensureInitialized();
    final pending = await _plugin.pendingNotificationRequests();
    for (final request in pending) {
      if (outageReminderIds.contains(request.id)) {
        await _plugin.cancel(id: request.id);
      }
    }
    for (final notice in notices) {
      await _plugin.zonedSchedule(
        id: notice.id,
        title: notice.title,
        body: notice.body,
        payload: outagePayload,
        scheduledDate: tz.TZDateTime.from(notice.at.toUtc(), tz.UTC),
        // An exact alarm would be a permission of its own.
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        notificationDetails: NotificationDetails(
          macOS: const DarwinNotificationDetails(),
          iOS: const DarwinNotificationDetails(),
          android: notice.ownDevice
              ? const AndroidNotificationDetails(
                  'outage-devices',
                  'Eigene Geräte bei Stromausfall',
                  importance: Importance.high,
                  priority: Priority.high,
                )
              : const AndroidNotificationDetails(
                  'outage',
                  'Stromausfall-Uhr',
                  importance: Importance.defaultImportance,
                  priority: Priority.defaultPriority,
                ),
        ),
      );
    }
  }

  /// Keeps a silent countdown up on Android for as long as the blackout
  /// runs (#444): the first of [countdowns] at once, the later ones when
  /// their turn comes, each taking itself down at its end. Android draws
  /// the countdown itself, so nothing of the app has to be running, and no
  /// permission beyond the notification's is asked for.
  Future<void> showOutageCountdowns(
    List<OutageCountdown> countdowns, {
    required DateTime now,
  }) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    await _ensureInitialized();
    for (final id in _outageCountdownIds) {
      await _plugin.cancel(id: id);
    }
    for (final countdown in countdowns) {
      final ahead = countdown.from.isAfter(now);
      final shownFrom = ahead ? countdown.from : now;
      final details = NotificationDetails(
        android: AndroidNotificationDetails(
          'outage-running',
          'Laufender Stromausfall',
          importance: Importance.low,
          priority: Priority.low,
          ongoing: true,
          autoCancel: false,
          onlyAlertOnce: true,
          // From the fourth notification on Android folds all of an app's
          // into one bundle, unless they name a group. The countdown was
          // number 49 in a pile of storm warnings.
          groupKey: 'outage-running',
          when: countdown.until.millisecondsSinceEpoch,
          usesChronometer: true,
          chronometerCountDown: true,
          timeoutAfter: countdown.until.difference(shownFrom).inMilliseconds,
        ),
      );
      if (ahead) {
        await _plugin.zonedSchedule(
          id: countdown.id,
          title: countdown.title,
          body: countdown.body,
          payload: outagePayload,
          scheduledDate: tz.TZDateTime.from(countdown.from.toUtc(), tz.UTC),
          androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
          notificationDetails: details,
        );
      } else {
        await _plugin.show(
          id: countdown.id,
          title: countdown.title,
          body: countdown.body,
          payload: outagePayload,
          notificationDetails: details,
        );
      }
    }
  }

  /// Takes the blackout's notifications [ids] off, pending or on the
  /// screen; without any, all of them: the power is back (#444).
  Future<void> cancelOutageNotices([Iterable<int>? ids]) async {
    if (!supportsScheduledNotifications) return;
    await _ensureInitialized();
    for (final id
        in ids ??
            [
              ...outageReminderIds,
              if (defaultTargetPlatform == TargetPlatform.android)
                ..._outageCountdownIds,
            ]) {
      await _plugin.cancel(id: id);
    }
  }

  /// Schedules the reminder for the nationwide warning day.
  ///
  /// One fixed id, like the charge check: rescheduling replaces rather
  /// than piles up, and the date is worked out from a rule, so every
  /// launch computes the same instant and writes over its own reminder.
  /// On Windows only because the old one is taken off first (#343).
  Future<void> scheduleWarningDayReminder({
    required DateTime fireAt,
    required String title,
    required String body,
  }) async {
    if (!supportsScheduledNotifications) return;
    await _ensureInitialized();
    await _clearForFixedId(_warningDayId);
    await _plugin.zonedSchedule(
      id: _warningDayId,
      title: title,
      body: body,
      payload: warningDayPayload,
      scheduledDate: tz.TZDateTime.from(fireAt.toUtc(), tz.UTC),
      androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
      notificationDetails: const NotificationDetails(
        macOS: DarwinNotificationDetails(),
        iOS: DarwinNotificationDetails(),
        android: AndroidNotificationDetails(
          'warning-day',
          'Bundesweiter Warntag',
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
      ),
    );
  }

  Future<void> cancelWarningDayReminder() async {
    if (!supportsScheduledNotifications) return;
    await _ensureInitialized();
    await _cancelEvery(_warningDayId);
  }

  /// Every reminder this app has planned, of all nine kinds (#336).
  Future<void> cancelAllReminders() async {
    await cancelReminders();
    await cancelChargeReminder();
    await cancelBackupReminder();
    await cancelReviewReminder();
    await cancelOutageNotices();
    await cancelWarningDayReminder();
  }

  /// Everything this app has planned, and everything of it still on the
  /// screen: a warning names the district it is for (#535). For a household
  /// that is deleted; at any other time a warning stays up until somebody
  /// has seen it.
  Future<void> cancelEverything() async {
    await cancelAllReminders();
    await _ensureInitialized();
    await _plugin.cancelAll();
  }
}
