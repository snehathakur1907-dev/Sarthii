import '../models/linked_traveller.dart';
import 'linked_traveller_service.dart';
import 'place_request_service.dart';

/// An open place request with the name of the linked traveller who sent it.
typedef NamedPlaceRequest = ({
  IncomingPlaceRequest request,
  LinkedTraveller traveller,
});

/// The signed-in caretaker's open requests, each paired with its linked
/// traveller. A request whose traveller is not in the caretaker's own
/// linked list is left out, so names are never guessed.
Future<List<NamedPlaceRequest>> loadIncomingRequests({
  required String caretakerId,
  required LinkedTravellerService links,
  required PlaceRequestService requests,
}) async {
  final travellers = {
    for (final t in await links.linkedTravellers(caretakerId)) t.id: t,
  };
  final open = await requests.incomingRequests(caretakerId);
  return [
    for (final request in open)
      if (travellers[request.travellerId] case final traveller?)
        (request: request, traveller: traveller),
  ];
}
