import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/api/dio_consumer.dart';
import '../../../../core/api/endpoints.dart';
import '../../../../core/di/service_locator.dart';
import '../../../../core/extensions/app_localizations_x.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/domain/usecases/get_current_user_usecase.dart';

abstract final class InviteFriendsShare {
  static const String _appDownloadUrl = 'https://bs6a.com/register';

  static Future<void> show(BuildContext context, {String? referralCode}) async {
    final l10n = AppLocalizations.of(context);
    if (l10n == null) return;

    // N1: the text the admin wrote on the website (code, sign-up link and reward filled in).
    final serverMessage = await _serverMessage(l10n.isArabic);
    if (!context.mounted) return;
    if (serverMessage != null) {
      await _share(context, l10n, serverMessage);
      return;
    }

    var code = referralCode?.trim().toUpperCase() ?? '';
    if (code.isEmpty) {
      try {
        final user = await sl<GetCurrentUserUseCase>()();
        code = user.referralCode?.trim().toUpperCase() ?? '';
      } catch (_) {}
    }
    if (!context.mounted) return;

    if (code.isEmpty) {
      _showMessage(
        context,
        l10n.pick(
          ar: 'تعذر تحميل رمز الدعوة. حاول مرة أخرى.',
          en: 'Could not load your invite code. Please try again.',
        ),
      );
      return;
    }

    final message = l10n.pick(
      ar: '🍕 مرحباً! استخدم رمز الدعوة الخاص بي ($code) عند التسجيل في تطبيق بَسطة واحصل على خصم ${l10n.formatPrice(5, 0)} على طلبك القادم!\n\nرابط التسجيل: $_appDownloadUrl?ref=$code',
      en: '🍕 Hello! Use my invite code ($code) when registering on Basta and get a JOD 5 discount on your next order!\n\nRegistration link: $_appDownloadUrl?ref=$code',
    );
    await _share(context, l10n, message);
  }

  /// The invite text from the server, or null (offline, old server): then the built-in text is used.
  static Future<String?> _serverMessage(bool isArabic) async {
    try {
      final response = await sl<DioConsumer>().get(Endpoints.inviteMessage);
      final data = response.data is Map ? response.data['data'] : null;
      final message = data is Map ? data['message'] : null;
      if (message is! Map) return null;
      final text = (isArabic ? message['ar'] : message['en']) ?? message['ar'];
      final value = text?.toString().trim() ?? '';
      return value.isEmpty ? null : value;
    } catch (_) {
      return null;
    }
  }

  static Future<void> _share(
    BuildContext context,
    AppLocalizations l10n,
    String message,
  ) async {
    final renderObject = context.findRenderObject();
    final sharePositionOrigin =
        renderObject is RenderBox && renderObject.hasSize
        ? renderObject.localToGlobal(Offset.zero) & renderObject.size
        : const Rect.fromLTWH(0, 0, 1, 1);

    try {
      await Share.share(
        message,
        subject: l10n.pick(
          ar: 'دعوة للانضمام إلى تطبيق بَسطة 🍝',
          en: 'Join Basta with my invite 🍝',
        ),
        sharePositionOrigin: sharePositionOrigin,
      );
    } catch (_) {
      if (!context.mounted) return;
      _showMessage(
        context,
        l10n.pick(
          ar: 'تعذرت مشاركة الدعوة. حاول مرة أخرى.',
          en: 'Could not open sharing. Please try again.',
        ),
      );
    }
  }

  static void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}
