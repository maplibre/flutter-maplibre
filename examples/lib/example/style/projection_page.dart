import 'package:maplibre/maplibre.dart';
import 'package:maplibre_example/app/example_scaffold.dart';
import 'package:maplibre_example/shared/data.dart';
import 'package:maplibre_example/shared/options.dart';
import 'package:material_ui/material_ui.dart';

/// Switches the projection of the map.
@immutable
class ProjectionPage extends StatefulWidget {
  const ProjectionPage({super.key});

  @override
  State<ProjectionPage> createState() => _ProjectionPageState();
}

enum _Projection { mercator, globe, verticalPerspective, interpolated }

class _ProjectionPageState extends State<ProjectionPage> {
  StyleController? _style;
  _Projection _projection = .globe;

  @override
  Widget build(BuildContext context) {
    return ExampleScaffold(
      info: const Text(
        'The projection is a property of the style. The globe is a vertical '
        'perspective at low zoom levels and Mercator from zoom 12. An '
        'expression of the zoom picks other levels for the change. Zoom in '
        'and out to see it.',
      ),
      options: [
        OptionChoice<_Projection>(
          label: 'Projection',
          values: const {
            _Projection.mercator: 'Mercator',
            _Projection.globe: 'Globe',
            _Projection.verticalPerspective: 'Vertical perspective',
            _Projection.interpolated: 'Globe, flat from zoom 5',
          },
          selected: _projection,
          onChanged: (value) {
            setState(() => _projection = value);
            _style?.setProjection(_expression(value));
          },
        ),
      ],
      body: MapLibreMap(
        options: const MapOptions(
          style: ExampleData.liberty,
          initCamera: CameraUpdate.position(
            center: Geographic(lon: 10, lat: 35),
            zoom: 1.6,
          ),
        ),
        onStyleLoaded: (style) {
          _style = style;
          style.setProjection(_expression(_projection));
        },
        children: const [MapScalebar(), SourceAttribution(), MapCompass()],
      ),
    );
  }

  static Expression<MapProjection> _expression(_Projection projection) =>
      switch (projection) {
        _Projection.mercator => const .literal(.mercator),
        _Projection.globe => const .literal(.globe),
        _Projection.verticalPerspective => const .literal(.verticalPerspective),
        _Projection.interpolated => .interpolate(const .linear(), .zoom(), {
          3: const .literal(.verticalPerspective),
          5: const .literal(.mercator),
        }),
      };
}
