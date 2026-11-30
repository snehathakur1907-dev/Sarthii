/// A traveller actively linked to a caretaker, as the caretaker screens
/// list and select it.
class LinkedTraveller {
  const LinkedTraveller({required this.id, required this.name});

  final String id;
  final String name;

  @override
  bool operator ==(Object other) =>
      other is LinkedTraveller && other.id == id && other.name == name;

  @override
  int get hashCode => Object.hash(id, name);
}
