import 'dart:async';

import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musbx/data/repositories/entitlement/entitlement_repository.dart';
import 'package:musbx/domain/use_case/check_song_access.dart';
import 'package:musbx/routing/router.dart';
import 'package:musbx/utils/result.dart';
import 'package:provider/provider.dart';

/// Show an exception dialog.
///
/// Only depends on the root [navigatorKey]'s context, and can thus be used in
/// places where no local context is available, such as button callbacks.
Future<void> showExceptionDialog(
  Widget dialog, {
  bool barrierDismissible = true,
}) async {
  if (navigatorKey.currentContext == null ||
      !navigatorKey.currentContext!.mounted) {
    return;
  }

  await showDialog<void>(
    context: navigatorKey.currentContext!,
    builder: (context) => dialog,
    barrierDismissible: barrierDismissible,
  );
}

/// Explains that the week's free songs have been used up, and offers premium.
class MusicPlayerAccessRestrictedDialog extends StatelessWidget {
  const MusicPlayerAccessRestrictedDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return const FreeAccessRestrictedDialog(
      reason:
          "You have used your ${CheckSongAccess.freeSongsPerWeek} weekly songs.",
    );
  }
}

/// Offers premium, optionally saying what the user ran into.
class FreeAccessRestrictedDialog extends StatelessWidget {
  // TODO: Redesign this
  const FreeAccessRestrictedDialog({super.key, this.reason});

  /// Text explaining why access was restricted.
  final String? reason;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Symbols.workspace_premium, weight: 600),
      title: const Text("Get Premium"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.only(left: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${reason == null ? "" : "$reason\n\n"}Upgrade to the Premium version of Musician's Toolbox to get:",
                ),
                const SizedBox(height: 8),
                const Text(" ★ Unlimited songs"),
                const Text(" ★ Full access to AI-powered Demixing"),
              ],
            ),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () async {
              final result = await context
                  .read<EntitlementRepository>()
                  .restore();
              switch (result) {
                case Ok():
                  if (context.mounted) Navigator.of(context).pop();

                case Failure():
                // TODO: Show error snackbar
              }
            },
            style: TextButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 8),
            ),
            child: const Text("Restore purchase"),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text("Dismiss"),
        ),
        FilledButton(
          onPressed: () async {
            unawaited(context.read<EntitlementRepository>().buyPremium());
            Navigator.of(context).pop();
          },
          child: const Text("Upgrade"),
        ),
      ],
    );
  }
}

/// Confirms that a premium purchase has gone through and is being processed.
class PremiumPurchasedDialog extends StatelessWidget {
  const PremiumPurchasedDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Symbols.new_releases, weight: 600),
      title: const Text("Processing purchase"),
      content: const Text(
        """Thank you for supporting Musician's Toolbox by upgrading to Premium! 

Your purchase is processing and premium features will soon be activated. Please note that this can take up to 5 minutes. If nothing happens, try restarting the app.""",
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text("Close"),
        ),
      ],
    );
  }
}

/// Reports that a premium purchase did not go through.
class PremiumPurchaseFailedDialog extends StatelessWidget {
  const PremiumPurchaseFailedDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      icon: const Icon(Symbols.release_alert, weight: 600),
      title: const Text("Purchase failed"),
      content: const Text(
        """An error occured during your purchase, and your account has not been charged. Please try again in a few moments.""",
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text("Dismiss"),
        ),
        FilledButton(
          onPressed: () async {
            unawaited(context.read<EntitlementRepository>().buyPremium());
            if (context.mounted) Navigator.of(context).pop();
          },
          child: const Text("Try again"),
        ),
      ],
    );
  }
}

/// Creates an alert dialog with the message that the selected file type is not supported.
class UnsupportedFileExtensionDialog extends StatelessWidget {
  const UnsupportedFileExtensionDialog({super.key, required this.extension});

  final String extension;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Unsupported file type"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Symbols.unknown_document, size: 128),
          const SizedBox(height: 15),
          Text(
            "The file type '.$extension' is not supported. Try loading a different file.",
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text("Dismiss"),
        ),
      ],
    );
  }
}

/// Creates an alert dialog with the message that the selected file could not be loaded.
class SongCouldNotBeLoadedDialog extends StatelessWidget {
  const SongCouldNotBeLoadedDialog({super.key, this.error});

  final Object? error;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Song could not be loaded"),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          const Icon(Symbols.cloud_off, size: 128),
          const SizedBox(height: 16),
          Text(
            "An error occurred while loading the song. Please try again later, or try selecting a different song.",
          ),
          if (error != null)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero),
                onPressed: () {
                  showExceptionDialog(
                    AlertDialog(
                      title: Text("Error message"),
                      content: SelectableText(error.toString()),
                      scrollable: true,
                      actions: [
                        TextButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          child: const Text("Dismiss"),
                        ),
                      ],
                    ),
                  );
                },
                child: Text("View error message"),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text("Dismiss"),
        ),
      ],
    );
  }
}

/// Creates an alert dialog with the message that the Youtube service is unavailable.
class SearchUnavailableDialog extends StatelessWidget {
  const SearchUnavailableDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text("Search unavailable"),
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Symbols.cloud_off, size: 128),
          SizedBox(height: 15),
          Text(
            "The Search service is currently unavailable. Please try again later.",
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(context).pop();
          },
          child: const Text("Dismiss"),
        ),
      ],
    );
  }
}
