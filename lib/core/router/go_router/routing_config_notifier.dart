import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/notification/in_app_notification_controller.dart';
import 'package:hiddify/core/router/adaptive_layout/my_adaptive_layout.dart';
import 'package:hiddify/core/router/bottom_sheets/bottom_sheets_notifier.dart';
import 'package:hiddify/core/router/go_router/helper/active_breakpoint_notifier.dart';
import 'package:hiddify/core/router/go_router/helper/custom_transition.dart';
import 'package:hiddify/core/router/go_router/refresh_listenable.dart';
import 'package:hiddify/features/about/widget/about_page.dart';
import 'package:hiddify/features/app_based_routing/overview/app_list_page.dart';
import 'package:hiddify/features/connections/widget/connections_page.dart';
import 'package:hiddify/features/filternet/widget/filternet_report_page.dart';
import 'package:hiddify/features/home/widget/nexa_connect_page.dart';
import 'package:hiddify/features/providers/overview/nexa_providers_page.dart';
import 'package:hiddify/features/home_widget/home_widget_links.dart';
import 'package:hiddify/features/kill_switch/widget/kill_switch_page.dart';
import 'package:hiddify/features/leak_test/widget/leak_test_page.dart';
import 'package:hiddify/features/log/overview/logs_page.dart';
import 'package:hiddify/features/network_check/widget/network_check_page.dart';
import 'package:hiddify/features/profile/details/profile_details_page.dart';
import 'package:hiddify/features/profile/notifier/active_profile_notifier.dart';
import 'package:hiddify/features/profile/overview/profiles_page.dart';
import 'package:hiddify/features/proxy/overview/nexa_servers_page.dart';
import 'package:hiddify/features/proxy/overview/proxies_overview_page.dart';
import 'package:hiddify/features/route_rules/notifier/rule_notifier.dart';
import 'package:hiddify/features/route_rules/overview/generic_list_page.dart';
import 'package:hiddify/features/route_rules/overview/package_names_page.dart';
import 'package:hiddify/features/route_rules/overview/rule_page.dart';
import 'package:hiddify/features/settings/overview/sections/advanced_page.dart';
import 'package:hiddify/features/settings/overview/sections/chain_options_page.dart';
import 'package:hiddify/features/settings/overview/sections/dns_options_page.dart';
import 'package:hiddify/features/settings/overview/sections/general_page.dart';
import 'package:hiddify/features/settings/overview/sections/inbound_options_page.dart';
import 'package:hiddify/features/settings/overview/sections/auto_select_page.dart';
import 'package:hiddify/features/settings/overview/sections/routing_options_page.dart';
import 'package:hiddify/features/settings/overview/sections/subscription_page.dart';
import 'package:hiddify/features/settings/overview/sections/tls_tricks_page.dart';
import 'package:hiddify/features/settings/overview/nexa_settings_page.dart';
import 'package:hiddify/utils/utils.dart';
import 'package:material_ui/material_ui.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'routing_config_notifier.g.dart';

// each branch in go router has its own focus scope
final branchesScope = <String, FocusScopeNode>{
  'home': FocusScopeNode(),
  'servers': FocusScopeNode(),
  'connections': FocusScopeNode(),
  'settings': FocusScopeNode(),
  'logs': FocusScopeNode(),
};

// when the routing config is not yet initialized, this config is used
final loadingConfig = RoutingConfig(
  routes: <RouteBase>[GoRoute(path: '/home', builder: (context, state) => const Material())],
);

// The shell has different branches on mobile and wide layouts: the
// 'connections' branch exists only when the side rail has room for it (on a
// phone the page is a sub-route of Home). The branch index maps below must
// match `branches:` in RoutingConfigNotifier exactly.
const _wideBranches = ['home', 'servers', 'connections', 'settings', 'logs'];
const _mobileBranches = ['home', 'servers', 'settings', 'logs'];

List<String> _branchNames(bool isMobileBreakpoint) => isMobileBreakpoint ? _mobileBranches : _wideBranches;

String getNameOfBranch(bool isMobileBreakpoint, int index) => _branchNames(isMobileBreakpoint)[index];

int getIndexOfBranch(bool isMobileBreakpoint, String name) => _branchNames(isMobileBreakpoint).indexOf(name);

@Riverpod(keepAlive: true)
class RoutingConfigNotifier extends _$RoutingConfigNotifier {
  @override
  RoutingConfig build() {
    final isMobileBreakpoint = ref.watch(isMobileBreakpointProvider);
    if (isMobileBreakpoint == null) return loadingConfig;
    return RoutingConfig(
      redirect: (context, state) {
        // fix path-parameters for deep link
        String? url;
        if (LinkParser.protocols.contains(state.uri.scheme)) {
          // Android & iOS deep link
          url = state.uri.toString();
        } else if (PlatformUtils.isDesktop && newUrlFromAppLink.isNotEmpty) {
          // Desktops deep link
          url = newUrlFromAppLink;
          newUrlFromAppLink = '';
        } else if (state.uri.queryParameters['url'] != null) {
          // Get the configured URL for intro
          url = state.uri.queryParameters['url'];
        }

        // NexaVPN opens directly on the connection screen: the first-run intro is
        // not shown, and no account or sign-in is needed. A deep link still works.
        if (state.matchedLocation == '/intro') {
          if (url != null && Uri.parse(url).host == 'import') {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) =>
                  ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile(url: url, triggeredByDeepLink: true),
            );
          }
          return '/home';
        } else if (url != null && isHomeWidgetLink(Uri.parse(url))) {
          // A tap on a home screen widget
          return homeWidgetLinkLocation(ref, Uri.parse(url));
        } else if (url != null && Uri.parse(url).host == 'import') {
          // Auto import profile from url
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => ref.read(bottomSheetsNotifierProvider.notifier).showAddProfile(url: url, triggeredByDeepLink: true),
          );
          return '/home';
        } else if (url != null) {
          final uri = Uri.parse(url);
          final path = uri.path + (uri.hasQuery ? "?${uri.query}" : "");
          return path;
        } else if (state.matchedLocation.contains('chain-options') &&
            (ref.watch(hasAnyProfileProvider).value == false)) {
          // Prevent showing chainOptions while hasAnyProfile == false
          return '/settings';
        }
        return null;
      },
      routes: <RouteBase>[
        StatefulShellRoute.indexedStack(
          builder: (_, _, navigationShell) =>
              MyAdaptiveLayout(navigationShell: navigationShell, isMobileBreakpoint: isMobileBreakpoint),
          branches: <StatefulShellBranch>[
            StatefulShellBranch(
              routes: <GoRoute>[
                GoRoute(
                  name: 'home',
                  path: '/home',
                  builder: (_, _) => FocusScope(node: branchesScope['home'], child: const NexaConnectPage()),
                  routes: <GoRoute>[
                    GoRoute(
                      name: 'proxies',
                      path: 'proxies',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.fade, state.pageKey, const ProxiesOverviewPage()),
                    ),
                    GoRoute(
                      name: 'leakTest',
                      path: 'leak-test',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const LeakTestPage()),
                    ),
                    GoRoute(
                      name: 'networkCheck',
                      path: 'network-check',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const NetworkCheckPage()),
                    ),
                    // on a phone the home page's button opens it; wider, it is in the side menu
                    if (isMobileBreakpoint)
                      GoRoute(
                        name: 'connections',
                        path: 'connections',
                        pageBuilder: (_, state) =>
                            customTransition(TransitionType.slide, state.pageKey, const ConnectionsPage()),
                      ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <GoRoute>[
                GoRoute(
                  name: 'servers',
                  path: '/servers',
                  builder: (_, _) => FocusScope(node: branchesScope['servers'], child: const NexaServersPage()),
                ),
              ],
            ),
            if (!isMobileBreakpoint)
              StatefulShellBranch(
                routes: <GoRoute>[
                  GoRoute(
                    name: 'connections',
                    path: '/connections',
                    builder: (_, _) => FocusScope(node: branchesScope['connections'], child: const ConnectionsPage()),
                  ),
                ],
              ),
            StatefulShellBranch(
              routes: <GoRoute>[
                GoRoute(
                  name: 'settings',
                  path: '/settings',
                  builder: (_, _) => FocusScope(node: branchesScope['settings'], child: const NexaSettingsPage()),
                  routes: <GoRoute>[
                    GoRoute(
                      name: 'general',
                      path: 'general',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const GeneralPage()),
                    ),
                    GoRoute(
                      name: 'autoSelect',
                      path: 'auto-select',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const AutoSelectPage()),
                    ),
                    GoRoute(
                      name: 'routingOptions',
                      path: 'routing-options',
                      pageBuilder: (_, state) => customTransition(
                        TransitionType.slide,
                        state.pageKey,
                        RoutingOptionsPage(routeRule: state.uri.queryParameters['routeRule']),
                      ),
                      routes: <GoRoute>[
                        GoRoute(
                          name: 'rule',
                          path: 'rule/:orderId',
                          pageBuilder: (_, state) {
                            final orderIdString = state.pathParameters['orderId']!;
                            return customTransition(
                              TransitionType.slide,
                              state.pageKey,
                              RulePage(ruleListOrder: orderIdString != 'new' ? int.tryParse(orderIdString) : null),
                            );
                          },
                          onExit: (context, state) async {
                            final t = ref.read(translationsProvider).requireValue;
                            final orderId = int.tryParse(state.pathParameters['orderId']!);
                            final isRuleEdited = ref.read(isRuleEditedProvider(orderId));
                            if (orderId != null && isRuleEdited) {
                              await ref.read(ruleNotifierProvider(orderId).notifier).save();
                              ref
                                  .read(inAppNotificationControllerProvider)
                                  .showSuccessToast(t.common.msg.autoSave.success);
                            }
                            return true;
                          },
                          routes: <GoRoute>[
                            GoRoute(
                              name: 'genericList',
                              path: 'generic-list/:ruleEnum',
                              pageBuilder: (_, state) {
                                final orderId = int.tryParse(state.pathParameters['orderId']!);
                                final ruleEnum = RuleEnum.values.byName(state.pathParameters['ruleEnum']!);
                                return customTransition(
                                  TransitionType.slide,
                                  state.pageKey,
                                  GenericListPage(ruleListOrder: orderId, ruleEnum: ruleEnum),
                                );
                              },
                            ),
                            GoRoute(
                              name: 'packageNames',
                              path: 'package-names',
                              pageBuilder: (_, state) => customTransition(
                                TransitionType.slide,
                                state.pageKey,
                                PackageNamesPage(ruleListOrder: int.tryParse(state.pathParameters['orderId']!)),
                              ),
                            ),
                          ],
                        ),
                        GoRoute(
                          name: 'appList',
                          path: 'app-list',
                          pageBuilder: (_, state) =>
                              customTransition(TransitionType.slide, state.pageKey, const AppListPage()),
                        ),
                      ],
                    ),
                    GoRoute(
                      name: 'dnsOptions',
                      path: 'dns-options',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const DnsOptionsPage()),
                    ),
                    GoRoute(
                      name: 'inboundOptions',
                      path: 'inbound-options',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const InboundOptionsPage()),
                    ),
                    GoRoute(
                      name: 'tlsTricks',
                      path: 'tls-tricks',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const TlsTricksPage()),
                    ),
                    GoRoute(
                      name: 'advanced',
                      path: 'advanced',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const AdvancedPage()),
                      routes: <GoRoute>[
                        GoRoute(
                          name: 'filternet',
                          path: 'filternet',
                          pageBuilder: (_, state) =>
                              customTransition(TransitionType.slide, state.pageKey, const FilternetReportPage()),
                        ),
                      ],
                    ),
                    GoRoute(
                      name: 'subscriptionOptions',
                      path: 'subscription',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const SubscriptionPage()),
                    ),
                    GoRoute(
                      name: 'killSwitchOptions',
                      path: 'kill-switch',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const KillSwitchPage()),
                    ),
                    GoRoute(
                      name: 'chainOptions',
                      path: 'chain-options',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const ChainOptionsPage()),
                    ),
                    GoRoute(
                      name: 'providers',
                      path: 'providers',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const NexaProvidersPage()),
                    ),
                    GoRoute(
                      name: 'profiles',
                      path: 'profiles',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.fade, state.pageKey, const ProfilesPage()),
                      routes: <GoRoute>[
                        GoRoute(
                          name: 'profileDetails',
                          path: 'profile-details/:id',
                          pageBuilder: (_, state) => customTransition(
                            TransitionType.fade,
                            state.pageKey,
                            ProfileDetailsPage(id: state.pathParameters['id']!),
                          ),
                        ),
                      ],
                    ),
                    GoRoute(
                      name: 'about',
                      path: 'about',
                      pageBuilder: (_, state) =>
                          customTransition(TransitionType.slide, state.pageKey, const AboutPage()),
                    ),
                  ],
                ),
              ],
            ),
            StatefulShellBranch(
              routes: <GoRoute>[
                GoRoute(
                  name: 'logs',
                  path: '/logs',
                  builder: (_, _) => FocusScope(node: branchesScope['logs'], child: const LogsPage()),
                ),
              ],
            ),
          ],
        ),
        GoRoute(path: '/about', redirect: (_, _) => '/settings/about'),
      ],
    );
  }
}
