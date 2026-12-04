import 'package:flutter/foundation.dart';

/// Whether this platform can hold a notification until a date.
///
/// Every platform can show one *now* — that is how warnings are
/// announced, and it works everywhere. Scheduling one for next Tuesday is
/// another matter: the freedesktop notification specification has no
/// notion of a notification that arrives later, so the Linux plugin
/// implements neither `zonedSchedule` nor `pendingNotificationRequests`
/// and throws when either is called.
///
/// Expiry reminders therefore do not exist on Linux, and the settings
/// screen says so instead of offering a switch that does nothing.
bool get supportsScheduledNotifications =>
    !kIsWeb && supportsScheduledNotificationsOn(defaultTargetPlatform);

/// Split out so the mapping can be tested; the platform itself cannot be.
bool supportsScheduledNotificationsOn(TargetPlatform platform) =>
    switch (platform) {
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.macOS ||
      TargetPlatform.windows => true,
      TargetPlatform.linux || TargetPlatform.fuchsia => false,
    };

/// Whether the reminders this platform lists as pending still say what
/// they are (#343).
///
/// The app tells its planned reminders apart by their payload
/// (`expiry:…`, `refill:…`), because their ids are hashes that come out
/// differently in every run. Windows keeps a scheduled toast under its
/// id alone, and the plugin lists it with neither payload, title nor
/// body: there nothing says which kind a pending reminder is.
bool get pendingNotificationsKeepPayload =>
    kIsWeb || pendingNotificationsKeepPayloadOn(defaultTargetPlatform);

/// Split out so the mapping can be tested; the platform itself cannot be.
bool pendingNotificationsKeepPayloadOn(TargetPlatform platform) =>
    switch (platform) {
      TargetPlatform.windows => false,
      // Linux schedules nothing to list (see above).
      TargetPlatform.android ||
      TargetPlatform.iOS ||
      TargetPlatform.macOS ||
      TargetPlatform.linux ||
      TargetPlatform.fuchsia => true,
    };

/// Whether scheduling under an id that is already pending replaces the
/// pending one (#343).
///
/// Android, iOS and macOS replace it. Windows puts a second toast beside
/// the first -- `AddToSchedule` keeps both, measured on a Windows machine
/// on 2026-12-04 -- and the plugin's cancel removes one per call. A
/// reminder with a fixed id, scheduled again at every start, would come
/// once for every start.
bool get schedulingReplacesSameId =>
    kIsWeb || schedulingReplacesSameIdOn(defaultTargetPlatform);

/// Split out so the mapping can be tested; the platform itself cannot be.
bool schedulingReplacesSameIdOn(TargetPlatform platform) => switch (platform) {
  TargetPlatform.windows => false,
  TargetPlatform.android ||
  TargetPlatform.iOS ||
  TargetPlatform.macOS ||
  TargetPlatform.linux ||
  TargetPlatform.fuchsia => true,
};
