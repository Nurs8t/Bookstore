part of 'catalog_bloc.dart';

enum BookSort {
  popular('Танымал (әдепкі)', Icons.auto_awesome),
  priceAsc('Арзаннан қымбатқа', Icons.arrow_upward),
  priceDesc('Қымбаттан арзанға', Icons.arrow_downward),
  rating('Рейтинг бойынша', Icons.star_rounded),
  title('Атауы бойынша (А–Я)', Icons.sort_by_alpha);

  const BookSort(this.label, this.icon);

  final String label;
  final IconData icon;
}

sealed class CatalogState extends Equatable {
  const CatalogState();

  @override
  List<Object?> get props => [];
}

final class CatalogLoading extends CatalogState {
  const CatalogLoading();
}

final class CatalogError extends CatalogState {
  final String message;

  const CatalogError(this.message);

  @override
  List<Object?> get props => [message];
}

final class CatalogLoaded extends CatalogState {
  static const String allCategories = 'Барлығы';

  final List<Book> books;
  final String selectedCategory;

  final String query;
  final BookSort sort;

  final bool isOffline;
  final DateTime? cachedAt;

  final String? notice;
  final int noticeId;

  const CatalogLoaded({
    required this.books,
    this.selectedCategory = allCategories,
    this.query = '',
    this.sort = BookSort.popular,
    this.isOffline = false,
    this.cachedAt,
    this.notice,
    this.noticeId = 0,
  });

  List<String> get categories => [allCategories, ...books.map((b) => b.category).toSet()];

  List<Book> get visibleBooks {
    final q = query.trim().toLowerCase();
    final result = books.where((b) {
      final inCategory = selectedCategory == allCategories || b.category == selectedCategory;
      final matches = q.isEmpty ||
          b.title.toLowerCase().contains(q) ||
          b.author.toLowerCase().contains(q);
      return inCategory && matches;
    }).toList();

    switch (sort) {
      case BookSort.popular:
        break;
      case BookSort.priceAsc:
        result.sort((a, b) => a.price.compareTo(b.price));
      case BookSort.priceDesc:
        result.sort((a, b) => b.price.compareTo(a.price));
      case BookSort.rating:
        result.sort((a, b) => b.rating.compareTo(a.rating));
      case BookSort.title:
        result.sort((a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()));
    }
    return result;
  }

  bool get isSearching => query.trim().isNotEmpty;

  CatalogLoaded copyWith({
    List<Book>? books,
    String? selectedCategory,
    String? query,
    BookSort? sort,
    bool? isOffline,
    DateTime? cachedAt,
    String? notice,
    int? noticeId,
  }) {
    final newBooks = books ?? this.books;
    var category = selectedCategory ?? this.selectedCategory;
    if (category != allCategories && !newBooks.any((b) => b.category == category)) {
      category = allCategories;
    }
    return CatalogLoaded(
      books: List.unmodifiable(newBooks),
      selectedCategory: category,
      query: query ?? this.query,
      sort: sort ?? this.sort,
      isOffline: isOffline ?? this.isOffline,
      cachedAt: cachedAt ?? this.cachedAt,
      notice: notice ?? this.notice,
      noticeId: noticeId ?? this.noticeId,
    );
  }

  @override
  List<Object?> get props =>
      [books, selectedCategory, query, sort, isOffline, cachedAt, notice, noticeId];
}
