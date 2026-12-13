# Example app

- **`examples` is one Material app (`material_ui`) on `go_router`, in the
  MapLibre brand (primary `#285DAA`, accent `#95BEFA`, dark background
  `#111725`, Alata headings, the logos of maplibre.org/brand-assets).** The
  packages have no Material dependency; the app may. forui and shadcn_ui
  were left out: they need newer Flutter versions than the workspace's
  minimum and break their API about monthly.
- **`lib/app/examples.dart` is the one catalog of pages: the menu, the
  routes, the home page and the tests read it.** Each `Example` has a
  category, a path `/<category>/<page>`, a title, a one-line description,
  an icon and its source file under `lib/example/<category>/`. Categories
  start with the showcases and end with the edge cases (`Category` in
  `lib/app/catalog.dart`). A page that a platform lacks sets `isSupported`
  and leaves the menu there.
- **Old routes keep working: `legacyPaths` in `lib/app/router.dart`
  redirects them**, because the docs site, issues and bookmarks link them.
- **Every page is an `ExampleScaffold`: the map, plus a panel with the
  description, the page's `info`, its `options` and a link to its source.**
  The side menu is permanent from 840 dp, a drawer below; the panel is
  permanent from 1200 dp, an overlay below (a bottom sheet below 600 dp).
- **Pages use keyless data**: OpenFreeMap styles, VersaTiles satellite,
  Mapterhorn terrain and the GeoJSON assets of the gl-js docs
  (`lib/shared/data.dart`). OpenFreeMap glyphs hold only
  `Noto Sans Regular`. Style layers are created in `onStyleLoaded`, never as
  top-level values, because a layer object belongs to one map.
- **Showcases are `Showcase`s of scenes (`lib/shared/showcase.dart`): one
  map widget that animates to the camera of each scene.** The showcase page
  can play them as a tour; `/kiosk` plays the `kioskShowcases` in a loop
  without the menu, pauses on any input and plays on after an idle time
  (`?showcase=`, `?idle=` seconds, `?captions=false`). The docs home page
  embeds `/kiosk` in an iframe.
- **The example app has no smoke test of its pages (user decision).**
  `test/app_test.dart` checks the catalog, the redirects, the responsive
  shell and the `ScenePlayer`; the integration tests use their own
  `TestMap` and never import pages.
