part of 'cart_bloc.dart';

sealed class CartEvent extends Equatable {
  const CartEvent();

  @override
  List<Object?> get props => [];
}

final class LoadCartEvent extends CartEvent {
  const LoadCartEvent();
}

final class AddProductEvent extends CartEvent {
  final Book product;

  const AddProductEvent(this.product);

  @override
  List<Object?> get props => [product];
}

final class RemoveProductEvent extends CartEvent {
  final String productId;

  const RemoveProductEvent(this.productId);

  @override
  List<Object?> get props => [productId];
}

final class DecrementProductEvent extends CartEvent {
  final String productId;

  const DecrementProductEvent(this.productId);

  @override
  List<Object?> get props => [productId];
}

final class ClearCartEvent extends CartEvent {
  const ClearCartEvent();
}
