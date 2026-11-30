import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../models/user_role.dart';
import '../providers/session_state.dart';
import 'app_route_names.dart';

/// What the HELP button does when a screen does not set its own action:
/// a signed-in traveller gets H02 and can send a help request (3H.1); a
/// caretaker gets caretaker guidance; before sign-in everyone gets general
/// guidance with no account data and nothing sent (3I.2A, FD44).
class HelpLauncher {
  const HelpLauncher(this._session);

  final SessionState _session;

  VoidCallback? actionFor(BuildContext context) => switch (_session.role) {
    UserRole.traveller => () => context.push(AppRoutePaths.travellerHelp),
    UserRole.caretaker => () => context.push(AppRoutePaths.caretakerHelp),
    null => () => context.push(_signedOutHelp(context)),
  };

  /// On an account screen (`/auth/<role>/…`) the help screen can lead back
  /// to that role's sign-in and password recovery.
  static String _signedOutHelp(BuildContext context) {
    final path = GoRouter.of(context)
        .routerDelegate
        .currentConfiguration
        .uri
        .path;
    for (final role in UserRole.values) {
      if (path.startsWith('/auth/${role.name}/')) {
        return AppRoutePaths.generalHelpFor(role);
      }
    }
    return AppRoutePaths.generalHelp;
  }
}
