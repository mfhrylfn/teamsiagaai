import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import 'gemini_settings_sheet.dart';

void showAppSnackBar(
  BuildContext context,
  String message, {
  Color backgroundColor = AppColors.primaryBlue,
  IconData? icon,
  SnackBarAction? action,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      backgroundColor: backgroundColor,
      action: action,
      content: icon == null
          ? Text(message)
          : Row(
              children: [
                Icon(icon, color: Colors.white, size: 20),
                const SizedBox(width: 10),
                Expanded(child: Text(message)),
              ],
            ),
    ),
  );
}

void showGeminiErrorSnackBar(
  BuildContext context,
  String message, {
  bool showKeyAction = true,
  VoidCallback? onAfterSettings,
}) {
  showAppSnackBar(
    context,
    message,
    backgroundColor: AppColors.emergencyRed,
    action: showKeyAction
        ? SnackBarAction(
            label: 'Atur Key',
            textColor: Colors.white,
            onPressed: () {
              showGeminiSettingsSheet(context).then((_) {
                onAfterSettings?.call();
              });
            },
          )
        : null,
  );
}
