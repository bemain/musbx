import 'dart:io';

import 'package:go_router/go_router.dart';
import 'package:material_plus/material_plus.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musbx/data/repositories/entitlement/entitlement_repository.dart';
import 'package:musbx/data/repositories/settings_repository.dart';
import 'package:musbx/routing/routes.dart';
import 'package:musbx/settings/selectors.dart';
import 'package:musbx/utils/utils.dart';
import 'package:musbx/widgets/custom_icons.dart';
import 'package:musbx/widgets/exception_dialogs.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

final Uri? storeUrl = Platform.isAndroid
    ? Uri.parse(
        "https://play.google.com/store/apps/details?id=se.agardh.musbx&pcampaignid=musbx_settings",
      )
    : Platform.isIOS
    ? Uri.parse("https://apps.apple.com/us/app/musicians-toolbox/id1670009655")
    : null;

final Uri developerEmail = Uri.parse("mailto:bemain.dev@gmail.com");

/// Displays a list of [children] with formatting appropriate for a page in
/// the settings menu.
class SettingsList extends StatelessWidget {
  const SettingsList({
    super.key,
    required this.children,
  });

  /// The widgets to display in the list.
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return ListTileTheme(
      data: ListTileThemeData(
        minTileHeight: 64,
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 8),
        child: ListView(
          children: [
            const SizedBox(height: 16),
            for (Widget child in children)
              Padding(
                padding: EdgeInsets.symmetric(vertical: 4),
                child: child,
              ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

/// A group of related settings, drawn as one segmented card.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SegmentedCard(
      clipBehavior: Clip.antiAlias,
      children: children,
    );
  }
}

/// The top-level settings, with a section per tool below the app-wide ones.
class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final SettingsRepository settings = context.read();

    return Scaffold(
      appBar: AppBar(
        title: Text("Settings"),
      ),
      body: SettingsList(
        children: [
          SettingsGroup(
            children: [
              ListTile(
                leading: Icon(CustomIcons.metronome),
                title: Text("Metronome"),
                trailing: Icon(Symbols.chevron_forward),
                onTap: () {
                  context.push(Routes.metronomeSettings);
                },
              ),
              ListTile(
                leading: Icon(Symbols.library_music),
                title: Text("Songs"),
                trailing: Icon(Symbols.chevron_forward),
                onTap: () {
                  context.push(Routes.songsSettings);
                },
              ),
              ListTile(
                leading: Icon(Symbols.speed),
                title: Text("Tuner"),
                trailing: Icon(Symbols.chevron_forward),
                onTap: () {
                  context.push(Routes.tunerSettings);
                },
              ),
              ListTile(
                leading: Icon(CustomIcons.tuning_fork),
                title: Text("Drone"),
                trailing: Icon(Symbols.chevron_forward),
                onTap: () {
                  context.push(Routes.droneSettings);
                },
              ),
            ],
          ),

          SettingsGroup(
            children: [
              ListenableBuilder(
                listenable: settings,
                builder: (context, child) => ListTile(
                  leading: Icon(Symbols.routine),
                  title: Text("Theme"),
                  subtitle: Text(
                    ThemeSelector.themeDescription(settings.themeMode),
                  ),
                  onTap: () async {
                    await showAlertSheet<void>(
                      context: context,
                      builder: (context) => ThemeSelector(
                        initialValue: settings.themeMode,
                        onSelection: (value) => settings.themeMode = value,
                      ),
                    );
                  },
                ),
              ),
              ListenableBuilder(
                listenable: context.read<EntitlementRepository>(),
                builder: (context, child) =>
                    context.read<EntitlementRepository>().hasPremium
                    ? const SizedBox()
                    : child!,
                child: ListTile(
                  leading: Icon(Symbols.workspace_premium),
                  title: Text("Get Premium"),
                  onTap: () async {
                    await showDialog<void>(
                      context: context,
                      builder: (context) => const FreeAccessRestrictedDialog(),
                    );
                  },
                ),
              ),
              ListTile(
                leading: Icon(Symbols.campaign),
                title: Text("Announcements & Feedback"),
                trailing: Icon(Symbols.chevron_forward),
                onTap: () {
                  context.push(Routes.announcements);
                },
              ),
              ListTile(
                leading: Icon(Symbols.policy),
                title: Text("Privacy policy"),
                trailing: Icon(Symbols.launch),
                onTap: () async {
                  await launchUrl(
                    Uri.parse("https://bemain.github.io/musbx/privacy"),
                  );
                },
              ),
              ListTile(
                leading: Icon(Symbols.contract),
                title: Text("Licenses"),
                trailing: Icon(Symbols.chevron_forward),
                onTap: () {
                  context.push(Routes.licenses);
                },
              ),
            ],
          ),

          SettingsGroup(
            children: [
              ListTile(
                leading: Icon(Symbols.language),
                title: Text("Website"),
                trailing: Icon(Symbols.launch),
                onTap: () async {
                  await launchUrl(Uri.parse("https://bemain.github.io/musbx"));
                },
              ),

              if (Platform.isAndroid || Platform.isIOS)
                ListTile(
                  leading: Icon(
                    Platform.isAndroid
                        ? CustomIcons.googleplay
                        : CustomIcons.appstore,
                  ),

                  title: Text(
                    Platform.isAndroid ? "Google Play" : "App Store",
                  ),
                  trailing: Icon(Symbols.launch),
                  onTap: () async {
                    if (storeUrl != null) await launchUrl(storeUrl!);
                  },
                ),
              ListTile(
                leading: Icon(Symbols.mail),
                title: Text("Email"),
                trailing: Icon(Symbols.launch),
                onTap: () async {
                  await launchUrl(developerEmail);
                },
              ),
            ],
          ),

          const SizedBox(height: 16),
          RichText(
            text: TextSpan(
              text: "Version ${context.read<PackageInfo>().version}\n",
              style: TextTheme.of(context).bodyMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurface.withAlpha(0x50),
              ),
              children: [
                WidgetSpan(
                  alignment: PlaceholderAlignment.middle,
                  child: Icon(
                    Symbols.copyright,
                    size: 16,
                    color: Theme.of(
                      context,
                    ).colorScheme.onSurface.withAlpha(0x50),
                  ),
                ),
                TextSpan(text: " Benjamin Agardh ${DateTime.now().year}"),
              ],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
