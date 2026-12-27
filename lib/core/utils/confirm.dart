import 'package:flutter/material.dart';
import '../widgets/app_dialogs.dart';

/// Shows a confirmation dialog for a destructive action.
/// Returns true only if the user confirms.
Future<bool> confirmDelete(
  BuildContext context, {
  String title = 'Delete?',
  String message = 'This cannot be undone.',
}) =>
    showAppConfirm(
      context,
      title: title,
      message: message,
    );
