# NexaVPN UI

The NexaVPN redesign ("Obsidian Signal & Jade Pulse") is the app's visual system and its four
primary screens: Connect, Servers, Settings and Providers. It keeps the existing engine,
notifiers and settings; no page in this layer starts the core or builds a config itself.

## What it does

- **Opens on Connect.** The framed prototype's first-run intro is no longer a gate:
  `RoutingConfigNotifier` redirects `/intro` to `/home`, so the app starts on the connection
  screen with no account, sign-in or onboarding. Import deep links still open the add-profile
  sheet. The `IntroPage` widget and its tests stay in the tree; nothing routes to it.
- **Shell.** `MyAdaptiveLayout` renders a 74 px icon rail on tablet/desktop and a four-item dock on
  mobile: Connect, Servers, Settings, Logs (plus Connections on wide screens). Destinations carry
  their branch index, so the mobile dock skips the hidden `connections` branch without shifting
  selection. `getNameOfBranch` / `getIndexOfBranch` use the same five-branch map on every
  breakpoint; the `connections` branch still exists on mobile but has no button.
- **Connect** (`NexaConnectPage`): power orb (`NexaPowerOrb`) bound to
  `ConnectionNotifier.toggleConnection`; state text and tones from `ConnectionStatus`; the active
  server card shows the `ActiveProxyNotifier` outbound; session traffic and duration come from
  `StatsNotifier`; Connection details fold out download/upload/total, session, mode, port and
  connection tests (ping via `ActiveProxyNotifier.urlTest`); the quick row opens the existing
  quick-settings, network-check and leak-test sheets, and Connections. A failure shows its
  `ConnectionFailure` through the existing alert dialog.
- **Servers** (`NexaServersPage`): reads `ProxiesOverviewNotifier`; search and the All / Fastest /
  Favorites segments filter in memory; choosing a row calls `changeProxy`; Refresh pings with
  `urlTest`. Favorites are an app-only preference (`Preferences.nexaFavoriteServers`) and are
  never sent to the core or a profile export. Smart connect goals use the existing `DefaultProxy`
  modes (`chooseAutoMode`). Until the core runs, the page shows an empty state that points to
  Connect.
- **Settings** (`NexaSettingsPage`): collapsible groups that link to the existing settings pages
  (General, Inbound and port, Routing, DNS, TLS tricks, Smart connect, Split tunneling, Free
  providers and chain, Advanced), plus direct controls that already exist: theme mode
  (`themePreferencesProvider`), language (`Preferences.locale`), kill switch, profiles import and
  export. The top bar theme button toggles light and dark.
- **Providers** (`NexaProvidersPage`, route `/settings/providers`): the built-in engine runs the
  user's own profiles without an account. Psiphon and WARP link to the existing chain options.
  Windscribe and Firefox are listed as optional, future integrations with disabled switches and
  a "Not available yet" / "Planned" badge. They never claim a connection, and there is no new
  sign-in.
- **Design system**: `NexaPalette` (a `ThemeExtension`) holds dark and light tokens; `AppTheme`
  maps it onto Material `ColorScheme` and component themes while keeping the old
  `ConnectionButtonTheme` and the dynamic-colour method signature. `NexaTokens.motion` honours the
  platform's reduced-motion setting (zero duration when animations are disabled).

## Files

| What | Where |
|---|---|
| Colour tokens (dark/light) | `lib/core/theme/nexa_palette.dart` |
| Theme builder | `lib/core/theme/app_theme.dart` (`AppTheme`) |
| Shared widgets, tokens, sections, segmented control, switch, cards, buttons | `lib/core/widget/nexa/nexa_widgets.dart` |
| Power orb | `lib/core/widget/nexa/nexa_power_orb.dart` |
| Top bar (brand, status chip, theme toggle, optional title/back) | `lib/core/widget/nexa/nexa_top_bar.dart` |
| Formatters | `lib/core/utils/nexa_format.dart` |
| Connect screen | `lib/features/home/widget/nexa_connect_page.dart` |
| Servers screen | `lib/features/proxy/overview/nexa_servers_page.dart` |
| Settings screen | `lib/features/settings/overview/nexa_settings_page.dart` |
| Providers screen | `lib/features/providers/overview/nexa_providers_page.dart` |
| Shell and branch mapping | `lib/core/router/adaptive_layout/my_adaptive_layout.dart`, `lib/core/router/go_router/routing_config_notifier.dart` |
| Favorites preference | `lib/core/preferences/general_preferences.dart` (`nexaFavoriteServers`, key `nexa-favorite-servers`) |
| Translations | `assets/translations/en.i18n.json`, `fa.i18n.json` (namespace `nexa`, plus `common.back`) |

## Rules and pitfalls

- Every visible label is a translation key under `nexa` (or an existing namespace); language names
  ("English", "فارسی") are shown in their own language. After editing an i18n JSON run
  `dart run slang`; never commit the generated files in `lib/gen/`.
- Simulated states do not exist here: the screens render whatever the real notifiers report. The
  screenshots in `screenshots/` are widget-test renders with fake notifiers for review only.
- Do not add a branch button without a matching route branch. If a branch is added, update
  `_branchNames` in `routing_config_notifier.dart` and the `branchIndex` values in
  `MyAdaptiveLayout`.
- Favorites are local UI state; do not move them into the core or into `ProfileEntity`.
- Optional providers stay disabled until a real integration exists; do not make their switches
  interactive or add credentials for them.
- Tests (hand-written fakes in `test/features/nexa/nexa_test_fakes.dart`):
  `test/core/utils/nexa_format_test.dart`, `test/core/widget/nexa_widgets_test.dart`,
  `test/features/nexa/nexa_pages_test.dart`, `test/features/nexa/nexa_shell_test.dart`. The
  screenshot harness is `test/nexa_screenshots_test.dart` (`flutter test test/nexa_screenshots_test.dart`,
  writes PNGs to `screenshots/`).
