import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import '../models/user_role.dart';
import '../providers/session_state.dart';
import '../routes/app_route_names.dart';

/// "Back to dashboard" after a service said the traveller is no longer
/// linked: C06 then reloads the caretaker's links instead of showing the
/// traveller it loaded before.
void backToDashboardAfterLinkLost(BuildContext context) {
  context.read<SessionState>().travellerAccessLost();
  context.go(AppRoutePaths.home(UserRole.caretaker));
}
