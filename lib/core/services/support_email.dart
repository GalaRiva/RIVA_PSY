import 'package:easy_localization/easy_localization.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

const String supportEmail = 'support@rivapsy.com';

/// The in-app feedback forms store messages on the server, which only accepts
/// them from a signed-in person. Without an account the same text is handed to
/// the person's own mail app instead.
bool get feedbackGoesByEmail => FirebaseAuth.instance.currentUser == null;

Uri supportMailUri(String subject, String body) => Uri(
      scheme: 'mailto',
      path: supportEmail,
      // Built by hand: Uri's queryParameters would turn spaces into "+".
      query: 'subject=${Uri.encodeComponent(subject)}'
          '&body=${Uri.encodeComponent(body)}',
    );

Future<void> sendSupportByEmail(
    BuildContext context, String subject, String body) async {
  var opened = false;
  try {
    opened = await launchUrl(supportMailUri(subject, body));
  } catch (_) {}
  if (opened || !context.mounted) return;
  // No mail app set up: show the address so it can be used elsewhere.
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    content: Text('support_mail_unavailable'
        .tr(namedArgs: {'email': supportEmail})),
    duration: const Duration(seconds: 8),
  ));
}
