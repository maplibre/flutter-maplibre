import 'package:go_router/go_router.dart';
import 'package:maplibre_example/app/catalog.dart';
import 'package:maplibre_example/app/examples.dart';
import 'package:maplibre_example/app/shell.dart';
import 'package:maplibre_example/app/theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

/// The start page: what the app is, the showcases, and every category.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final showcases = supportedExamples
        .where((e) => e.category == Category.showcase)
        .toList();
    return Column(
      children: [
        const PageHeader(title: 'Examples'),
        Expanded(
          // A window can be laid out without width, e.g. while it is
          // minimized, which the grid doesn't allow.
          child: LayoutBuilder(
            builder: (context, constraints) => constraints.maxWidth <= 0
                ? const SizedBox.shrink()
                : ListView(
                    padding: const EdgeInsets.all(24),
                    children: [
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Image.asset(
                          Brand.logo(theme.brightness),
                          height: 64,
                          semanticLabel: 'MapLibre',
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Interactive vector maps for Flutter',
                        style: theme.textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 720),
                        child: const Text(
                          'Every page of this app shows a feature of the '
                          'maplibre package, with its source one click '
                          'away. Start with the showcases, then pick a topic '
                          'from the menu.',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            icon: const Icon(Icons.slideshow),
                            label: const Text('Start the tour'),
                            onPressed: () => context.go('/kiosk'),
                          ),
                          OutlinedButton.icon(
                            icon: const Icon(Icons.menu_book),
                            label: const Text('Documentation'),
                            onPressed: () => launchUrl(
                              Uri.parse(
                                'https://maplibre.org/flutter-maplibre/docs/',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 32),
                      Text('Showcases', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 12),
                      GridView(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 320,
                              mainAxisExtent: 168,
                              mainAxisSpacing: 12,
                              crossAxisSpacing: 12,
                            ),
                        children: [
                          for (final example in showcases)
                            _ExampleCard(example),
                        ],
                      ),
                      const SizedBox(height: 32),
                      Text('More examples', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 4),
                      for (final category in Category.values.skip(1))
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(category.title),
                          subtitle: Text(
                            supportedExamples
                                .where((e) => e.category == category)
                                .map((e) => e.title)
                                .join(' · '),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => context.go(
                            supportedExamples
                                .firstWhere((e) => e.category == category)
                                .path,
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}

class _ExampleCard extends StatelessWidget {
  const _ExampleCard(this.example);

  final Example example;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card.filled(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: InkWell(
        onTap: () => context.go(example.path),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(example.icon, color: theme.colorScheme.primary, size: 28),
              const SizedBox(height: 12),
              Text(
                example.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Expanded(
                child: Text(
                  example.description,
                  style: theme.textTheme.bodySmall,
                  overflow: TextOverflow.fade,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
