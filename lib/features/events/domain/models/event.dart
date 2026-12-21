class KoterEvent {
  const KoterEvent({
    required this.title,
    required this.category,
    required this.date,
    required this.location,
    required this.price,
    required this.assetPath,
  });

  final String title;
  final String category;
  final String date;
  final String location;
  final String price;
  final String assetPath;
}
