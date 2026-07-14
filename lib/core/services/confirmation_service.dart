import 'package:flutter/material.dart';

/// Sistema de confirmación obligatorio 'Sí' / 'No' para acciones destructivas.
class ConfirmationService {
  /// Muestra un diálogo de confirmación y retorna `true` si el usuario presiona 'Sí'.
  static Future<bool> confirm({
    required BuildContext context,
    required String title,
    required String message,
    String yesText = 'Sí',
    String noText = 'No',
    Color yesColor = Colors.red,
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actionsAlignment: MainAxisAlignment.spaceBetween,
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(noText, style: const TextStyle(color: Colors.grey)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: yesColor),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(yesText),
          ),
        ],
      ),
    );
    return result ?? false;
  }
}