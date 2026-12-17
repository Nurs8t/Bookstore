class Book {
  final String id;
  final String title;
  final String author;
  final int price;
  final double rating;
  final int reviewsCount;
  final String imagePath;
  final String synopsis;
  final String category;
  final List<String> tags;

  final List<String> images;

  const Book({
    required this.id,
    required this.title,
    required this.author,
    required this.price,
    required this.rating,
    required this.reviewsCount,
    required this.imagePath,
    required this.synopsis,
    required this.category,
    required this.tags,
    this.images = const [],
  });

  bool get isBestseller => rating >= 4.9;

  List<String> get gallery => images.isNotEmpty ? images : [imagePath, imagePath, imagePath];

  String get deepLink => 'narxoz://store/product/$id';

  Map<String, dynamic> toMap() => {
        'id': id,
        'title': title,
        'author': author,
        'price': price,
        'rating': rating,
        'reviewsCount': reviewsCount,
        'imagePath': imagePath,
        'synopsis': synopsis,
        'category': category,
        'tags': tags,
        'images': images,
      };

  factory Book.fromMap(Map<String, dynamic> map) => Book(
        id: map['id'] as String? ?? '',
        title: map['title'] as String? ?? '',
        author: map['author'] as String? ?? '',
        price: (map['price'] as num? ?? 0).toInt(),
        rating: (map['rating'] as num? ?? 0).toDouble(),
        reviewsCount: (map['reviewsCount'] as num? ?? 0).toInt(),
        imagePath: map['imagePath'] as String? ?? '',
        synopsis: map['synopsis'] as String? ?? '',
        category: map['category'] as String? ?? '',
        tags: (map['tags'] as List? ?? const []).whereType<String>().toList(),
        images: (map['images'] as List? ?? const []).whereType<String>().toList(),
      );

  @override
  bool operator ==(Object other) => other is Book && other.id == id;

  @override
  int get hashCode => id.hashCode;
}
