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
  mobile: Connect, Servers, Settings, Logs; wide screens also show Connections. The real routing
  config has four branches on mobile (`home`, `servers`, `settings`, `logs`) and five on wide
  screens (with `connections`). `getNameOfBranch` and `getIndexOfBranch` are breakpoint-aware, and
  every destination carries its branch name, so the dock and rail always select the right branch.
  Resizing across the breakpoint keeps the current page and only adds or removes Connections.
- **Connect** (`NexaConnectPage`): power orb (`NexaPowerOrb`) bound to
  `ConnectionNotifier.toggleConnection`; state text and tones from `ConnectionStatus`; the active
  server card shows the `ActiveProxyNotifier` outbound; session traffic comes from `StatsNotifier`.
  The hero says "Protected" only when the tunnel is connected and `connectionHealthProvider`
  reports both the user's pick and the chain hop as healthy; a dead pick or hop shows its health
  label in amber, and unknown or untested health says "Connected". With
  `ConfigOptions.killSwitchHoldToStop`, stopping needs a 1,500 ms hold with a closing ring; a
  normal long press does nothing, and a short tap shows the hint instead of disconnecting. The
  session start lives in `connectionSessionStartProvider` (app lifetime), so the timer survives
  leaving and reopening the page; a tunnel that was already up when first seen has no known start
  and shows a dash. Connection details fold out download/upload/total, session, mode, port and
  connection tests (ping via `ActiveProxyNotifier.urlTest`); the quick row opens the existing
  quick-settings, network-check and leak-test sheets, and Connections. A failure shows its
  `ConnectionFailure` through the existing alert dialog.
- **Servers** (`NexaServersPage`): reads `ProxiesOverviewNotifier`; search and the All / Fastest /
  Favorites segments filter in memory. All defaults to A–Z; Fastest puts valid measured latency
  first and unknown latency last, with a dash and a "Latency not measured" label for unknown
  pings. Switching profile clears the search and sort, and the page hides the old group until
  the core sends the new profile's list, so no stale server or ping stays on screen. Choosing a row calls
  `changeProxy`; Refresh pings with `urlTest`. Favorites are an app-only preference
  (`Preferences.nexaFavoriteServers`) and are never sent to the core or a profile export. Smart
  connect goals use the existing `DefaultProxy` modes (`chooseAutoMode`). Until the core runs, the
  page shows an empty state that points to Connect.
- **Settings** (`NexaSettingsPage`): collapsible groups that link to the existing settings pages
  (General, Inbound and port, Routing, DNS, TLS tricks, Smart connect, Split tunneling, Free
  providers and chain, Advanced), plus direct controls that already exist: theme mode
  (`themePreferencesProvider`), language (`Preferences.locale`), kill switch, and options
  import/export/reset. The kill switch switch calls `setKillSwitch` from
  `kill_switch_controls.dart`, so it keeps the warning dialog, VPN-mode change, core sync and
  firewall release. Options keep clipboard/file import (confirmed), anonymous export, full export
  with private values (confirmed) and reset (confirmed); iOS/macOS also show Reset VPN profile
  when a profile exists. The top bar theme button toggles light and dark.
- **Sub-pages** (`NexaSubpageScaffold`): the Settings sections (General, Subscription, Chain,
  Auto select, Inbound and port, Routing, DNS, TLS tricks, Advanced, Kill switch), the Profiles list
  and Profile details, and the profile editor pages (manual profile, protocol picker, proxy editor,
  proxy wizard, JSON editor) use one Nexa frame: a compact top bar with back/title/actions, the
  dotted canvas, the Nexa palette, centred page content and grouped `NexaListGroup` cards for
  setting rows. Only the visual frame changed; every control, field, dialog and notifier call is the
  same as before, including the proxy editor's discard confirmation (shown from a custom leading
  close button) and the profile details Save button (now a compact Nexa button).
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
| Shared widgets (library + barrel import) | `lib/core/widget/nexa/nexa_widgets.dart`, split into `lib/core/widget/nexa/src/` (`nexa_tokens`, `nexa_brand`, `nexa_surfaces`, `nexa_controls`, `nexa_layout`) |
| Power orb | `lib/core/widget/nexa/nexa_power_orb.dart` |
| Top bar (brand, status chip, theme toggle, optional title/back) | `lib/core/widget/nexa/nexa_top_bar.dart` |
| Formatters | `lib/core/utils/nexa_format.dart` |
| Connect screen | `lib/features/home/widget/nexa_connect_page.dart` |
| Servers screen | `lib/features/proxy/overview/nexa_servers_page.dart` |
| Settings screen | `lib/features/settings/overview/nexa_settings_page.dart` |
| Providers screen | `lib/features/providers/overview/nexa_providers_page.dart` |
| Sub-page frame | `lib/core/widget/nexa/nexa_subpage.dart` (`NexaSubpageScaffold`, exported by `nexa_widgets.dart`) |
| Grouped settings card | `lib/core/widget/nexa/src/nexa_surfaces.dart` (`NexaListGroup`) |
| Shell and branch mapping | `lib/core/router/adaptive_layout/my_adaptive_layout.dart`, `lib/core/router/go_router/routing_config_notifier.dart` |
| Favorites preference | `lib/core/preferences/general_preferences.dart` (`nexaFavoriteServers`, key `nexa-favorite-servers`) |
| Session start provider | `lib/features/connection/notifier/connection_session_provider.dart` (`connectionSessionStartProvider`, `nexaNowProvider`) |
| Translations | `assets/translations/en.i18n.json`, `fa.i18n.json` (namespace `nexa`, plus `common.back`) |

## Rules and pitfalls

- Every visible label is a translation key under `nexa` (or an existing namespace); language names
  ("English", "فارسی") are shown in their own language. After editing an i18n JSON run
  `dart run slang`; never commit the generated files in `lib/gen/`.
- Simulated states do not exist here: the screens render whatever the real notifiers report. The
  screenshots in `screenshots/` are widget-test renders with fake notifiers for review only.
- Do not add a branch button without a matching route branch. If a branch is added, update the
  mobile and wide branch lists in `routing_config_notifier.dart` and the destination names in
  `MyAdaptiveLayout`; the tests use the production router through
  `test/features/nexa/nexa_app_harness.dart`.
- Favorites are local UI state; do not move them into the core or into `ProfileEntity`.
- Optional providers stay disabled until a real integration exists; do not make their switches
  interactive or add credentials for them.
- Tests (hand-written fakes in `test/features/nexa/nexa_test_fakes.dart`):
  `test/core/utils/nexa_format_test.dart`, `test/core/widget/nexa_widgets_test.dart`,
  `test/features/nexa/nexa_pages_test.dart`, `test/features/nexa/nexa_shell_test.dart` (production
  routing, all destinations, back, nested settings, resize), and
  `test/features/nexa/nexa_regressions_test.dart` (kill switch warning/mode/firewall with isolated
  fakes, 1,500 ms hold, health labels, session timer, server order/staleness). The screenshot
  harness is `test/nexa_screenshots_test.dart` (`flutter test test/nexa_screenshots_test.dart`,
  writes PNGs to `screenshots/` for both themes, Persian RTL and mobile/desktop).
