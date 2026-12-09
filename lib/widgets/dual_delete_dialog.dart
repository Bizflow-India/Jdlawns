import 'package:flutter/material.dart';

import '../app_state.dart';

/// Shows a two-step confirmation dialog before any destructive delete action.
///
/// Returns `true` only when the user confirms both the initial prompt and the
/// second permanent-deletion confirmation dialog.
Future<bool> showDualDeleteConfirmation(
  BuildContext context, {
  required String title,
  required String message,
  String? itemName,
}) async {
  final strings = AppScope.read(context).strings;

  final stepOneConfirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (itemName != null && itemName.trim().isNotEmpty) ...[
            Text(
              itemName.trim(),
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 6),
          ],
          Text(message),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(strings.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(ctx).colorScheme.error,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(strings.delete),
        ),
      ],
    ),
  );

  if (stepOneConfirmed != true || !context.mounted) return false;

  final stepTwoConfirmed = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      icon: Icon(
        Icons.warning_amber_rounded,
        color: Theme.of(ctx).colorScheme.error,
        size: 32,
      ),
      title: Text(strings.confirmPermanentDeleteTitle),
      content: Text(
        itemName != null && itemName.trim().isNotEmpty
            ? '${strings.confirmPermanentDeleteMessage}\n\n• ${itemName.trim()}'
            : strings.confirmPermanentDeleteMessage,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: Text(strings.cancel),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(ctx).colorScheme.error,
          ),
          onPressed: () => Navigator.of(ctx).pop(true),
          child: Text(strings.confirmDeleteButton),
        ),
      ],
    ),
  );

  return stepTwoConfirmed == true;
}
