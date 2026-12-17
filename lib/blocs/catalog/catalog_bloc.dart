import 'dart:async';
import 'dart:math' as math;

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart' show IconData, Icons;
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/book.dart';
import '../../repositories/book_repository.dart';
import '../../services/book_api_service.dart';

part 'catalog_event.dart';
part 'catalog_state.dart';

class CatalogBloc extends Bloc<CatalogEvent, CatalogState> {
  CatalogBloc({
    BookRepository? repository,
    this.searchDebounce = const Duration(milliseconds: 300),
  })  : _repository = repository ?? BookRepository(),
        super(const CatalogLoading()) {
    on<FetchBooksEvent>(_onFetch);
    on<RefreshBooksEvent>(_onRefresh);
    on<FilterCategoryEvent>(_onFilter);
    on<SearchBooksEvent>(_onSearch, transformer: debounce(searchDebounce));
    on<SortBooksEvent>(_onSort);
    on<RemoveBookEvent>(_onRemove);
    on<RestoreBookEvent>(_onRestore);
  }

  final BookRepository _repository;

  final Duration searchDebounce;

  Future<void> _onFetch(FetchBooksEvent event, Emitter<CatalogState> emit) async {
    emit(const CatalogLoading());
    try {
      final result = await _repository.getBooks();
      emit(CatalogLoaded(
        books: List.unmodifiable(result.books),
        isOffline: result.fromCache,
        cachedAt: result.cachedAt,
      ));
    } on ApiException catch (e) {
      emit(CatalogError(e.message));
    }
  }

  Future<void> _onRefresh(RefreshBooksEvent event, Emitter<CatalogState> emit) async {
    final current = state;
    try {
      final result = await _repository.getBooks();
      final previous = current is CatalogLoaded ? current : null;
      final next = (previous ?? const CatalogLoaded(books: [])).copyWith(
        books: result.books,
        isOffline: result.fromCache,
        cachedAt: result.cachedAt,
        notice: result.fromCache ? (result.errorMessage ?? 'Интернет жоқ.') : null,
        noticeId: result.fromCache ? (previous?.noticeId ?? 0) + 1 : null,
      );
      emit(next);
    } on ApiException catch (e) {
      if (current is CatalogLoaded) {
        emit(current.copyWith(notice: e.message, noticeId: current.noticeId + 1));
      } else {
        emit(CatalogError(e.message));
      }
    } finally {
      event.completer?.complete();
    }
  }

  void _onFilter(FilterCategoryEvent event, Emitter<CatalogState> emit) {
    final current = state;
    if (current is! CatalogLoaded) return;
    emit(current.copyWith(selectedCategory: event.category));
  }

  void _onSearch(SearchBooksEvent event, Emitter<CatalogState> emit) {
    final current = state;
    if (current is! CatalogLoaded) return;
    emit(current.copyWith(query: event.query));
  }

  void _onSort(SortBooksEvent event, Emitter<CatalogState> emit) {
    final current = state;
    if (current is! CatalogLoaded) return;
    emit(current.copyWith(sort: event.sort));
  }

  void _onRemove(RemoveBookEvent event, Emitter<CatalogState> emit) {
    final current = state;
    if (current is! CatalogLoaded) return;
    emit(current.copyWith(
      books: current.books.where((b) => b.id != event.bookId).toList(),
    ));
  }

  void _onRestore(RestoreBookEvent event, Emitter<CatalogState> emit) {
    final current = state;
    if (current is! CatalogLoaded) return;
    if (current.books.any((b) => b.id == event.book.id)) return;
    final books = [...current.books]
      ..insert(math.min(event.index, current.books.length), event.book);
    emit(current.copyWith(books: books));
  }

  @override
  Future<void> close() {
    _repository.dispose();
    return super.close();
  }
}

EventTransformer<E> debounce<E>(Duration duration) {
  return (events, mapper) => events.transform(_DebounceTransformer<E>(duration)).asyncExpand(mapper);
}

class _DebounceTransformer<E> extends StreamTransformerBase<E, E> {
  _DebounceTransformer(this.duration);

  final Duration duration;

  @override
  Stream<E> bind(Stream<E> stream) {
    Timer? timer;
    late StreamController<E> controller;
    StreamSubscription<E>? subscription;

    controller = StreamController<E>(
      onListen: () {
        subscription = stream.listen(
          (event) {
            timer?.cancel();
            timer = Timer(duration, () => controller.add(event));
          },
          onError: controller.addError,
          onDone: () {
            timer?.cancel();
            controller.close();
          },
        );
      },
      onCancel: () {
        timer?.cancel();
        return subscription?.cancel();
      },
    );
    return controller.stream;
  }
}
