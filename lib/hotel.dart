class Hotel {
  final String id;
  final String name;
  final String location;
  final double latitude;
  final double longitude;
  final double rating;
  final double startingPrice;

  Hotel({
    required this.id,
    required this.name,
    required this.location,
    required this.latitude,
    required this.longitude,
    required this.rating,
    required this.startingPrice,
  });

  factory Hotel.fromFirestore(String id, Map<String, dynamic> data) {
    return Hotel(
      id: id,
      name: data['name'] ?? 'The Pretty Resort',
      location: data['location'] ?? '',
      latitude: (data['latitude'] ?? 1.46829).toDouble(),
      longitude: (data['longitude'] ?? 110.42905).toDouble(),
      rating: (data['rating'] ?? 4.5).toDouble(),
      startingPrice: (data['startingPrice'] ?? 150).toDouble(),
    );
  }
}