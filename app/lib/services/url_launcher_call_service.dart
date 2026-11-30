import 'package:url_launcher/url_launcher.dart';

import 'call_service.dart';

/// [CallService] through url_launcher's `tel:` link, which opens Android's
/// dialler with the number filled in. The person presses call there; no
/// CALL_PHONE permission is used.
class UrlLauncherCallService implements CallService {
  const UrlLauncherCallService();

  @override
  Future<CallLaunchResult> openDialer(String phoneNumber) async {
    try {
      final opened = await launchUrl(
        Uri(scheme: 'tel', path: phoneNumber),
        mode: LaunchMode.externalApplication,
      );
      return opened ? CallLaunchResult.dialerOpened : CallLaunchResult.failed;
    } on Exception {
      return CallLaunchResult.failed;
    }
  }
}
