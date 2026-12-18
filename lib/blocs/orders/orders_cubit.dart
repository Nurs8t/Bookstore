import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../models/cart_item.dart';
import '../../models/delivery_info.dart';
import '../../models/order.dart';
import '../../services/cloud_store.dart';
import '../../services/database_helper.dart';

final class OrdersState extends Equatable {
  final List<OrderRecord> orders;

  const OrdersState([this.orders = const []]);

  int get count => orders.length;

  int get totalSpent => orders.fold(0, (sum, o) => sum + o.total);

  @override
  List<Object?> get props => [orders];
}

class OrdersCubit extends Cubit<OrdersState> {
  OrdersCubit({DatabaseHelper? db, CloudStore? cloud})
      : _db = db ?? DatabaseHelper.instance,
        _cloud = cloud,
        super(const OrdersState());

  final DatabaseHelper _db;
  final CloudStore? _cloud;

  Future<void> load() async {
    try {
      emit(OrdersState(List.unmodifiable(await _db.getOrders())));
    } catch (e) {
      debugPrint('Тапсырыстарды оқу мүмкін болмады: $e');
    }
  }

  Future<OrderRecord> placeOrder(List<CartItem> items, {DeliveryInfo? delivery}) async {
    final order = OrderRecord.fromCart(items, delivery: delivery);
    final id = await _db.insertOrder(order);
    final saved = order.withId(id);
    emit(OrdersState(List.unmodifiable([saved, ...state.orders])));
    final cloud = _cloud;
    if (cloud != null) {
      unawaited(cloud.saveOrder(saved).catchError((Object e) {
        debugPrint('Тапсырыс Firestore-ға жазылмады: $e');
      }));
    }
    return saved;
  }

  Future<void> clearHistory() async {
    await _db.clearOrders();
    emit(const OrdersState());
  }
}
