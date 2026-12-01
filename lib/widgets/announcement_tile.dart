import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:material_plus/material_plus.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';
import 'package:musbx/data/models/announcement/announcement.dart';
import 'package:musbx/data/repositories/feedback/feedback_repository.dart';
import 'package:musbx/utils/result.dart';
import 'package:musbx/widgets/widgets.dart';
import 'package:provider/provider.dart';

/// One announcement, rendered from Markdown, with its poll if it has one.
///
/// Shimmers as a placeholder when [announcement] is `null`. A poll can only be
/// answered once; the answer is remembered locally and shown afterwards.
class AnnouncementTile extends StatefulWidget {
  /// Month abbreviations, for dating an announcement.
  static const List<String> months = [
    "jan",
    "feb",
    "mar",
    "apr",
    "may",
    "jun",
    "jul",
    "aug",
    "sep",
    "oct",
    "nov",
    "dec",
  ];

  const AnnouncementTile({
    super.key,
    required this.announcement,
    this.isUnread = false,
    this.onResponseSent,
  });

  /// The announcement to show, or `null` to shimmer as a placeholder.
  final Announcement? announcement;

  /// Whether to mark this announcement as not yet read.
  final bool isUnread;

  /// Called with the user's answer when they respond to the poll.
  final void Function(List<String> responses)? onResponseSent;

  @override
  State<AnnouncementTile> createState() => _AnnouncementTileState();
}

class _AnnouncementTileState extends State<AnnouncementTile> {
  FeedbackRepository get feedback => context.read();

  /// The currently selected responses.
  /// The special value '[otherFieldName]' signifies that the 'Other' option is
  /// selected, and the value of [otherFieldController] should be used.
  List<String> _selectedResponses = [];
  TextEditingController otherFieldController = TextEditingController();

  /// Stands in for the free-text "Other" option among the poll's answers.
  static const otherFieldName = "__other__";

  String formatDate(DateTime d) =>
      "${d.day} ${AnnouncementTile.months[d.month - 1].toUpperCase()}${d.year != DateTime.now().year ? " ${d.year}" : ""}, ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}";

  @override
  void dispose() {
    otherFieldController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.announcement == null) return _buildPlaceholder(context);
    final Announcement announcement = widget.announcement!;
    final List<String> responses = feedback.responses(announcement);

    final ThemeData theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  announcement.title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (widget.isUnread)
                  Badge(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    textColor: Theme.of(context).colorScheme.onPrimary,
                  ),
              ],
            ),
            Text(
              formatDate(announcement.createdAt.toLocal()),
              style: theme.textTheme.labelMedium,
            ),
            _markdownText(context, announcement.content ?? ""),

            // Already sent response
            if (responses.isEmpty == false) ...[
              SizedBox(height: 4),
              Text(
                "You responded:",
                style: Theme.of(context).textTheme.labelMedium,
              ),
              _markdownText(context, responses.join(", ")),
            ],

            // Available responses
            if (announcement.responses != null && responses.isEmpty) ...[
              _buildResponses(context, announcement),
              ListenableBuilder(
                listenable: otherFieldController,
                builder: (context, child) => Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton(
                    onPressed:
                        _selectedResponses.isEmpty ||
                            // Guard for 'Other' being selected but the field empty
                            (_selectedResponses.length == 1 &&
                                _selectedResponses.single == otherFieldName &&
                                otherFieldController.text.trim().isEmpty)
                        ? null
                        : () async {
                            final responses = _selectedResponses
                                .map(
                                  (response) => response == otherFieldName
                                      ? otherFieldController.text.trim()
                                      : response,
                                )
                                .where((response) => response.isNotEmpty)
                                .toList();

                            bool hasFailed = false;
                            for (final response in responses) {
                              final res = await feedback.respond(
                                announcement,
                                response,
                              );
                              if (res case Failure(:final error)) {
                                hasFailed = true;
                                debugPrint(
                                  "[Feedback] Sending feedback failed: $error",
                                );
                              }
                            }

                            if (hasFailed) {
                              if (context.mounted) {
                                showAlertSnackBar(
                                  context,
                                  leading: Icon(Symbols.error),
                                  title: Text(
                                    "Your response couldn't be sent. "
                                    "Please try again.",
                                  ),
                                );
                              }
                              return;
                            }

                            if (context.mounted) {
                              showAlertSnackBar(
                                context,
                                leading: Icon(Symbols.celebration),
                                title: Text("Thank you for your response!"),
                              );
                              setState(() {});
                            }

                            widget.onResponseSent?.call(responses);
                          },
                    child: Text("Submit"),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPlaceholder(BuildContext context) {
    final ThemeData theme = Theme.of(context);

    return Card(
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 4,
          children: [
            // Title
            TextPlaceholder(
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            // Date
            TextPlaceholder(
              width: 100,
              style: theme.textTheme.labelMedium,
            ),
            // Content
            TextPlaceholder(style: theme.textTheme.bodyMedium),
            TextPlaceholder(style: theme.textTheme.bodyMedium),
            TextPlaceholder(width: 200, style: theme.textTheme.bodyMedium),
          ],
        ),
      ),
    );
  }

  Widget _markdownText(BuildContext context, String text) {
    final ThemeData theme = Theme.of(context);
    final TextTheme textTheme = theme.textTheme;
    final TextStyle? body = textTheme.bodyMedium?.copyWith(
      color: theme.colorScheme.onSurfaceVariant,
    );
    // flutter_markdown_plus still reads its fallback styles from
    // package:flutter/material.dart, whose Theme this app does not provide, so
    // every style it renders is given explicitly from the material_ui theme.
    // TODO: Use MarkdownStyleSheet.fromTheme once flutter_markdown_plus depends on material_ui.
    final MarkdownStyleSheet styleSheet = MarkdownStyleSheet(
      a: TextStyle(color: theme.colorScheme.primary),
      p: body,
      code: body?.copyWith(
        fontFamily: 'monospace',
        fontSize: (body.fontSize ?? 14) * 0.85,
      ),
      h1: textTheme.headlineSmall,
      h2: textTheme.titleLarge,
      h3: textTheme.titleMedium,
      h4: textTheme.bodyLarge,
      h5: textTheme.bodyLarge,
      h6: textTheme.bodyLarge,
      listBullet: body,
      tableBody: body,
      checkbox: body?.copyWith(color: theme.colorScheme.primary),
      blockquoteDecoration: BoxDecoration(
        borderRadius: BorderRadius.circular(8),
        color: theme.colorScheme.primary,
      ),
      blockquote: textTheme.bodyMedium?.copyWith(
        color: theme.colorScheme.onPrimary,
      ),
    );
    return MarkdownBody(
      data: text,
      softLineBreak: true,
      styleSheet: styleSheet,
    );
  }

  Widget _buildResponses(BuildContext context, Announcement announcement) {
    return announcement.responses?.allowMultiple == true
        ? _buildResponsesMulti(context, announcement)
        : _buildResponsesSingle(context, announcement);
  }

  Widget _buildResponsesSingle(
    BuildContext context,
    Announcement announcement,
  ) {
    return RadioGroup<String>(
      groupValue: _selectedResponses.firstOrNull,
      onChanged: (value) {
        setState(() {
          _selectedResponses = value == null ? [] : [value];
        });
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (String response in announcement.responses!.responses)
            RadioListTile(
              value: response,
              contentPadding: EdgeInsets.all(0),
              title: _markdownText(context, response),
            ),
          if (announcement.responses?.showOther == true)
            RadioListTile(
              value: otherFieldName,
              contentPadding: EdgeInsets.all(0),
              title: TextField(
                controller: otherFieldController,
                decoration: InputDecoration(
                  border: UnderlineInputBorder(),
                ),
                onTap: () {
                  setState(() {
                    _selectedResponses = [otherFieldName];
                  });
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildResponsesMulti(
    BuildContext context,
    Announcement announcement,
  ) {
    void onChanged(bool? value, String response) {
      setState(() {
        if (value == false) {
          _selectedResponses = _selectedResponses
              .where((e) => e != response)
              .toList();
        } else if (!_selectedResponses.contains(response)) {
          _selectedResponses = [..._selectedResponses, response];
        }
      });
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (String response in announcement.responses!.responses)
          ListTile(
            onTap: () =>
                onChanged(!_selectedResponses.contains(response), response),
            leading: Checkbox(
              value: _selectedResponses.contains(response),
              onChanged: (value) => onChanged(value, response),
            ),
            title: _markdownText(context, response),
          ),
        if (announcement.responses?.showOther == true)
          ListTile(
            onTap: () => onChanged(
              !_selectedResponses.contains(otherFieldName),
              otherFieldName,
            ),
            leading: Checkbox(
              value: _selectedResponses.contains(otherFieldName),
              onChanged: (value) => onChanged(value, otherFieldName),
            ),
            title: TextField(
              controller: otherFieldController,
              decoration: InputDecoration(
                border: UnderlineInputBorder(),
              ),
              onTap: () => onChanged(true, otherFieldName),
            ),
          ),
      ],
    );
  }
}
