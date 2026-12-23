import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';
import 'package:flutter_application_1/features/inward/domain/repositories/inward_repository.dart';

class GetInwardReceiptsParams extends Equatable {
  const GetInwardReceiptsParams({this.search, this.status});

  final String? search;
  final InwardStatus? status;

  @override
  List<Object?> get props => [search, status];
}

class GetInwardReceipts
    implements UseCase<List<InwardReceipt>, GetInwardReceiptsParams> {
  const GetInwardReceipts(this._repository);

  final InwardRepository _repository;

  @override
  Future<Result<List<InwardReceipt>>> call([
    GetInwardReceiptsParams params = const GetInwardReceiptsParams(),
  ]) {
    return _repository.getReceipts(
      search: params.search,
      status: params.status,
    );
  }
}

class GetNextInwardNumber implements UseCase<String, NoParams> {
  const GetNextInwardNumber(this._repository);

  final InwardRepository _repository;

  @override
  Future<Result<String>> call(NoParams params) {
    return _repository.getNextNumber();
  }
}
