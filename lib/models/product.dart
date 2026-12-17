import 'book.dart';

class Product {
  final int id;
  final String title;
  final String author;
  final double price;
  final String description;
  final String category;
  final String imageUrl;
  final double rating;
  final int reviewCount;

  final List<String> images;
  final List<String> tags;

  const Product({
    required this.id,
    required this.title,
    required this.author,
    required this.price,
    required this.description,
    required this.category,
    required this.imageUrl,
    required this.rating,
    required this.reviewCount,
    required this.images,
    this.tags = const [],
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    final ratingJson = json['rating'];
    final rating =
        ratingJson is Map<String, dynamic> ? ratingJson : const <String, dynamic>{};

    final imageUrl = _asString(json['image']);
    final extraImages = (json['images'] is List)
        ? (json['images'] as List)
            .whereType<String>()
            .where((u) => u.isNotEmpty)
            .toList()
        : <String>[];

    return Product(
      id: _asInt(json['id']),
      title: _asString(json['title'], fallback: 'Атауы жоқ кітап'),
      author: _asString(json['author'], fallback: 'Автор белгісіз'),
      price: json['price'] is num
          ? (json['price'] as num).toDouble()
          : _asDouble(json['price']),
      description: _asString(json['description'], fallback: 'Сипаттама жоқ.'),
      category: _asString(json['category'], fallback: 'Басқа'),
      imageUrl: imageUrl,
      rating: _asDouble(rating['rate']),
      reviewCount: _asInt(rating['count']),
      images: extraImages.isNotEmpty ? extraImages : [imageUrl, imageUrl, imageUrl],
      tags: (json['tags'] is List)
          ? (json['tags'] as List).whereType<String>().toList()
          : const [],
    );
  }

  String get deepLink => 'narxoz://store/product/$id';

  Book toBook() => Book(
        id: '$id',
        title: title,
        author: author,
        price: price.round(),
        rating: rating,
        reviewsCount: reviewCount,
        imagePath: imageUrl,
        synopsis: description,
        category: category,
        tags: tags.isNotEmpty ? tags : [category],
        images: images,
      );

  static int _asInt(Object? value) {
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  static double _asDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  static String _asString(Object? value, {String fallback = ''}) {
    if (value is String && value.trim().isNotEmpty) return value.trim();
    return fallback;
  }
}
