import 'package:riva_psy/core/models/portrait/portrait_test_definitions.dart';
import 'dart:io';

import 'channel_texts.dart';
import 'dart:math';

import 'package:awesome_notifications/awesome_notifications.dart';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:googleapis/gkebackup/v1.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:riva_psy/core/services/notifications/notification_service.dart';
import 'package:riva_psy/core/utils/date_extension.dart';

import '../../../presentation/charts/concrete_pill/concrete_pill_screen.dart';
import '../../../routes/app_routes.dart';
import '../insights/insights_repo.dart';
import '../insights/offline_translations.dart';
import '../workmanager/workmanager_model.dart';
import 'notification_controller.dart';

class AwesomeNotificationService extends NotificationService {
  // If a 'regularity' insight fired for this pill in the last 2 days, the
  // next reminder's body is drawn from a 3-way pool: the standard "Time to
  // take X" text, or one of 2 encouraging nudges (category 8 from the
  // insight template library) — so the nudge shows up sometimes, not every
  // time. Only the very next occurrence gets this — the rest of the course
  // keeps the standard text, since we can't know future insight state when
  // pre-scheduling many days at once. Uses OfflineTranslations rather than
  // easy_localization's `.tr()` because this also runs from the nightly
  // workmanager background isolate (see insight_workmanager.dart), which
  // never builds the EasyLocalization widget tree `.tr()` depends on.
  Future<String?> _regularityNudgeText(String pillName) async {
    if (pillName.isEmpty) return null;
    final insights = await InsightsRepo().getAll();
    final recent = insights.where((i) =>
        i.category == 'regularity' &&
        i.namedArgs['pill'] == pillName &&
        DateTime.now().difference(i.generatedAt).inDays <= 2);
    if (recent.isEmpty) return null;
    final pick = Random().nextInt(3); // 0 = keep the standard reminder text
    if (pick == 0) return null;
    final translations = await OfflineTranslations.load();
    return OfflineTranslations.tr(translations, 'insight_action_prompt_template_$pick', {
      'pill': pillName,
      'days': recent.first.namedArgs['days'] ?? '',
    });
  }

  @override
  Future showNotification(WorkManagerModel workManagerModel, Duration dur,) async {
    final _channelKey =
        workManagerModel.pillName.isNotEmpty ? 'open' : 'scheduled';

    final Map<String, String>? _payload = {
      "name": "RIVA PSY",
      "pill": workManagerModel.pillName ?? '',
      "time":
          '${workManagerModel.hour}:${workManagerModel.minute.timeFormatted()}'
    };
    final nudgeText = await _regularityNudgeText(workManagerModel.pillName);
    final translations = await OfflineTranslations.load();
    final now = DateTime.now();
    int length = now.difference(workManagerModel.end).inDays.abs();
    if(now.isAfter(workManagerModel.end)) length = 0;
    // 'unlimited'-duration pills (see duration_selector.dart) store end as
    // start+100 years as a "no real end" sentinel — fed straight into this
    // one-notification-per-day loop, that meant ~36,500 createNotification()
    // calls in a single burst on every app launch, which was hanging/OOM-
    // killing the app (confirmed via device crash logs: iOS jetsam-killed
    // the process for excessive memory after thousands of rapid-fire
    // 'create'/'not create' debugPrints). Bounded courses (7/14/30 days)
    // never approach this cap; the schedule re-runs on every launch anyway,
    // so an open-ended course still stays reminders-ahead in practice.
    const maxScheduleDays = 60;
    if (length > maxScheduleDays) length = maxScheduleDays;
    for(int i = 0; i < length; i++) {
      final date = DateTime.now().add(workManagerModel.duration).add(Duration(days: i, ));
      if(true) {
        // Random().nextInt(100) gave every notification an id in 0-99.
        // A single course of reminders schedules one notification per day
        // for the whole pill course (the for-loop above) — with 100
        // possible ids and typically dozens of notifications created in
        // one burst here, id collisions were common, and awesome_notifications
        // treats a repeat id as "replace the existing schedule with this
        // one" — so later days in the loop were silently overwriting
        // earlier ones, dropping reminders with no error anywhere.
        // Deterministic hash of what actually identifies this slot (pill +
        // exact date + time) instead — stable, and only collides if the
        // same reminder is scheduled twice, which is the desired behavior.
        final id = (workManagerModel.pillName + date.toIso8601String() + _channelKey).hashCode & 0x7FFFFFFF;
        final create = await AwesomeNotifications().createNotification(
            schedule: NotificationCalendar(
                month: date.month,
                day: date.day,
                hour: date.hour,
                minute: date.minute,
                // Was `repeats: true` on a schedule that already pins a
                // specific calendar day — the outer loop above creates one
                // of these per day of the course, so "repeats" here doesn't
                // mean "daily", it means "re-arm on this exact month+day
                // next year" once fired. Each entry is already meant to
                // fire exactly once; repeats was never doing what it looked
                // like it did.
                repeats: false,
              allowWhileIdle: true
            ),
            content: NotificationContent(
              //simple notification
              id: id,
              channelKey: _channelKey,
              //set configuration wuth key "basic"
              title: 'RIVA PSY',
              // Was just 'Приём' with no pill name — every log entry showed
              // the same generic title/body no matter which medication the
              // reminder was actually for.
              body: OfflineTranslations.toSentenceLines(workManagerModel.pillName != ''
                  ? (i == 0 && nudgeText != null
                      ? nudgeText
                      : OfflineTranslations.tr(translations,
                          'pill_reminder_notification_body',
                          {'pill': workManagerModel.pillName}))
                  : OfflineTranslations.tr(
                      translations, 'general_checkin_notification_body')),
              payload: _payload,
              wakeUpScreen: true,
              category: NotificationCategory.Reminder,
              color: const Color(0xFF2A5C55),
              notificationLayout: NotificationLayout.BigText,
            ),
            actionButtons: workManagerModel.pillName != ''
                ? [
                    NotificationActionButton(
                      key: "open",
                      label: OfflineTranslations.tr(
                          translations, 'notification_action_open'),
                    ),
                  ]
                : null);
        debugPrint(create ? ' create ' : 'not create');

      }
    }
  }

  Future navigator(BuildContext context, Function otherNavigationsFunc) async {
    ReceivedAction? receivedAction = await AwesomeNotifications()
        .getInitialNotificationAction(removeFromActionEvents: false);
    if (receivedAction != null) if (receivedAction!.channelKey == 'open') {
      Navigator.pushNamed(context, AppRoutes.concrete_pill);
      print('OPEN');
    } else
      otherNavigationsFunc();
  }

  void setListeners() {
    AwesomeNotifications().setListeners(
        onActionReceivedMethod: NotificationController.onActionReceivedMethod,
        onNotificationCreatedMethod:
            NotificationController.onNotificationCreatedMethod,
        onNotificationDisplayedMethod:
            NotificationController.onNotificationDisplayedMethod,
        onDismissActionReceivedMethod:
            NotificationController.onDismissActionReceivedMethod);
  }

  /// Call once, early (main.dart, before setListeners()) — registers both
  /// channels this app ever uses ('open' for pill reminders, 'scheduled'
  /// for diary/insight/portrait-unlock notifications) up front.
  ///
  /// Previously there was no app-startup initialize() call at all — the
  /// only place that called AwesomeNotifications().initialize() was here,
  /// but keyed to a *single* channel decided by whatever WorkManagerModel
  /// happened to trigger it, and only reached via WorkManagerService
  /// .initService(), which calls cancelAllSchedules() *before* it. On a
  /// fresh install with no reminders/pills yet, that loop never runs at
  /// all, so cancelAllSchedules() was the first-ever call into an
  /// uninitialized plugin. On iOS specifically, that platform-channel call
  /// never completes (no crash, no error — the awaiting Future just never
  /// resolves), hanging the "Далее" button on the very first onboarding
  /// screen that reaches it. Initializing unconditionally at app start
  /// removes the ordering dependency entirely.
  Future<void> initializeOnce() async {
    // Runs before runApp(EasyLocalization(...)) in main.dart — before the
    // very first Flutter frame — so `.tr()` has no widget tree to resolve
    // against yet, same reasoning as everywhere else in this file. Was
    // loading and JSON-parsing the entire (1000+ line) translations file
    // via OfflineTranslations.load() just for this one short string, adding
    // avoidable latency to the app's slowest-to-improve startup window
    // (confirmed on-device 2026-09-06: a new black/blank flash appeared
    // between the native launch screen and Flutter's first frame right
    // after this was added). A 3-way inline lookup gets the same string
    // without the file read. The language itself still follows the user's
    // actual in-app choice (see OfflineTranslations.load) via the
    // SharedPreferences 'locale' key — that's a single cheap platform-channel
    // read, not the JSON parse that caused the startup delay.
    const channelGroupNameByLanguage = {
      'ru': 'Напоминания',
      'en': 'Reminders',
      'es': 'Recordatorios',
    };
    final prefs = await SharedPreferences.getInstance();
    final savedLocale = prefs.getString('locale');
    final languageCode = (savedLocale?.split(RegExp('[_-]')).first ??
            Platform.localeName.split(RegExp('[_-]')).first)
        .toLowerCase();
    final channelGroupName =
        channelGroupNameByLanguage[languageCode] ?? 'Reminders';
    final channelDescription = await ChannelTexts.description();
    await AwesomeNotifications().initialize(
      'resource://drawable/ic_stat_notify',
      [
        NotificationChannel(
          channelGroupKey: 'reminders',
          channelKey: 'open',
          channelName: 'RIVA PSY',
          channelDescription: channelDescription,
          channelShowBadge: true,
          importance: NotificationImportance.High,
          enableVibration: true,
          defaultColor: const Color(0xFF2A5C55),
        ),
        NotificationChannel(
          channelGroupKey: 'reminders',
          channelKey: 'scheduled',
          channelName: 'RIVA PSY',
          channelDescription: channelDescription,
          channelShowBadge: true,
          importance: NotificationImportance.High,
          enableVibration: true,
          defaultColor: const Color(0xFF2A5C55),
        ),
      ],
      channelGroups: [
        NotificationChannelGroup(
          channelGroupKey: 'reminders',
          channelGroupName: channelGroupName,
        ),
      ],
    );
  }

  Future canselAllSchedules () async {
    await AwesomeNotifications().cancelAllSchedules();
  }

  /// Schedules a one-off local notification for the next 09:00 — used to
  /// tell the user about insights the nightly analysis found while the app
  /// was closed. Reuses the 'scheduled' channel already registered by the
  /// regular reminder flow instead of adding a new channel.
  Future scheduleInsightNotification({required String title, required String body}) async {
    final now = DateTime.now();
    var target = DateTime(now.year, now.month, now.day, 9, 0);
    if (!now.isBefore(target)) target = target.add(const Duration(days: 1));
    final id = ('insight_batch_${target.toIso8601String()}').hashCode & 0x7FFFFFFF;
    await AwesomeNotifications().createNotification(
      schedule: NotificationCalendar(
        year: target.year,
        month: target.month,
        day: target.day,
        hour: target.hour,
        minute: target.minute,
        repeats: false,
        allowWhileIdle: true,
      ),
      content: NotificationContent(
        id: id,
        channelKey: 'scheduled',
        title: title,
        body: body,
        wakeUpScreen: true,
        category: NotificationCategory.Reminder,
        color: const Color(0xFF2A5C55),
        notificationLayout: NotificationLayout.BigText,
      ),
    );
  }

  /// One-off notification for the "Мой портрет" test-unlock gate: fires
  /// [kPortraitUnlockGap] after `anchor`, moved to 9:00 if that is at night. Reuses the already-registered
  /// 'scheduled' channel (see scheduleInsightNotification above) rather than
  /// a dedicated 'portrait' channel — channel registration here is tied to
  /// the pill-reminder workmanager flow (see workmanager_service.dart),
  /// which isn't guaranteed to have run for a user who never set a pill
  /// reminder, so a new channel could silently never register.
  Future schedulePortraitUnlockNotification({required DateTime anchor}) async {
    var target = anchor.add(kPortraitUnlockGap);
    // Never wake anyone: 22:00 to 9:00 waits for the morning.
    if (target.hour >= 22) {
      target = DateTime(target.year, target.month, target.day + 1, 9);
    } else if (target.hour < 9) {
      target = DateTime(target.year, target.month, target.day, 9);
    }
    if (target.isBefore(DateTime.now())) return;
    final id = ('portrait_unlock_${target.toIso8601String()}').hashCode & 0x7FFFFFFF;
    final translations = await OfflineTranslations.load();
    await AwesomeNotifications().createNotification(
      schedule: NotificationCalendar(
        year: target.year,
        month: target.month,
        day: target.day,
        hour: target.hour,
        minute: target.minute,
        repeats: false,
        allowWhileIdle: true,
      ),
      content: NotificationContent(
        id: id,
        channelKey: 'scheduled',
        title: 'RIVA PSY',
        body: OfflineTranslations.tr(
            translations, 'portrait_unlock_notification_body'),
        wakeUpScreen: true,
        category: NotificationCategory.Reminder,
        color: const Color(0xFF2A5C55),
        notificationLayout: NotificationLayout.BigText,
      ),
    );
  }

  /// One-off "day 2" follow-up for the personalized onboarding: tomorrow
  /// 11:00, worded around what the person said was hardest (key
  /// `onb_followup_<concernKey>`, falling back to `onb_followup_generic`).
  /// Reuses the 'scheduled' channel like the other one-off notifications.
  Future scheduleFirstStepFollowUp({required String concernKey}) async {
    final now = DateTime.now();
    final target = DateTime(now.year, now.month, now.day, 11, 0).add(const Duration(days: 1));
    final translations = await OfflineTranslations.load();
    final bodyKey = translations.containsKey('onb_followup_$concernKey')
        ? 'onb_followup_$concernKey'
        : 'onb_followup_generic';
    await AwesomeNotifications().createNotification(
      schedule: NotificationCalendar(
        year: target.year,
        month: target.month,
        day: target.day,
        hour: target.hour,
        minute: target.minute,
        repeats: false,
        allowWhileIdle: true,
      ),
      content: NotificationContent(
        id: 'onb_followup_day2'.hashCode & 0x7FFFFFFF,
        channelKey: 'scheduled',
        title: 'RIVA PSY',
        body: OfflineTranslations.tr(translations, bodyKey),
        wakeUpScreen: true,
        category: NotificationCategory.Reminder,
        color: const Color(0xFF2A5C55),
        notificationLayout: NotificationLayout.BigText,
      ),
    );
  }

  /// A one-off notification at [at] with already-final text (course content
  /// such as the night-thoughts "box" in the morning). Reuses the 'scheduled'
  /// channel. [id] is stable so a new schedule replaces the old one.
  Future<bool> scheduleOneOff({
    required String idKey,
    required DateTime at,
    required String title,
    required String body,
    bool askPermission = true,
  }) async {
    if (at.isBefore(DateTime.now())) return false;
    final notifications = AwesomeNotifications();
    if (!await notifications.isNotificationAllowed()) {
      if (!askPermission || !await notifications.requestPermissionToSendNotifications()) return false;
    }
    final id = idKey.hashCode & 0x7FFFFFFF;
    await notifications.cancel(id);
    await notifications.createNotification(
      schedule: NotificationCalendar(
        year: at.year,
        month: at.month,
        day: at.day,
        hour: at.hour,
        minute: at.minute,
        second: at.second,
        repeats: false,
        allowWhileIdle: true,
      ),
      content: NotificationContent(
        id: id,
        channelKey: 'scheduled',
        title: title,
        body: body,
        wakeUpScreen: true,
        category: NotificationCategory.Reminder,
        color: const Color(0xFF2A5C55),
        notificationLayout: NotificationLayout.BigText,
      ),
    );
    return true;
  }

  /// A reminder that repeats every day at [hour]:[minute], with final text.
  /// [idKey] is stable, so scheduling again replaces it. Asks for the phone's
  /// permission only when [askPermission] and it is not granted yet; returns
  /// false when notifications are not allowed.
  Future<bool> scheduleDaily({
    required String idKey,
    required int hour,
    required int minute,
    required String title,
    required String body,
    bool askPermission = true,
  }) async {
    final notifications = AwesomeNotifications();
    if (!await notifications.isNotificationAllowed()) {
      if (!askPermission || !await notifications.requestPermissionToSendNotifications()) return false;
    }
    final id = idKey.hashCode & 0x7FFFFFFF;
    await notifications.cancel(id);
    await notifications.createNotification(
      schedule: NotificationCalendar(
        hour: hour,
        minute: minute,
        second: 0,
        millisecond: 0,
        repeats: true,
        allowWhileIdle: true,
      ),
      content: NotificationContent(
        id: id,
        channelKey: 'scheduled',
        title: title,
        body: body,
        wakeUpScreen: false,
        category: NotificationCategory.Reminder,
        color: const Color(0xFF2A5C55),
        notificationLayout: NotificationLayout.BigText,
      ),
    );
    return true;
  }

  Future<void> cancelOneOff(String idKey) =>
      AwesomeNotifications().cancel(idKey.hashCode & 0x7FFFFFFF);
}
