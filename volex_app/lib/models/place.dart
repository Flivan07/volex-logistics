class Place {
  const Place(this.name, this.area, this.lat, this.lng);

  final String name;
  final String area;
  final double lat;
  final double lng;

  @override
  bool operator ==(Object other) => other is Place && other.name == name;

  @override
  int get hashCode => name.hashCode;
}

/// Preset locations (approximate coordinates) used until Google Places /
/// Maps is connected.
const kPlaces = <Place>[
  Place('Muttrah Corniche', 'Muttrah, Muscat', 23.6186, 58.5667),
  Place('Sultan Qaboos Port', 'Muttrah, Muscat', 23.6340, 58.5677),
  Place('Ruwi', 'Ruwi, Muscat', 23.5933, 58.5410),
  Place('Al Khuwair', 'Al Khuwair, Muscat', 23.5911, 58.4309),
  Place('Qurum', 'Qurum, Muscat', 23.6150, 58.4570),
  Place('Bawshar', 'Bawshar, Muscat', 23.5750, 58.4000),
  Place('Al Amerat', 'Al Amerat, Muscat', 23.5333, 58.5167),
  Place('Seeb', 'Seeb, Muscat', 23.6703, 58.1891),
  Place('Muscat International Airport', 'Seeb, Muscat', 23.5933, 58.2844),
  Place('Nizwa', 'Ad Dakhiliyah', 22.9333, 57.5333),
  Place('Sohar', 'Al Batinah North', 24.3474, 56.7090),
];

Place placeByName(String name) =>
    kPlaces.firstWhere((p) => p.name == name, orElse: () => kPlaces.first);
