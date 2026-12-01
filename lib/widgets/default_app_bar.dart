import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musbx/data/repositories/entitlement/entitlement_repository.dart';
import 'package:musbx/data/repositories/entitlement/entitlement_repository_remote.dart';
import 'package:musbx/routing/routes.dart';
import 'package:musbx/widgets/announcements_page.dart';
import 'package:musbx/widgets/exception_dialogs.dart';
import 'package:provider/provider.dart';

/// Create an [AppBar] with the text "Musician's toolbox" as title
/// that features a button for opening an about dialog, that displays
/// [helpText] and general information about the app.
class DefaultAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DefaultAppBar({
    super.key,
    this.title,
    this.leading,
  }) : preferredSize = const Size.fromHeight(kToolbarHeight);

  /// The primary widget displayed in the app bar.
  final Widget? title;

  /// The widget shown before the [title].
  final Widget? leading;

  @override
  final Size preferredSize; // default is 56.0

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leading: leading,
      title: title,
      actions: [
        AnnouncementsButton(),
        GetPremiumButton(),
        SettingsButton(),
      ],
    );
  }
}

/// A simple icon button that opens the "Get Premium"-dialog when pressed.
/// If [EntitlementRepositoryRemote.hasPremium] is true, returns a zero-sized box.
class GetPremiumButton extends StatelessWidget {
  const GetPremiumButton({super.key});

  @override
  Widget build(BuildContext context) {
    EntitlementRepository entitlements = context.read();

    return ListenableBuilder(
      listenable: entitlements,
      builder: (context, child) {
        if (entitlements.hasPremium) return const SizedBox();

        return IconButton(
          onPressed: () {
            if (!context.mounted) return;
            showDialog<void>(
              context: context,
              builder: (context) => const FreeAccessRestrictedDialog(),
            );
          },
          icon: const Icon(Symbols.workspace_premium),
        );
      },
    );
  }
}

/// An icon button that opens the settings page.
class SettingsButton extends StatelessWidget {
  const SettingsButton({super.key});

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: () {
        context.push(Routes.settings);
      },
      icon: const Icon(Symbols.settings),
    );
  }
}
