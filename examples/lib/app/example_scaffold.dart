import 'package:maplibre_example/app/catalog.dart';
import 'package:maplibre_example/app/shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// From this width on, the info panel stays visible right of the page.
const panelBreakpoint = 1200.0;

/// Below this width, the info panel opens from the bottom.
const _bottomPanelBreakpoint = 600.0;

/// Gives the pages below it the [Example] that they show.
class ExampleScope extends InheritedWidget {
  const ExampleScope({required this.example, required super.child, super.key});

  final Example example;

  static Example? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ExampleScope>()?.example;

  @override
  bool updateShouldNotify(ExampleScope oldWidget) =>
      example != oldWidget.example;
}

/// The layout of an example page: a header with the title, the [body]
/// (usually the map) and the info panel with the description, [info] and
/// the [options].
///
/// The panel stays right of the body on wide windows. On narrower ones a
/// button in the header opens it over the map, from the right or, on
/// phones, from the bottom.
class ExampleScaffold extends StatefulWidget {
  const ExampleScaffold({
    required this.body,
    this.info,
    this.options = const [],
    super.key,
  });

  final Widget body;

  /// More about the example below its description, e.g. what to try.
  final Widget? info;

  /// The controls of the example.
  final List<Widget> options;

  @override
  State<ExampleScaffold> createState() => _ExampleScaffoldState();
}

class _ExampleScaffoldState extends State<ExampleScaffold> {
  var _panelOpen = false;

  /// Keeps the map of [ExampleScaffold.body] when the layout around it
  /// changes, e.g. in fullscreen.
  final GlobalKey _bodyKey = GlobalKey();

  @override
  void dispose() {
    // Fullscreen belongs to the page that turned it on.
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => appFullscreen.value = false,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: appFullscreen,
    builder: (context, fullscreen, _) {
      final body = KeyedSubtree(key: _bodyKey, child: widget.body);
      return fullscreen ? body : _build(context, body);
    },
  );

  Widget _build(BuildContext context, Widget body) {
    final example = ExampleScope.maybeOf(context);
    final width = MediaQuery.sizeOf(context).width;
    final permanent = width >= panelBreakpoint;
    final panel = InfoPanel(
      example: example,
      info: widget.info,
      options: widget.options,
      onClose: permanent ? null : () => setState(() => _panelOpen = false),
    );
    return Column(
      children: [
        PageHeader(
          title: example?.title ?? '',
          actions: [
            if (!permanent)
              IconButton(
                tooltip: _panelOpen
                    ? 'Hide info and options'
                    : 'Info and options',
                isSelected: _panelOpen,
                icon: const Icon(Icons.tune),
                onPressed: () => setState(() => _panelOpen = !_panelOpen),
              ),
          ],
        ),
        Expanded(
          child: permanent
              ? Row(
                  children: [
                    Expanded(child: body),
                    const VerticalDivider(width: 1),
                    SizedBox(width: 340, child: panel),
                  ],
                )
              : Stack(
                  children: [
                    Positioned.fill(child: body),
                    if (_panelOpen && width < _bottomPanelBreakpoint)
                      Align(
                        alignment: Alignment.bottomCenter,
                        child: FractionallySizedBox(
                          heightFactor: 0.5,
                          widthFactor: 1,
                          child: _Sheet(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(16),
                            ),
                            child: panel,
                          ),
                        ),
                      )
                    else if (_panelOpen)
                      Align(
                        alignment: Alignment.centerRight,
                        child: SizedBox(
                          width: 340,
                          child: _Sheet(child: panel),
                        ),
                      ),
                  ],
                ),
        ),
      ],
    );
  }
}

class _Sheet extends StatelessWidget {
  const _Sheet({required this.child, this.borderRadius = BorderRadius.zero});

  final Widget child;
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) => Material(
    elevation: 8,
    borderRadius: borderRadius,
    clipBehavior: Clip.antiAlias,
    child: child,
  );
}

/// The description of [example], [info], the [options] and the link to the
/// source.
class InfoPanel extends StatelessWidget {
  const InfoPanel({
    required this.example,
    this.info,
    this.options = const [],
    this.onClose,
    super.key,
  });

  final Example? example;
  final Widget? info;
  final List<Widget> options;

  /// Closes the panel. Null if it can't be closed.
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final example = this.example;
    final info = this.info;
    return Material(
      color: theme.colorScheme.surface,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Row(
            children: [
              Expanded(child: Text('About', style: theme.textTheme.titleSmall)),
              if (onClose case final onClose?)
                IconButton(
                  tooltip: 'Close',
                  icon: const Icon(Icons.close),
                  onPressed: onClose,
                ),
            ],
          ),
          if (example != null) Text(example.description),
          if (info != null) ...[
            const SizedBox(height: 8),
            DefaultTextStyle.merge(
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              child: info,
            ),
          ],
          if (options.isNotEmpty) ...[
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            Text('Options', style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            for (final option in options)
              Padding(padding: const EdgeInsets.only(bottom: 8), child: option),
          ],
          if (example != null) ...[
            const SizedBox(height: 8),
            const Divider(),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                icon: const Icon(Icons.code),
                label: const Text('View source on GitHub'),
                onPressed: () => launchUrl(example.sourceUrl),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
