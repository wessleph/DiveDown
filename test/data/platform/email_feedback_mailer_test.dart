import 'package:divedown/data/platform/email_feedback_mailer.dart';
import 'package:divedown/domain/feedback/feedback_mail.dart';
import 'package:flutter/services.dart';
import 'package:flutter_email_sender/flutter_email_sender.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const mail = FeedbackMail(subject: 'DiveDown: Fehler', body: 'Text');

  test('returns opened and forwards fields when send succeeds', () async {
    Email? sent;
    final mailer = EmailSenderFeedbackMailer(
      send: (email) async => sent = email,
    );

    expect(await mailer.compose(mail), MailResult.opened);
    expect(sent?.recipients, [feedbackAddress]);
    expect(sent?.subject, 'DiveDown: Fehler');
    expect(sent?.body, 'Text');
  });

  test('maps FlutterEmailSenderException to noMailApp', () async {
    final mailer = EmailSenderFeedbackMailer(
      send: (_) async =>
          throw const FlutterEmailSenderNotAvailableException('not available'),
    );
    expect(await mailer.compose(mail), MailResult.noMailApp);
  });

  test('maps PlatformException to noMailApp', () async {
    final mailer = EmailSenderFeedbackMailer(
      send: (_) async => throw PlatformException(code: 'not_available'),
    );
    expect(await mailer.compose(mail), MailResult.noMailApp);
  });

  test('maps MissingPluginException to noMailApp', () async {
    final mailer = EmailSenderFeedbackMailer(
      send: (_) async => throw MissingPluginException(),
    );
    expect(await mailer.compose(mail), MailResult.noMailApp);
  });
}
