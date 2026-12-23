import 'package:maplibre_example/app/theme.dart';
import 'package:material_ui/material_ui.dart';

/// Flutter's license page, with the licenses of every package of the app.
class LicensesPage extends StatelessWidget {
  const LicensesPage({super.key});

  static const path = '/licenses';

  @override
  Widget build(BuildContext context) => LicensePage(
    applicationName: 'MapLibre for Flutter',
    applicationIcon: Padding(
      padding: const EdgeInsets.all(8),
      child: Image.asset(
        Brand.logo(Theme.of(context).brightness),
        height: 36,
        semanticLabel: 'MapLibre',
      ),
    ),
  );
}
