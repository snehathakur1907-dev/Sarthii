import '../models/account_link.dart';
import '../models/caretaker_alert.dart';
import '../models/journey_snapshot.dart';
import '../models/linked_caretaker.dart';
import '../models/linked_traveller.dart';
import '../models/saved_place.dart';
import '../models/signed_in_account.dart';
import '../models/travel_route.dart';
import '../models/trip_record.dart';
import 'account_link_service.dart';
import 'alert_service.dart';
import 'caretaker_link_service.dart';
import 'journey_monitor_service.dart';
import 'linked_traveller_service.dart';
import 'place_request_service.dart';
import 'places_service.dart';
import 'route_service.dart';
import 'trip_history_service.dart';

/// Explicit failure implementations for backend-connected modes. They prevent
/// unfinished features from silently reading prototype data for real accounts.
class BackendUnavailableAccountLinks implements AccountLinkService {
  const BackendUnavailableAccountLinks();

  @override
  bool get isLocalOnly => false;

  @override
  Future<LinkCodeResult> createCode(SignedInAccount traveller) async =>
      const LinkCodeUnavailable();

  @override
  Future<LinkCode?> currentCode(String travellerId) =>
      Future.error(const LinksUnavailableException());

  @override
  Future<LinkRequestResult> requestLink({
    required SignedInAccount caretaker,
    required String code,
  }) async => const LinkRequestUnavailable();

  @override
  Future<List<AccountLink>> pendingForTraveller(String travellerId) =>
      Future.error(const LinksUnavailableException());

  @override
  Future<List<AccountLink>> requestsFromCaretaker(String caretakerId) =>
      Future.error(const TravellersUnavailableException());

  @override
  Future<LinkDecisionResult> approve({
    required SignedInAccount traveller,
    required String linkId,
  }) async => const LinkDecisionUnavailable();

  @override
  Future<LinkDecisionResult> decline({
    required SignedInAccount traveller,
    required String linkId,
  }) async => const LinkDecisionUnavailable();

  @override
  Future<LinkDecisionResult> cancelRequest({
    required SignedInAccount caretaker,
    required String requestId,
  }) async => const LinkDecisionUnavailable();

  @override
  Future<UnlinkResult> unlink({
    required SignedInAccount account,
    required String otherId,
  }) async => const UnlinkUnavailable();

  @override
  Future<ContactResult> contactFor({
    required SignedInAccount account,
    required String otherId,
  }) async => const ContactNoNumber();

  @override
  Future<List<LinkedCaretaker>> linkedCaretakers(String travellerId) =>
      Future.error(const LinksUnavailableException());

  @override
  Future<List<LinkedTraveller>> linkedTravellers(String caretakerId) =>
      Future.error(const TravellersUnavailableException());
}

class BackendUnavailablePlaces implements PlacesService {
  const BackendUnavailablePlaces();

  @override
  Future<List<SavedPlace>> savedPlaces(String travellerId) =>
      Future.error(const PlacesUnavailableException());

  @override
  Future<List<SavedPlace>> placesForCaretaker({
    required String caretakerId,
    required String travellerId,
  }) => Future.error(const PlacesUnavailableException());

  @override
  Future<List<SavedPlace>> searchPlaces({
    required String travellerId,
    required String query,
    String? caretakerId,
  }) => Future.error(const PlacesUnavailableException());

  @override
  Future<PlaceChangeResult> addPlace({
    required String caretakerId,
    required String travellerId,
    required PlaceDraft draft,
  }) async => const PlaceChangeUnavailable();

  @override
  Future<PlaceChangeResult> updatePlace({
    required String caretakerId,
    required String travellerId,
    required String placeId,
    required PlaceDraft draft,
  }) async => const PlaceChangeUnavailable();

  @override
  Future<PlaceChangeResult> removePlace({
    required String caretakerId,
    required String travellerId,
    required String placeId,
  }) async => const PlaceChangeUnavailable();
}

class BackendUnavailablePlaceRequests implements PlaceRequestService {
  const BackendUnavailablePlaceRequests();

  @override
  bool get supportsAtomicFulfillment => true;

  @override
  Future<PlaceRequestStatus> status(String travellerId) =>
      Future.error(const PlaceRequestsUnavailableException());

  @override
  Future<PlaceRequestResult> sendRequest(
    String travellerId, {
    String? targetLinkId,
    String? requestText,
  }) async => const PlaceRequestUnavailable();

  @override
  Future<PlaceRequestResolution> cancelRequest({
    required String travellerId,
    required String requestId,
  }) async => const PlaceRequestResolutionUnavailable();

  @override
  Future<List<IncomingPlaceRequest>> incomingRequests(String caretakerId) =>
      Future.error(const PlaceRequestsUnavailableException());

  @override
  Future<PlaceRequestResolution> resolveRequest({
    required String caretakerId,
    required String requestId,
    required PlaceRequestOutcome outcome,
  }) async => const PlaceRequestResolutionUnavailable();

  @override
  Future<({PlaceRequestResolution resolution, SavedPlace? place})>
  fulfillRequest({
    required String caretakerId,
    required String requestId,
    required PlaceDraft draft,
  }) async =>
      (resolution: const PlaceRequestResolutionUnavailable(), place: null);
}

class BackendUnavailableTrips implements TripHistoryService {
  const BackendUnavailableTrips();

  @override
  Future<List<TripRecord>> recentTrips(String travellerId) =>
      Future.error(const TripsUnavailableException());

  @override
  Future<List<TripRecord>> tripsForCaretaker({
    required String caretakerId,
    required String travellerId,
  }) => Future.error(const TripsUnavailableException());

  @override
  Future<bool> record(String travellerId, TripRecord trip) =>
      Future.error(const TripsUnavailableException());
}

class BackendUnavailableJourneys implements JourneyMonitorService {
  const BackendUnavailableJourneys();

  @override
  Future<JourneySnapshot?> currentJourney({
    required String caretakerId,
    required String travellerId,
  }) => Future.error(const JourneyUnavailableException());

  @override
  Future<void> publish(String travellerId, JourneySnapshot snapshot) =>
      Future.error(const JourneyUnavailableException());

  @override
  Future<void> withdraw(String travellerId) =>
      Future.error(const JourneyUnavailableException());
}

class BackendUnavailableAlerts implements AlertService {
  const BackendUnavailableAlerts();

  @override
  Future<List<CaretakerAlert>> alerts({
    required String caretakerId,
    required String travellerId,
  }) => Future.error(const AlertsUnavailableException());

  @override
  Future<AlertAckResult> acknowledge({
    required String caretakerId,
    required String alertId,
  }) async => const AlertAckUnavailable();

  @override
  Future<CaretakerAlert> raise({
    required String travellerId,
    required AlertKind kind,
    String? lastStep,
  }) => Future.error(const AlertsUnavailableException());
}

class BackendUnavailableRoutes implements RouteService {
  const BackendUnavailableRoutes();

  @override
  Future<List<TravelRoute>> routesTo({
    required String travellerId,
    required String placeId,
  }) => Future.error(const RoutesUnavailableException());
}
