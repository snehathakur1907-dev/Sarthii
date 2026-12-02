import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'config/app_config.dart';
import 'l10n/generated/app_localizations.dart';
import 'mock/mock_alert_service.dart';
import 'mock/mock_auth_service.dart';
import 'mock/mock_account_link_service.dart';
import 'mock/mock_journey_monitor_service.dart';
import 'mock/mock_place_request_service.dart';
import 'mock/mock_route_service.dart';
import 'mock/mock_places_service.dart';
import 'mock/mock_trip_history_service.dart';
import 'models/user_role.dart';
import 'models/travel_route.dart';
import 'providers/app_state.dart';
import 'providers/journey_state.dart';
import 'providers/speech_controller.dart';
import 'providers/session_state.dart';
import 'routes/app_route_names.dart';
import 'routes/app_router.dart';
import 'routes/help_launcher.dart';
import 'routes/speech_route_observer.dart';
import 'services/alert_service.dart';
import 'services/alert_updates.dart';
import 'services/api_alert_service.dart';
import 'services/api_client.dart';
import 'services/api_auth_service.dart';
import 'services/api_account_link_service.dart';
import 'services/api_account_profile_service.dart';
import 'services/api_place_request_service.dart';
import 'services/api_places_service.dart';
import 'services/api_route_service.dart';
import 'services/api_journey_service.dart';
import 'services/api_live_location_service.dart';
import 'services/account_profile_service.dart';
import 'services/auth_service.dart';
import 'services/account_link_service.dart';
import 'services/backend_session_service.dart';
import 'services/call_service.dart';
import 'services/caretaker_link_service.dart';
import 'services/flutter_tts_speech_service.dart';
import 'services/journey_monitor_service.dart';
import 'services/journey_lifecycle_service.dart';
import 'services/journey_reporter.dart';
import 'services/live_location_service.dart';
import 'services/linked_traveller_service.dart';
import 'services/offline_journey_service.dart';
import 'services/place_request_service.dart';
import 'services/places_service.dart';
import 'services/route_service.dart';
import 'services/realtime_sync_service.dart';
import 'services/speech_service.dart';
import 'services/url_launcher_call_service.dart';
import 'services/trip_history_service.dart';
import 'services/secure_token_store.dart';
import 'theme/app_theme.dart';
import 'theme/larger_text_scaler.dart';

class SarthiApp extends StatefulWidget {
  /// When supplied, [appState] is owned and disposed by the root widget.
  const SarthiApp({
    super.key,
    this.appState,
    this.config,
    this.authService,
    this.tokenStore,
    this.placesService,
    this.placeRequestService,
    this.tripHistoryService,
    this.accountLinkService,
    this.journeyMonitorService,
    this.journeyLifecycleService,
    this.alertService,
    this.routeService,
    this.realtimeSyncService,
    this.liveLocationService,
    this.speechService,
    this.callService,
    this.initialLocation = AppRoutePaths.root,
  });

  final AppState? appState;

  /// Build configuration; tests pass one, the app reads `--dart-define`s.
  final AppConfig? config;

  /// Defaults to the temporary [MockAuthService] in prototype mode and the
  /// verified Phase 4 API adapter in backend-connected modes.
  final AuthService? authService;

  /// Secure session storage; tests inject an in-memory backend.
  final SecureTokenStore? tokenStore;

  /// Defaults to the temporary [MockPlacesService] (sample places per
  /// traveller for this session) until the backend places API exists.
  final PlacesService? placesService;

  /// Default mocks: requests read the shared link store; no trips exist
  /// until journeys are recorded (3G).
  final PlaceRequestService? placeRequestService;
  final TripHistoryService? tripHistoryService;

  /// The one source of caretaker–traveller links (3F); the default mock is
  /// empty and keeps links only for this app session.
  final AccountLinkService? accountLinkService;

  /// Default mocks: no journeys (3G) and no alerts (3G/3H) are invented.
  final JourneyMonitorService? journeyMonitorService;
  final JourneyLifecycleService? journeyLifecycleService;
  final AlertService? alertService;

  /// Default mock: no routes until verified route data exists (3G).
  final RouteService? routeService;
  final RealtimeSyncService? realtimeSyncService;
  final LiveLocationService? liveLocationService;

  /// Native text-to-speech and the phone's dialler (3H.2); tests pass fakes.
  final SpeechService? speechService;
  final CallService? callService;

  /// First route; tests use it to open a screen directly.
  final String initialLocation;

  @override
  State<SarthiApp> createState() => _SarthiAppState();
}

class _SarthiAppState extends State<SarthiApp> {
  late final AppState _appState = widget.appState ?? AppState();
  late final AppConfig _config = widget.config ?? AppConfig.fromEnvironment();
  late final ApiClient _apiClient = ApiClient(_config);
  late final ApiJourneyService? _apiJourneyService = _config.mode.usesBackend
      ? ApiJourneyService(_apiClient, () => _appState.languageCode)
      : null;
  late final OfflineJourneyService? _offlineJourneyService =
      _config.mode.usesBackend && widget.journeyLifecycleService == null
      ? OfflineJourneyService(
          _apiJourneyService!,
          SqliteOfflineJourneyStore(),
          () => _session.account?.id,
        )
      : null;
  late final LiveLocationService _liveLocations =
      widget.liveLocationService ??
      (_config.mode.usesBackend
          ? ApiLiveLocationService(
              _apiClient,
              _config,
              () => _appState.languageCode,
            )
          : LocalLiveLocationService());
  late final RealtimeSyncService _realtimeSync =
      widget.realtimeSyncService ??
      (_config.mode.usesBackend
          ? ApiRealtimeSyncService(_apiClient, _config)
          : const LocalRealtimeSyncService());
  late final SecureTokenStore _tokenStore =
      widget.tokenStore ?? SecureTokenStore();
  late final AuthService _authService =
      widget.authService ??
      (_config.mode.usesBackend
          ? ApiAuthService(_apiClient, _tokenStore)
          : MockAuthService());
  late final BackendSessionService _backendSession =
      _authService is BackendSessionService
      ? _authService as BackendSessionService
      : const LocalSessionService();
  late final AccountProfileService _profileService = _config.mode.usesBackend
      ? ApiAccountProfileService(_apiClient)
      : const LocalAccountProfileService();
  late final PlacesService _placesService = _service(
    widget.placesService,
    () => MockPlacesService(links: _links),
    () => ApiPlacesService(_apiClient, () => _appState.languageCode),
  );
  late final PlaceRequestService _placeRequestService = _service(
    widget.placeRequestService,
    () => MockPlaceRequestService(links: _links),
    () => ApiPlaceRequestService(_apiClient),
  );
  late final TripHistoryService _tripHistoryService = _service(
    widget.tripHistoryService,
    () => MockTripHistoryService(links: _links),
    () => _apiJourneyService!,
  );
  late final AccountLinkService _links = _service(
    widget.accountLinkService,
    MockAccountLinkService.new,
    () => ApiAccountLinkService(_apiClient),
  );
  late final JourneyMonitorService _journeyMonitorService = _service(
    widget.journeyMonitorService,
    () => MockJourneyMonitorService(links: _links),
    () => _apiJourneyService!,
  );
  late final JourneyLifecycleService? _journeyLifecycleService =
      widget.journeyLifecycleService ??
      _offlineJourneyService ??
      _apiJourneyService;
  late final AlertService _alertService = _service(
    widget.alertService,
    () => MockAlertService(links: _links),
    () => ApiAlertService(
      _apiClient,
      _config,
      () => _appState.languageCode,
      _alertUpdates,
    ),
  );
  late final AlertUpdates _alertUpdates = AlertUpdates();
  late final RouteService _routeService = _service(
    widget.routeService,
    MockRouteService.new,
    () => ApiRouteService(_apiClient, () => _appState.languageCode),
  );

  /// The given service, the session-only mock in prototype mode, or an
  /// explicit unavailable implementation in backend-connected modes. Real
  /// accounts never see prototype data for unfinished features.
  T _service<T extends Object>(
    T? given,
    T Function() mock,
    T Function() unavailable,
  ) {
    if (given != null) return given;
    return _config.mode.usesBackend ? unavailable() : mock();
  }

  late final SessionState _session = SessionState();
  late final JourneyState _journey = JourneyState(
    _session,
    sharingDefault: _appState.journeySharingDefault,
    lifecycle: _journeyLifecycleService,
    reporter: JourneyReporter(
      journeys: _journeyMonitorService,
      alerts: _alertService,
      trips: _tripHistoryService,
    ),
    simulationProgress: _liveLocations.updateSimulation,
  );
  late final SpeechController _speech = SpeechController(
    widget.speechService ?? FlutterTtsSpeechService(),
  );
  late final CallService _calls =
      widget.callService ?? const UrlLauncherCallService();
  late final GoRouter _router = AppRouter.createRouter(
    session: _session,
    initialLocation: widget.initialLocation,
    observers: [SpeechRouteObserver(_speech)],
  );

  @override
  void initState() {
    super.initState();
    // Resolve every service now. Backend-connected builds use explicit
    // unavailable adapters for capabilities outside this checkpoint.
    for (final _ in [
      _authService,
      _links,
      _placesService,
      _placeRequestService,
      _tripHistoryService,
      _journeyMonitorService,
      _alertService,
      _routeService,
    ]) {}
    _restoringSession = _config.mode.usesBackend;
    if (_restoringSession) unawaited(_restoreSession());
    if (_authService case final ApiAuthService service) {
      service.onSessionEnded = (_) {
        unawaited(
          _offlineJourneyService?.clearAccount(service.lastEndedUserId),
        );
        _session.signOut();
      };
    }
    // Changing the language stops speech in the old language, and a new
    // journey step (or pause, delay, end) stops speech about the old one.
    _appState.addListener(_stopSpeech);
    _journey.addListener(_stopSpeech);
    _journey.addListener(_syncLocationTracking);
    _session.addListener(_syncRealtimeSession);
    // Leaving Sarthi (home button, incoming call, notification shade,
    // another app) stops speech; it never restarts by itself (3I.2A).
    _lifecycle = AppLifecycleListener(
      onStateChange: (state) {
        if (state != AppLifecycleState.resumed) _speech.stop();
      },
    );
  }

  late final AppLifecycleListener _lifecycle;
  late bool _restoringSession;

  Future<void> _restoreSession() async {
    final result = await _backendSession.restoreSession();
    if (!mounted) return;
    if (result case SessionRestored(:final account)) {
      _session.signIn(account);
    }
    setState(() => _restoringSession = false);
  }

  void _stopSpeech() {
    if (_speech.speaking) _speech.stop();
  }

  void _syncLocationTracking() {
    final journeyId = _journey.backendJourneyId;
    if (_session.role == UserRole.traveller &&
        _journey.inProgress &&
        _journey.sharing &&
        _journey.plan?.navigationMode == JourneyNavigationMode.realGps &&
        (_journey.syncStatus == JourneySyncStatus.online ||
            _journey.syncStatus == JourneySyncStatus.syncing) &&
        journeyId != null) {
      unawaited(_liveLocations.startTracking(journeyId));
    } else {
      unawaited(_liveLocations.stopTracking());
    }
  }

  void _syncRealtimeSession() {
    if (_session.account == null) unawaited(_realtimeSync.reset());
  }

  @override
  void dispose() {
    _appState.removeListener(_stopSpeech);
    _journey.removeListener(_stopSpeech);
    _journey.removeListener(_syncLocationTracking);
    _session.removeListener(_syncRealtimeSession);
    _lifecycle.dispose();
    _router.dispose();
    _speech.dispose();
    _journey.dispose();
    _offlineJourneyService?.dispose();
    _liveLocations.dispose();
    if (_realtimeSync case final ApiRealtimeSyncService service) {
      service.dispose();
    }
    if (_alertService case final ApiAlertService service) {
      service.dispose();
    }
    _alertUpdates.dispose();
    _session.dispose();
    _apiClient.dispose();
    _appState.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_restoringSession) {
      return MaterialApp(
        theme: AppTheme.light,
        locale: Locale(_appState.languageCode),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Builder(
          builder: (context) => Scaffold(
            body: Center(
              child: Semantics(
                liveRegion: true,
                label: AppLocalizations.of(context).sessionRestoring,
                child: const CircularProgressIndicator(),
              ),
            ),
          ),
        ),
      );
    }
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AppState>.value(value: _appState),
        Provider<AppConfig>.value(value: _config),
        Provider<ApiClient>.value(value: _apiClient),
        Provider<SecureTokenStore>.value(value: _tokenStore),
        Provider<AuthService>.value(value: _authService),
        Provider<BackendSessionService>.value(value: _backendSession),
        Provider<AccountProfileService>.value(value: _profileService),
        Provider<PlacesService>.value(value: _placesService),
        Provider<PlaceRequestService>.value(value: _placeRequestService),
        Provider<TripHistoryService>.value(value: _tripHistoryService),
        // One link store, offered under each interface that reads it.
        Provider<AccountLinkService>.value(value: _links),
        Provider<CaretakerLinkService>.value(value: _links),
        Provider<LinkedTravellerService>.value(value: _links),
        Provider<JourneyMonitorService>.value(value: _journeyMonitorService),
        ChangeNotifierProvider<LiveLocationService>.value(
          value: _liveLocations,
        ),
        Provider<AlertService>.value(value: _alertService),
        ChangeNotifierProvider<AlertUpdates>.value(value: _alertUpdates),
        Provider<RouteService>.value(value: _routeService),
        Provider<RealtimeSyncService>.value(value: _realtimeSync),
        ChangeNotifierProvider<SessionState>.value(value: _session),
        ChangeNotifierProvider<JourneyState>.value(value: _journey),
        ChangeNotifierProvider<SpeechController>.value(value: _speech),
        Provider<CallService>.value(value: _calls),
        // HELP on traveller screens opens H02 (3H.1).
        Provider<HelpLauncher>.value(value: HelpLauncher(_session)),
      ],
      child: Consumer<AppState>(
        builder: (context, appState, child) => MaterialApp.router(
          theme: AppTheme.light,
          routerConfig: _router,
          // Large text adds to the phone's own text size; it never reduces
          // it (3H.3).
          builder: (context, child) {
            if (!appState.largeTextEnabled) return child!;
            final media = MediaQuery.of(context);
            return MediaQuery(
              data: media.copyWith(
                textScaler: LargerTextScaler(media.textScaler),
              ),
              child: child!,
            );
          },
          locale: Locale(appState.languageCode),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
        ),
      ),
    );
  }
}
