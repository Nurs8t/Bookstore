import 'package:equatable/equatable.dart';

import 'book.dart';

class CartItem extends Equatable {
  final Book book;
  final int quantity;

  const CartItem({required this.book, this.quantity = 1});

  int get subtotal => book.price * quantity;

  CartItem copyWith({int? quantity}) =>
      CartItem(book: book, quantity: quantity ?? this.quantity);

  @override
  List<Object?> get props => [book, quantity];
}
