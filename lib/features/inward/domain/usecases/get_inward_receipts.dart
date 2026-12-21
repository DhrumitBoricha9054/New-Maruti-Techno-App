import 'package:flutter_application_1/core/usecase/usecase.dart';
import 'package:flutter_application_1/features/inward/domain/entities/inward_receipt.dart';
import 'package:flutter_application_1/features/inward/domain/repositories/inward_repository.dart';

class GetInwardReceipts implements UseCase<List<InwardReceipt>, NoParams> {
  const GetInwardReceipts(this._repository);

  final InwardRepository _repository;

  @override
  Future<Result<List<InwardReceipt>>> call(NoParams params) {
    return _repository.getReceipts();
  }
}
