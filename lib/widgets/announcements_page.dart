import 'package:flutter/gestures.dart';
import 'package:flutter/scheduler.dart';
import 'package:go_router/go_router.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musbx/data/models/announcement/announcement.dart';
import 'package:musbx/data/repositories/announcement/announcement_repository.dart';
import 'package:musbx/data/repositories/feedback/feedback_repository.dart';
import 'package:musbx/routing/routes.dart';
import 'package:musbx/settings/settings_page.dart';
import 'package:musbx/utils/result.dart';
import 'package:musbx/widgets/announcement_tile.dart';
import 'package:musbx/widgets/result_builder.dart';
import 'package:musbx/widgets/widgets.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

/// Every announcement ever published, newest first, with a field for sending
/// feedback.
///
/// Opening the page marks the announcements as read.
class AnnouncementsPage extends StatefulWidget {
  const AnnouncementsPage({super.key});

  @override
  State<AnnouncementsPage> createState() => _AnnouncementsPageState();
}

class _AnnouncementsPageState extends State<AnnouncementsPage> {
  AnnouncementRepository get announcements => context.read();
  FeedbackRepository get feedback => context.read();

  late final Future<Result<List<Announcement>>> _future = announcements
      .getAll();

  final TextEditingController feedbackController = TextEditingController();

  @override
  void dispose() {
    feedbackController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final DateTime previousReadAt = announcements.readAt;

    SchedulerBinding.instance.addPostFrameCallback((_) async {
      announcements.markRead();
    });

    return Scaffold(
      appBar: AppBar(
        title: Text("Announcements"),
      ),
      body: Padding(
        padding: EdgeInsets.only(left: 8, right: 8, bottom: 8),
        child: Column(
          children: [
            Expanded(
              child: ResultBuilder(
                future: _future,
                loading: (context) {
                  return ListView(
                    children: [
                      for (int i = 0; i < 3; i++)
                        AnnouncementTile(
                          announcement: null,
                          isUnread: false,
                        ),
                    ],
                  );
                },
                failure: (context, error) {
                  debugPrint("[Announcements] $error");

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Icon(
                        Symbols.error,
                        size: 96,
                      ),
                      Text(
                        "Failed to load announcements. Please try again later.",
                        textAlign: TextAlign.center,
                      ),
                    ],
                  );
                },
                ok: (context, announcements) {
                  return ListView(
                    children: [
                      for (Announcement announcement in announcements)
                        AnnouncementTile(
                          announcement: announcement,
                          isUnread: announcement.createdAt.toLocal().isAfter(
                            previousReadAt,
                          ),
                        ),
                    ],
                  );
                },
              ),
            ),
            SizedBox(height: 16),
            SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: EdgeInsets.only(left: 20, right: 4),
                        child: Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: feedbackController,
                                decoration: InputDecoration(
                                  border: InputBorder.none,
                                  focusedBorder: InputBorder.none,
                                  enabledBorder: InputBorder.none,
                                  errorBorder: InputBorder.none,
                                  disabledBorder: InputBorder.none,
                                  icon: Icon(Symbols.feedback),
                                  labelText: "Give feedback",
                                ),
                                keyboardType: TextInputType.multiline,
                                maxLines: null,
                              ),
                            ),
                            ListenableBuilder(
                              listenable: feedbackController,
                              builder: (context, child) =>
                                  feedbackController.text.trim().isNotEmpty
                                  ? SizedBox()
                                  : IconButton(
                                      onPressed: () {
                                        showDialog<void>(
                                          context: context,
                                          builder: (context) {
                                            return _buildFeedbackInfoDialog(
                                              context,
                                            );
                                          },
                                        );
                                      },
                                      icon: Icon(Symbols.info),
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  SizedBox(width: 8),
                  ListenableBuilder(
                    listenable: feedbackController,
                    builder: (context, child) => IconButton.filled(
                      onPressed: feedbackController.text.trim().isEmpty
                          ? null
                          : () async {
                              final result = await feedback.insert(
                                feedbackController.text.trim(),
                              );

                              switch (result) {
                                case Failure():
                                  if (context.mounted) {
                                    showAlertSnackBar(
                                      context,
                                      leading: Icon(Symbols.error),
                                      title: Text(
                                        "Something went wrong! Please try again later.",
                                      ),
                                    );
                                  }
                                case Ok():
                                  feedbackController.clear();

                                  if (context.mounted) {
                                    showAlertSnackBar(
                                      context,
                                      leading: Icon(Symbols.celebration),
                                      title: Text(
                                        "Thank you for your feedback!",
                                      ),
                                    );
                                  }
                              }
                            },
                      icon: Icon(Symbols.send),
                      padding: EdgeInsets.all(12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  AlertDialog _buildFeedbackInfoDialog(BuildContext context) {
    return AlertDialog(
      title: Text("Give feedback"),
      icon: Icon(Symbols.feedback),
      content: RichText(
        text: TextSpan(
          style: Theme.of(
            context,
          ).textTheme.bodyMedium,
          children: [
            TextSpan(
              text:
                  """Let us know what you think about Musician's Toolbox! What works well? What could we do better? Your feedback is invaluable to us in developing the app for the future.

Do not send any personal details here. Remember that we cannot respond to your feedback directly; if you want a response please contact the developer via """,
            ),
            TextSpan(
              text: "email",
              style: TextStyle(color: Theme.of(context).colorScheme.primary),
              recognizer: TapGestureRecognizer()
                ..onTap = () {
                  launchUrl(developerEmail);
                },
            ),
            TextSpan(text: "."),
          ],
        ),
      ),
    );
  }
}

/// A simple icon button that opens the "Announcements"-page when pressed
/// and displays the number of unread announcements.
class AnnouncementsButton extends StatefulWidget {
  const AnnouncementsButton({super.key});

  /// Whether the tooltip with the title of the latest announcement has been shown.
  static bool hasShownTooltip = false;

  @override
  State<AnnouncementsButton> createState() => _AnnouncementsButtonState();
}

class _AnnouncementsButtonState extends State<AnnouncementsButton> {
  final GlobalKey<TooltipState> _tooltipKey = GlobalKey<TooltipState>();

  late final AnnouncementRepository announcements = context.read();

  /// Fetched once and again only when [announcements] changes, so rebuilds of
  /// the surrounding page don't each query the server.
  late Future<Result<List<Announcement>>> _unread = announcements.getUnread();

  @override
  void initState() {
    super.initState();
    announcements.addListener(_refresh);
  }

  @override
  void dispose() {
    announcements.removeListener(_refresh);
    super.dispose();
  }

  void _refresh() {
    setState(() {
      _unread = announcements.getUnread();
    });
  }

  @override
  Widget build(BuildContext context) {
    return ResultBuilder(
      future: _unread,
      loading: (context) {
        return _buildButton(context, []);
      },
      failure: (context, error) {
        debugPrint(
          "[Announcements] Failed to get unread announcements: $error",
        );
        return _buildButton(context, []);
      },
      ok: (context, unread) {
        if (unread.isNotEmpty && !AnnouncementsButton.hasShownTooltip) {
          AnnouncementsButton.hasShownTooltip = true;

          // TODO: Maybe show all unread popups, with a button to cycle them
          final Announcement? popup = unread.where((a) => a.popup).firstOrNull;

          if (popup != null) {
            // Show polls as popups to get more attention
            SchedulerBinding.instance.addPostFrameCallback((_) {
              showDialog<void>(
                context: context,
                builder: (context) {
                  return Center(
                    child: FractionallySizedBox(
                      widthFactor: 0.7,
                      child: SingleChildScrollView(
                        child: AnnouncementTile(
                          announcement: popup,
                          isUnread: true,
                          onResponseSent: (response) {
                            Navigator.of(context).pop();
                          },
                        ),
                      ),
                    ),
                  );
                },
              );

              announcements.markRead(popup.createdAt);
            });
          } else {
            SchedulerBinding.instance.addPostFrameCallback((_) {
              _tooltipKey.currentState?.ensureTooltipVisible();
            });
          }
        }

        return _buildButton(context, unread);
      },
    );
  }

  Widget _buildButton(BuildContext context, List<Announcement> unread) {
    return Tooltip(
      key: _tooltipKey,
      triggerMode: TooltipTriggerMode.manual,
      message: unread.firstOrNull?.title ?? "Announcements",
      showDuration: const Duration(seconds: 3),
      child: IconButton(
        onPressed: () {
          context.push(Routes.announcements);
        },
        icon: Badge.count(
          backgroundColor: Theme.of(context).colorScheme.primary,
          textColor: Theme.of(context).colorScheme.onPrimary,
          isLabelVisible: unread.isNotEmpty,
          count: unread.length,
          maxCount: 9,
          child: Icon(Symbols.campaign),
        ),
      ),
    );
  }
}
