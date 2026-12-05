import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:go_router/go_router.dart';

import '../models/auth_flow_data.dart';
import '../services/account_link_service.dart';
import '../screens/caretaker/enter_code/enter_code_screen.dart';
import '../screens/caretaker/link_sent/link_sent_screen.dart';
import '../screens/traveller/link_approve/link_approve_screen.dart';
import '../screens/traveller/link_code/link_code_screen.dart';
import '../screens/traveller/link_result/link_result_screen.dart';
import '../screens/traveller/share_consent/share_consent_screen.dart';
import '../models/place_flow_data.dart';
import '../models/saved_place.dart';
import '../screens/caretaker/alert_detail/alert_detail_screen.dart';
import '../screens/caretaker/alert_seen/alert_seen_screen.dart';
import '../screens/caretaker/alerts/alerts_screen.dart';
import '../screens/caretaker/journey_history/journey_history_screen.dart';
import '../screens/caretaker/journey_progress/journey_progress_screen.dart';
import '../screens/caretaker/journey_trip/journey_trip_screen.dart';
import '../screens/caretaker/add_place/add_place_screen.dart';
import '../screens/caretaker/check_place/check_place_screen.dart';
import '../screens/caretaker/close_request/close_request_screen.dart';
import '../screens/caretaker/edit_place/edit_place_screen.dart';
import '../screens/caretaker/place_changed/place_changed_screen.dart';
import '../screens/caretaker/place_request_detail/place_request_detail_screen.dart';
import '../screens/caretaker/place_requests/place_requests_screen.dart';
import '../screens/caretaker/place_saved/place_saved_screen.dart';
import '../screens/caretaker/remove_place/remove_place_screen.dart';
import '../screens/caretaker/request_closed/request_closed_screen.dart';
import '../screens/caretaker/saved_places/saved_places_screen.dart';
import '../models/user_role.dart';
import '../providers/session_state.dart';
import '../services/place_request_service.dart';
import '../screens/caretaker/dashboard/caretaker_dashboard_screen.dart';
import '../screens/caretaker/profile/caretaker_profile_screen.dart';
import '../screens/caretaker/tools/caretaker_tools_screen.dart';
import '../screens/authentication/forgot_password/forgot_password_screen.dart';
import '../screens/authentication/new_password/new_password_screen.dart';
import '../screens/authentication/password_changed/password_changed_screen.dart';
import '../screens/authentication/register/register_screen.dart';
import '../screens/authentication/register_review/register_review_screen.dart';
import '../screens/authentication/registered/registered_screen.dart';
import '../screens/authentication/reset_code/reset_code_screen.dart';
import '../screens/authentication/sign_in/sign_in_screen.dart';
import '../screens/authentication/sign_in_failed/sign_in_failed_screen.dart';
import '../screens/common/call/call_screen.dart';
import '../screens/common/component_gallery/component_gallery_screen.dart';
import '../screens/common/connected_account/connected_account_screen.dart';
import '../screens/common/unlink_confirm/unlink_confirm_screen.dart';
import '../screens/common/unlinked/unlinked_screen.dart';
import '../screens/common/foundation_screen.dart';
import '../screens/common/navigation_verification_screen.dart';
import '../screens/caretaker/settings/caretaker_settings_screen.dart';
import '../screens/caretaker/sms_settings/sms_settings_screen.dart';
import '../screens/caretaker/help/caretaker_help_screen.dart';
import '../screens/common/general_help/general_help_screen.dart';
import '../screens/common/settings_language/settings_language_screen.dart';
import '../screens/common/sign_out/sign_out_screen.dart';
import '../screens/common/text_size/text_size_screen.dart';
import '../screens/traveller/settings/traveller_settings_screen.dart';
import '../screens/traveller/sharing_settings/sharing_settings_screen.dart';
import '../screens/traveller/trusted_caretakers/trusted_caretakers_screen.dart';
import '../screens/common/page_not_found/page_not_found_screen.dart';
import '../screens/onboarding/role_choice/role_choice_screen.dart';
import '../screens/onboarding/welcome/welcome_screen.dart';
import '../providers/journey_state.dart';
import '../screens/traveller/assist/assist_screen.dart';
import '../screens/traveller/call_choice/call_choice_screen.dart';
import '../screens/traveller/help/help_screen.dart';
import '../screens/traveller/help_sent/help_sent_screen.dart';
import '../screens/traveller/journey_end/journey_end_screen.dart';
import '../screens/traveller/journey_sharing/journey_sharing_screen.dart';
import '../screens/traveller/journey_step/journey_step_screen.dart';
import '../screens/traveller/practice_intro/practice_intro_screen.dart';
import '../screens/traveller/route_choice/route_choice_screen.dart';
import '../screens/traveller/route_overview/route_overview_screen.dart';
import '../screens/traveller/home/traveller_home_screen.dart';
import '../screens/traveller/place_group/place_group_screen.dart';
import '../screens/traveller/new_place/new_place_screen.dart';
import '../screens/traveller/place_request/place_request_screen.dart';
import '../screens/traveller/profile/traveller_profile_screen.dart';
import '../screens/traveller/place_request_sent/place_request_sent_screen.dart';
import '../screens/traveller/trip_detail/trip_detail_screen.dart';
import '../screens/traveller/trip_history/trip_history_screen.dart';
import 'app_route_names.dart';

abstract final class AppRouter {
  /// [initialLocation] lets tests open a screen directly; the app starts at
  /// [AppRoutePaths.root], which leads to Welcome.
  static GoRouter createRouter({
    required SessionState session,
    String initialLocation = AppRoutePaths.root,
    List<NavigatorObserver> observers = const [],
  }) => GoRouter(
    initialLocation: initialLocation,
    observers: observers,
    refreshListenable: session.authChanges,
    redirect: (context, state) => _guard(session, state.uri.path),
    routes: [
      GoRoute(
        path: AppRoutePaths.root,
        // Always redirected by [_guard]; never shown.
        builder: (context, state) => const SizedBox.shrink(),
      ),
      GoRoute(
        path: AppRoutePaths.welcome,
        name: AppRouteNames.welcome,
        builder: (context, state) => const WelcomeScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.roleChoice,
        name: AppRouteNames.roleChoice,
        builder: (context, state) => const RoleChoiceScreen(),
      ),
      for (final step in AuthStep.values) _authRoute(step),
      GoRoute(
        path: AppRoutePaths.generalHelp,
        builder: (context, state) => GeneralHelpScreen(
          role: UserRole.values
              .where((r) => r.name == state.uri.queryParameters['role'])
              .firstOrNull,
        ),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerHelp,
        builder: (context, state) => const CaretakerHelpScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.home(UserRole.traveller),
        builder: (context, state) => const TravellerHomeScreen(),
      ),
      GoRoute(
        path: '/traveller/place-groups/:kind',
        redirect: (context, state) =>
            PlaceKind.values.any(
              (kind) => kind.name == state.pathParameters['kind'],
            )
            ? null
            : AppRoutePaths.home(UserRole.traveller),
        builder: (context, state) => PlaceGroupScreen(
          kind: PlaceKind.values.firstWhere(
            (kind) => kind.name == state.pathParameters['kind'],
          ),
        ),
      ),
      GoRoute(
        path: '/traveller/places/:placeId',
        builder: (context, state) =>
            RouteChoiceScreen(placeId: state.pathParameters['placeId']!),
      ),
      GoRoute(
        path: '/traveller/places/:placeId/routes/:routeId',
        builder: (context, state) => RouteOverviewScreen(
          placeId: state.pathParameters['placeId']!,
          routeId: state.pathParameters['routeId']!,
        ),
      ),
      GoRoute(
        path: AppRoutePaths.travellerJourney,
        builder: (context, state) => const JourneyStepScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.travellerJourneyEnd,
        builder: (context, state) => JourneyEndScreen(
          next: state.extra is EndTripNext
              ? state.extra! as EndTripNext
              : EndTripNext.ended,
        ),
      ),
      GoRoute(
        path: AppRoutePaths.travellerJourneySharing,
        builder: (context, state) => const JourneySharingScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.travellerCall,
        builder: (context, state) => const CallChoiceScreen(),
      ),
      GoRoute(
        path: '/traveller/call/:caretakerId',
        builder: (context, state) => CallScreen(
          role: UserRole.traveller,
          otherId: state.pathParameters['caretakerId']!,
        ),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerCall,
        redirect: (context, state) => _needsTraveller(session),
        builder: (context, state) => CallScreen(
          role: UserRole.caretaker,
          otherId: session.selectedTraveller!.id,
          alertId: state.uri.queryParameters['alert'],
        ),
      ),
      GoRoute(
        path: AppRoutePaths.travellerHelp,
        builder: (context, state) => const HelpScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.travellerHelpSent,
        // Only after a send (true marks practice).
        redirect: (context, state) =>
            state.extra is bool ? null : AppRoutePaths.travellerHelp,
        builder: (context, state) =>
            HelpSentScreen(practice: state.extra! as bool),
      ),
      GoRoute(
        path: '/traveller/help/:kind',
        redirect: (context, state) =>
            _feature(state, AssistKind.values, 'kind') == null
            ? AppRoutePaths.travellerHelp
            : null,
        builder: (context, state) =>
            AssistScreen(kind: _feature(state, AssistKind.values, 'kind')!),
      ),
      GoRoute(
        path: AppRoutePaths.travellerPractice,
        builder: (context, state) => const PracticeIntroScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.travellerNewPlace,
        builder: (context, state) => const NewPlaceScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.travellerPlaceRequest,
        builder: (context, state) => const PlaceRequestScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.travellerPlaceRequestSent,
        // Only with the service's confirmation; otherwise back to N02.
        redirect: (context, state) => state.extra is PlaceRequestSent
            ? null
            : AppRoutePaths.travellerPlaceRequest,
        builder: (context, state) =>
            PlaceRequestSentScreen(result: state.extra! as PlaceRequestSent),
      ),
      GoRoute(
        path: AppRoutePaths.travellerProfile,
        builder: (context, state) => const TravellerProfileScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.travellerTrips,
        builder: (context, state) => const TripHistoryScreen(),
      ),
      GoRoute(
        path: '/traveller/trips/:tripId',
        builder: (context, state) =>
            TripDetailScreen(tripId: state.pathParameters['tripId']!),
      ),
      // Linking (3F): the traveller's code, request answers and results.
      GoRoute(
        path: AppRoutePaths.travellerLink,
        builder: (context, state) => const LinkCodeScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.travellerLinked,
        redirect: (context, state) =>
            state.extra is LinkApproved ? null : AppRoutePaths.travellerProfile,
        builder: (context, state) =>
            LinkResultScreen.linked(result: state.extra! as LinkApproved),
      ),
      GoRoute(
        path: AppRoutePaths.travellerLinkDeclined,
        redirect: (context, state) =>
            state.extra is LinkDeclined ? null : AppRoutePaths.travellerProfile,
        builder: (context, state) =>
            LinkResultScreen.declined(result: state.extra! as LinkDeclined),
      ),
      GoRoute(
        path: '/traveller/link/requests/:linkId',
        builder: (context, state) =>
            LinkApproveScreen(linkId: state.pathParameters['linkId']!),
      ),
      GoRoute(
        path: '/traveller/link/requests/:linkId/share',
        builder: (context, state) =>
            ShareConsentScreen(linkId: state.pathParameters['linkId']!),
      ),
      // Connected accounts and unlinking (3F.2), the same for both roles.
      for (final role in UserRole.values) ...[
        GoRoute(
          path: AppRoutePaths.unlinked(role),
          redirect: (context, state) =>
              state.extra is String ? null : AppRoutePaths.profile(role),
          builder: (context, state) =>
              UnlinkedScreen(role: role, name: state.extra! as String),
        ),
        GoRoute(
          path: role == UserRole.traveller
              ? '/traveller/caretakers/:otherId'
              : '/caretaker/travellers/:otherId',
          builder: (context, state) => ConnectedAccountScreen(
            role: role,
            otherId: state.pathParameters['otherId']!,
          ),
        ),
        GoRoute(
          path: role == UserRole.traveller
              ? '/traveller/caretakers/:otherId/unlink'
              : '/caretaker/travellers/:otherId/unlink',
          builder: (context, state) => UnlinkConfirmScreen(
            role: role,
            otherId: state.pathParameters['otherId']!,
          ),
        ),
      ],
      // Settings (3H.3): the menus differ by role; language, text size and
      // the sign-out confirmation are shared.
      GoRoute(
        path: AppRoutePaths.settings(UserRole.traveller),
        builder: (context, state) => const TravellerSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.travellerSharingSettings,
        builder: (context, state) => const SharingSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.travellerCaretakers,
        builder: (context, state) => const TrustedCaretakersScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.settings(UserRole.caretaker),
        builder: (context, state) => const CaretakerSettingsScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerSms,
        builder: (context, state) => const SmsSettingsScreen(),
      ),
      for (final role in UserRole.values) ...[
        GoRoute(
          path: AppRoutePaths.settingsLanguage(role),
          builder: (context, state) => SettingsLanguageScreen(role: role),
        ),
        GoRoute(
          path: AppRoutePaths.settingsTextSize(role),
          builder: (context, state) => TextSizeScreen(role: role),
        ),
        GoRoute(
          path: AppRoutePaths.signOut(role),
          builder: (context, state) => SignOutScreen(role: role),
        ),
      ],
      GoRoute(
        path: AppRoutePaths.home(UserRole.caretaker),
        builder: (context, state) => const CaretakerDashboardScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerProfile,
        builder: (context, state) => const CaretakerProfileScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerTools,
        // Tools are for one chosen, linked traveller; C06 chooses first.
        redirect: (context, state) => _needsTraveller(session),
        builder: (context, state) => const CaretakerToolsScreen(),
      ),
      // Saved places act on the chosen traveller only (3E.2); without one,
      // C06 chooses first. Result screens need the service's confirmation.
      GoRoute(
        path: AppRoutePaths.caretakerPlaces,
        redirect: (context, state) => _needsTraveller(session),
        builder: (context, state) => const SavedPlacesScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerNewPlace,
        redirect: (context, state) => _needsTraveller(session),
        builder: (context, state) =>
            AddPlaceScreen(requestId: state.uri.queryParameters['request']),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerCheckPlace,
        redirect: (context, state) =>
            _needsTraveller(session) ??
            (state.extra is NewPlaceCheck
                ? null
                : AppRoutePaths.caretakerNewPlace),
        builder: (context, state) =>
            CheckPlaceScreen(check: state.extra! as NewPlaceCheck),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerPlaceSaved,
        redirect: (context, state) => state.extra is PlaceSavedOutcome
            ? null
            : AppRoutePaths.caretakerPlaces,
        builder: (context, state) =>
            PlaceSavedScreen(outcome: state.extra! as PlaceSavedOutcome),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerPlaceUpdated,
        redirect: (context, state) => state.extra is PlaceChangeOutcome
            ? null
            : AppRoutePaths.caretakerPlaces,
        builder: (context, state) => PlaceChangedScreen.updated(
          outcome: state.extra! as PlaceChangeOutcome,
        ),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerPlaceRemoved,
        redirect: (context, state) => state.extra is PlaceChangeOutcome
            ? null
            : AppRoutePaths.caretakerPlaces,
        builder: (context, state) => PlaceChangedScreen.removed(
          outcome: state.extra! as PlaceChangeOutcome,
        ),
      ),
      GoRoute(
        path: '/caretaker/places/:placeId',
        redirect: (context, state) => _needsTraveller(session),
        builder: (context, state) =>
            EditPlaceScreen(placeId: state.pathParameters['placeId']!),
      ),
      GoRoute(
        path: '/caretaker/places/:placeId/remove',
        redirect: (context, state) =>
            _needsTraveller(session) ??
            (state.extra is SavedPlace
                ? null
                : AppRoutePaths.caretakerEditPlace(
                    state.pathParameters['placeId']!,
                  )),
        builder: (context, state) =>
            RemovePlaceScreen(place: state.extra! as SavedPlace),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerRequests,
        builder: (context, state) => const PlaceRequestsScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerRequestClosed,
        redirect: (context, state) => state.extra is RequestClosedOutcome
            ? null
            : AppRoutePaths.caretakerRequests,
        builder: (context, state) =>
            RequestClosedScreen(outcome: state.extra! as RequestClosedOutcome),
      ),
      GoRoute(
        path: '/caretaker/requests/:requestId',
        builder: (context, state) => PlaceRequestDetailScreen(
          requestId: state.pathParameters['requestId']!,
        ),
      ),
      GoRoute(
        path: '/caretaker/requests/:requestId/close',
        redirect: (context, state) => state.extra is RequestToClose
            ? null
            : AppRoutePaths.caretakerRequest(
                state.pathParameters['requestId']!,
              ),
        builder: (context, state) =>
            CloseRequestScreen(target: state.extra! as RequestToClose),
      ),
      // Journey, alerts and history are about the chosen traveller (3E.3).
      GoRoute(
        path: AppRoutePaths.caretakerJourney,
        redirect: (context, state) => _needsTraveller(session),
        builder: (context, state) => const JourneyProgressScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerAlerts,
        redirect: (context, state) => _needsTraveller(session),
        builder: (context, state) => const AlertsScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerAlertSeen,
        redirect: (context, state) => state.extra is AlertSeenOutcome
            ? null
            : AppRoutePaths.caretakerAlerts,
        builder: (context, state) =>
            AlertSeenScreen(outcome: state.extra! as AlertSeenOutcome),
      ),
      GoRoute(
        path: '/caretaker/alerts/:alertId',
        redirect: (context, state) => _needsTraveller(session),
        builder: (context, state) =>
            AlertDetailScreen(alertId: state.pathParameters['alertId']!),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerHistory,
        redirect: (context, state) => _needsTraveller(session),
        builder: (context, state) => const JourneyHistoryScreen(),
      ),
      GoRoute(
        path: '/caretaker/history/:tripId',
        redirect: (context, state) => _needsTraveller(session),
        builder: (context, state) =>
            JourneyTripScreen(tripId: state.pathParameters['tripId']!),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerLink,
        builder: (context, state) => const EnterCodeScreen(),
      ),
      GoRoute(
        path: AppRoutePaths.caretakerLinkSent,
        redirect: (context, state) =>
            state.extra is LinkRequestSent ? null : AppRoutePaths.caretakerLink,
        builder: (context, state) =>
            LinkSentScreen(result: state.extra! as LinkRequestSent),
      ),
      // Debug-only tools: the component gallery (FD19) and the Phase 1C
      // verification views. None is registered in release builds.
      if (kDebugMode) ...[
        GoRoute(
          path: AppRoutePaths.componentGallery,
          name: AppRouteNames.componentGallery,
          builder: (context, state) => const ComponentGalleryScreen(),
        ),
        GoRoute(
          path: AppRoutePaths.foundation,
          name: AppRouteNames.foundation,
          builder: (context, state) => const FoundationScreen(),
        ),
        GoRoute(
          path: AppRoutePaths.navigationCheck,
          name: AppRouteNames.navigationCheck,
          builder: (context, state) => const NavigationVerificationScreen(),
        ),
      ],
    ],
    errorBuilder: (context, state) => const PageNotFoundScreen(),
  );

  /// App-wide rules: the entry point, role-specific homes, and keeping a
  /// signed-in person out of the account screens.
  static String? _guard(SessionState session, String path) {
    final role = session.role;
    if (path == AppRoutePaths.root) {
      return role == null ? AppRoutePaths.welcome : AppRoutePaths.home(role);
    }
    // Everything under /traveller/ or /caretaker/ belongs to that role.
    for (final area in UserRole.values) {
      if (path.startsWith('/${area.name}/') && role != area) {
        return AppRoutePaths.auth(area, AuthStep.signIn);
      }
    }
    final isAccountScreen =
        path == AppRoutePaths.welcome ||
        path == AppRoutePaths.roleChoice ||
        path.startsWith('/auth/');
    if (role != null && isAccountScreen) return AppRoutePaths.home(role);
    return null;
  }

  /// Caretaker screens about one traveller need a chosen traveller.
  static String? _needsTraveller(SessionState session) =>
      session.selectedTraveller == null
      ? AppRoutePaths.home(UserRole.caretaker)
      : null;

  static T? _feature<T extends FeatureSegment>(
    GoRouterState state,
    List<T> values, [
    String parameter = 'feature',
  ]) {
    final segment = state.pathParameters[parameter];
    for (final feature in values) {
      if (feature.segment == segment) return feature;
    }
    return null;
  }

  static UserRole? _role(GoRouterState state) {
    final name = state.pathParameters['role'];
    for (final role in UserRole.values) {
      if (role.name == name) return role;
    }
    return null;
  }

  /// Steps that only make sense with data from the previous step; opened
  /// without it (for example after the app restarts), they go back to the
  /// start of their flow.
  static AuthStep? _restartFor(AuthStep step, Object? extra) => switch (step) {
    AuthStep.registerReview when extra is! RegistrationDraft =>
      AuthStep.register,
    AuthStep.signInFailed ||
    AuthStep.registered ||
    AuthStep.passwordChanged when extra is! AuthFlowOutcome => AuthStep.signIn,
    AuthStep.resetCode || AuthStep.newPassword
        when extra is! PasswordResetProgress =>
      AuthStep.forgotPassword,
    _ => null,
  };

  static GoRoute _authRoute(AuthStep step) => GoRoute(
    path: '/auth/:role/${step.segment}',
    redirect: (context, state) {
      final role = _role(state);
      if (role == null) return AppRoutePaths.roleChoice;
      final restart = _restartFor(step, state.extra);
      return restart == null ? null : AppRoutePaths.auth(role, restart);
    },
    builder: (context, state) => _authScreen(step, _role(state)!, state.extra),
  );

  static Widget _authScreen(AuthStep step, UserRole role, Object? extra) =>
      switch (step) {
        AuthStep.signIn => SignInScreen(role: role),
        AuthStep.signInFailed => SignInFailedScreen(role: role),
        AuthStep.register => RegisterScreen(role: role),
        AuthStep.registerReview => RegisterReviewScreen(
          draft: extra! as RegistrationDraft,
        ),
        AuthStep.registered => RegisteredScreen(role: role),
        AuthStep.forgotPassword => ForgotPasswordScreen(role: role),
        AuthStep.resetCode => ResetCodeScreen(
          role: role,
          progress: extra! as PasswordResetProgress,
        ),
        AuthStep.newPassword => NewPasswordScreen(
          role: role,
          progress: extra! as PasswordResetProgress,
        ),
        AuthStep.passwordChanged => PasswordChangedScreen(role: role),
      };
}
