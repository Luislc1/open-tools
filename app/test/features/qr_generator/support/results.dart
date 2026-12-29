import 'package:app/core/failure.dart';
import 'package:app/core/result.dart';

/// O valor de um `Ok`; qualquer `Err` derruba o teste.
T ok<T>(Result<T> result) => switch (result) {
  Ok(:final value) => value,
  Err(:final failure) => throw StateError('Esperava Ok, veio $failure'),
};

/// A falha de um `Err`; um `Ok` derruba o teste.
Failure err<T>(Result<T> result) => switch (result) {
  Ok() => throw StateError('Esperava Err, veio Ok'),
  Err(:final failure) => failure,
};
