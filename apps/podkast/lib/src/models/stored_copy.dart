/// The copies that the database keeps as JSON texts.
library;

import 'dart:convert';

import 'package:shared_result/result.dart';

/// A copy that is not JSON, or not of the shape of its type.
final class UnreadableCopy implements Failure {
  const UnreadableCopy(this.message);

  @override
  final String message;

  @override
  String toString() {
    return message;
  }
}

Result<Map<String, Object?>, UnreadableCopy> copyOf(String text) {
  try {
    return switch (jsonDecode(text)) {
      final Map<String, Object?> json => Ok(json),
      _ => const Err(UnreadableCopy('Not an object')),
    };
  } on FormatException catch (error) {
    return Err(
      UnreadableCopy(
        'Not JSON: ${error.message}',
      ),
    );
  }
}
