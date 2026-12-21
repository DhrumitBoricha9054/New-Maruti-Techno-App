import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/error/failures.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/outward/domain/entities/outward_order.dart';
import 'package:flutter_application_1/features/outward/domain/repositories/outward_repository.dart';

class GetOutwardOrders implements UseCase<List<OutwardOrder>, NoParams> {
  const GetOutwardOrders(this._repository);

  final OutwardRepository _repository;

  @override
  Future<Result<List<OutwardOrder>>> call(NoParams params) {
    return _repository.getOrders();
  }
}

class UpdateOutwardStatusParams extends Equatable {
  const UpdateOutwardStatusParams({
    required this.orderId,
    required this.status,
  });

  final String orderId;
  final OutwardStatus status;

  @override
  List<Object?> get props => [orderId, status];
}

class UpdateOutwardOrderStatus implements UseCase<OutwardOrder, UpdateOutwardStatusParams> {
  const UpdateOutwardOrderStatus(this._repository);

  final OutwardRepository _repository;

  @override
  Future<Result<OutwardOrder>> call(UpdateOutwardStatusParams params) {
    if (params.orderId.trim().isEmpty) {
      return Future.value(
        const FailureResult(ValidationFailure('Order ID is required.')),
      );
    }
    return _repository.updateOrderStatus(
      orderId: params.orderId,
      status: params.status,
    );
  }
}

class CreateOutwardOrderParams extends Equatable {
  const CreateOutwardOrderParams({
    required this.clientName,
    required this.carrier,
    required this.destination,
    required this.units,
  });

  final String clientName;
  final String carrier;
  final String destination;
  final int units;

  @override
  List<Object?> get props => [clientName, carrier, destination, units];
}

class CreateOutwardOrder implements UseCase<OutwardOrder, CreateOutwardOrderParams> {
  const CreateOutwardOrder(this._repository);

  final OutwardRepository _repository;

  @override
  Future<Result<OutwardOrder>> call(CreateOutwardOrderParams params) {
    if (params.clientName.trim().isEmpty || params.destination.trim().isEmpty) {
      return Future.value(
        const FailureResult(ValidationFailure('Client name and destination are required.')),
      );
    }
    if (params.units <= 0) {
      return Future.value(
        const FailureResult(ValidationFailure('Units must be greater than zero.')),
      );
    }
    return _repository.createOrder(
      clientName: params.clientName.trim(),
      carrier: params.carrier.trim(),
      destination: params.destination.trim(),
      units: params.units,
    );
  }
}
