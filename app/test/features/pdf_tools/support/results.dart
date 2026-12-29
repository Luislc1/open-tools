import 'package:app/core/failure.dart';
import 'package:app/core/result.dart';

T ok<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final failure) => throw StateError('Err inesperado: $failure'),
};

Failure err<T>(Result<T> result) => switch (result) {
  Ok(:final value) => throw StateError('Ok inesperado: $value'),
  Err(:final failure) => failure,
};
