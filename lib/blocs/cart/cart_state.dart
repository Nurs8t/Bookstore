part of 'cart_bloc.dart';

final class CartState extends Equatable {
  final List<CartItem> items;
  final int totalPrice;
  final int count;

  const CartState._({required this.items, required this.totalPrice, required this.count});

  const CartState.empty() : this._(items: const [], totalPrice: 0, count: 0);

  factory CartState.fromItems(List<CartItem> items) => CartState._(
        items: List.unmodifiable(items),
        totalPrice: items.fold(0, (sum, i) => sum + i.subtotal),
        count: items.fold(0, (sum, i) => sum + i.quantity),
      );

  bool get isEmpty => items.isEmpty;

  bool contains(Book book) => items.any((i) => i.book.id == book.id);

  @override
  List<Object?> get props => [items, totalPrice, count];
}
