part of 'catalog_bloc.dart';

sealed class CatalogEvent extends Equatable {
  const CatalogEvent();

  @override
  List<Object?> get props => [];
}

final class FetchBooksEvent extends CatalogEvent {
  const FetchBooksEvent();
}

final class RefreshBooksEvent extends CatalogEvent {
  final Completer<void>? completer;

  const RefreshBooksEvent({this.completer});
}

final class FilterCategoryEvent extends CatalogEvent {
  final String category;

  const FilterCategoryEvent(this.category);

  @override
  List<Object?> get props => [category];
}

final class SearchBooksEvent extends CatalogEvent {
  final String query;

  const SearchBooksEvent(this.query);

  @override
  List<Object?> get props => [query];
}

final class SortBooksEvent extends CatalogEvent {
  final BookSort sort;

  const SortBooksEvent(this.sort);

  @override
  List<Object?> get props => [sort];
}

final class RemoveBookEvent extends CatalogEvent {
  final String bookId;

  const RemoveBookEvent(this.bookId);

  @override
  List<Object?> get props => [bookId];
}

final class RestoreBookEvent extends CatalogEvent {
  final Book book;
  final int index;

  const RestoreBookEvent(this.book, this.index);

  @override
  List<Object?> get props => [book, index];
}
