import 'package:equatable/equatable.dart';
import 'package:flutter_application_1/core/error/failures.dart';

/// Pure-Dart discriminated union representing success or a domain [Failure].
sealed class Result<T> extends Equatable {
  const Result();

  R fold<R>({
    required R Function(Failure failure) onFailure,
    required R Function(T data) onSuccess,
  }) {
    return switch (this) {
      Success<T>(:final data) => onSuccess(data),
      FailureResult<T>(:final failure) => onFailure(failure),
    };
  }

  bool get isSuccess => this is Success<T>;
  bool get isFailure => this is FailureResult<T>;
}

final class Success<T> extends Result<T> {
  const Success(this.data);

  final T data;

  @override
  List<Object?> get props => [data];
}

final class FailureResult<T> extends Result<T> {
  const FailureResult(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}

/// Contract for single-purpose domain use cases.
abstract interface class UseCase<Output, Params> {
  Future<Result<Output>> call(Params params);
}

/// Parameter placeholder for use cases that take no arguments.
final class NoParams extends Equatable {
  const NoParams();

  @override
  List<Object?> get props => const [];
}
