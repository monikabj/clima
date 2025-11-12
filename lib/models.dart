class Weather {
  final String city;
  final String country;
  final double temp;
  final double feelsLike;
  final String description;
  final double wind;

  Weather({
    required this.city,
    required this.country,
    required this.temp,
    required this.feelsLike,
    required this.description,
    required this.wind,
  });

  factory Weather.fromJson(Map<String, dynamic> json) {
    final name = (json['name'] ?? '') as String;
    final sys = (json['sys'] ?? {}) as Map<String, dynamic>;
    final main = (json['main'] ?? {}) as Map<String, dynamic>;
    final weatherList = (json['weather'] ?? []) as List<dynamic>;
    final weather0 = weatherList.isNotEmpty ? (weatherList[0] as Map<String, dynamic>) : {};
    final wind = (json['wind'] ?? {}) as Map<String, dynamic>;

    return Weather(
      city: name,
      country: (sys['country'] ?? '') as String,
      temp: (main['temp'] ?? 0).toDouble(),
      feelsLike: (main['feels_like'] ?? 0).toDouble(),
      description: (weather0['description'] ?? '') as String,
      wind: (wind['speed'] ?? 0).toDouble(),
    );
  }
}
