import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

/// Kullanıcıya anlaşılır bir hata cümlesi gösterir; teknik ayrıntı yalnız
/// geliştirici günlüğüne yazılır.
class ErrorMessage extends StatelessWidget {
  final String message;
  final Object? error;
  final bool centered;

  const ErrorMessage(this.message, {super.key, this.error, this.centered = true});

  @override
  Widget build(BuildContext context) {
    if (error != null) debugPrint('$message ($error)');
    final text = Padding(
      padding: const EdgeInsets.all(24),
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodyMedium,
      ),
    );
    return centered ? Center(child: text) : text;
  }
}
