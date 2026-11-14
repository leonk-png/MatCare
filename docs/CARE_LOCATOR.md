# MatCare Care Locator

## Architecture

The Flutter screen uses `flutter_map` for camera gestures, controls, markers and route overlays. `flutter_map_vector_tiles` reads the public OpenFreeMap Liberty MapLibre style and vector tiles; this is necessary because OpenFreeMap serves vector tiles rather than raster XYZ tiles. The screen visibly credits the style sources and OpenStreetMap contributors. The provider URL is set by `OPENFREEMAP_STYLE_URL`, defaulting to `https://tiles.openfreemap.org/styles/liberty`.

Map style resources and tile data use the vector layer's in-memory caches and a bounded 40 MiB disk cache with 14 day freshness. The style reader caches its style resources. The map only requests visible tiles as the camera moves; there is no prefetch or continuous user tracking. OpenFreeMap receives tile requests directly from the client, which reveal the requested map area and the client's network address. This is separate from the optional GPS-based facility search; no health profile is included. Disclose this provider and transfer in the privacy policy. For alternate providers, use a MapLibre-compatible style URL and retain its required attribution.

For local development, install Worker dependencies with `npm --prefix backend ci` and start it from the repository root with `npm run dev`; the debug launcher passes `http://127.0.0.1:8787` to Flutter. The Flutter client defaults to that IPv4 address in debug builds, matching Wrangler's local bind and avoiding systems where `localhost` resolves to IPv6 first. For direct debug runs, start the API in one terminal with `npm run dev`, then run Flutter in another. Flutter Web localhost origins are allowed by the Worker only in non-production environments. For a deployed Worker, pass its base URL with `--dart-define=MATCARE_API_BASE_URL=https://<worker-host>`; release builds reject HTTP and loopback API URLs. The OpenFreeMap style can be overridden with `--dart-define=OPENFREEMAP_STYLE_URL=https://tiles.openfreemap.org/styles/bright`; no tile API key is required.

## Facility data

Flutter calls the public Cloudflare Worker at `MATCARE_API_BASE_URL`. Facility requests send a map center rounded to roughly 100 metres, radius, optional category and optional search term; no identity provider token or health profile data is sent. The Worker validates latitude/longitude, limits radius to 500–25,000 metres, truncates search text to 80 characters, limits results to 100, applies an Overpass timeout, rounds coordinates to roughly 100 metres before querying Overpass, and caches OSM facility responses for five minutes. The Worker does not log coordinates or persist them in Neon. A production Cloudflare cache is used where available.

Supported OSM tags include `amenity=hospital|clinic|pharmacy` and `healthcare=hospital|clinic|doctor|maternity`; explicit maternity specialty tags are honored. Missing names and addresses receive neutral placeholders. A hospital is not classified as maternity care unless its OSM tags explicitly support that classification.

The `healthcare_facilities` Neon table stores MatCare-curated records. Its `verified` flag defaults to false and must only be changed through an explicit review workflow. Responses retain distinct `OpenStreetMap` and `MatCare` source labels. OSM data is never reported as MatCare verified.

## Worker endpoints

- `GET /api/healthcare/nearby?lat={lat}&lon={lon}&radius={metres}&category={category}`
- `GET /api/healthcare/search?q={text}&lat={lat}&lon={lon}&radius={metres}&category={category}`
- `GET /api/healthcare/{id}` accepts `osm-n123`, `osm-w123`, `osm-r123`, or a `matcare-{uuid}` id.
- `POST /api/healthcare/matcare-{uuid}/report` accepts a category and 10–1000 character description for an active MatCare-curated listing. It is public so a listing can be reported without account sign-in and has a dedicated five-per-minute Cloudflare rate limit per client IP. OSM listings link to OpenStreetMap's note editor instead. Reports are stored in `healthcare_listing_reports` for manual review; no admin review interface, notification, or retention automation is configured yet. Do not include personal or health information in report text.

These routes are public and registered before the identity provider authentication middleware. Configure `DATABASE_URL` in the Worker for MatCare-curated results. Wrangler configures a Cloudflare rate-limit binding for 60 locator requests per minute per client IP and Cloudflare location; Cloudflare's simple limiter is approximate across locations, so it is a guard against ordinary abuse rather than a strict global quota. The application also bounds request radius, response count, query time and input size. Never put the patient's symptoms, records, or pregnancy profile in locator queries.

Run the database migration with the existing migration workflow:

```powershell
node scripts/migrate.mjs
```

Migration `009_create_healthcare_facilities.sql` creates the curated facility table and indexes. Migration `012_create_healthcare_listing_reports.sql` creates the manual review queue. Seed records only after source review; `verified` remains false until a human verifies them. Assign an owner to review new reports and define a retention period before launch.

## Location and privacy

Android declares coarse and fine location permission; iOS displays a when-in-use explanation. Neither permission is requested on screen load. The app asks only after the user taps “Use my current location” or “Search near me”, checks service and permission state, takes one medium-accuracy fix, and does not subscribe to a location stream or store the coordinate. The displayed map center is also used for distance and routing until moved.

## Routing

Route preview uses the public OSRM driving route service with the device/map start point and selected facility coordinates, only after the user requests a route. OSRM receives those coordinates to calculate the route. It draws the returned GeoJSON line and shows route distance and estimated duration as estimates, never guarantees. If OSRM is unavailable, the screen offers external navigation through OpenStreetMap's OSRM-powered directions page. Route queries do not include a patient identity or health details.

## Testing

Run `flutter test` for locator screen/widget behavior, `flutter analyze` for Dart diagnostics, and from `backend/` run `npm test`, `npm run typecheck`, and `npm run lint`. Backend tests cover public access, OSM mapping and source labels, maternity classification, validation, bounded text search and Overpass failures. Exercise GPS permission denial/acceptance on Android and iOS devices or emulators, including disabled location services. Manually confirm marker taps, map/list view, attribution, route drawing, external navigation, empty results and offline/error messaging on device.

## Production considerations

OpenFreeMap currently describes its hosted service as having no SLA; configure an approved compatible style endpoint if availability guarantees are needed. Overpass and the public OSRM demo are community services with fair-use limits and no MatCare SLA. For sustained production volume, deploy an agreed regional Overpass instance and managed OSRM service or another open routing backend, apply Cloudflare rate limits/WAF rules, monitor aggregate failure rates without recording exact location, and establish a human facility verification/update workflow. Respect OpenStreetMap attribution and applicable ODbL obligations when redistributing derived data.
