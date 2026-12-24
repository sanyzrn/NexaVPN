import 'package:flutter/services.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:go_router/go_router.dart';
import 'package:hiddify/core/localization/translations.dart';
import 'package:hiddify/core/model/constants.dart';
import 'package:hiddify/core/router/go_router/routing_config_notifier.dart';
import 'package:hiddify/core/widget/nexa/nexa_widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:material_ui/material_ui.dart';

/// The NexaVPN application shell: a compact navigation dock on phones and a slim
/// icon rail on wider windows. It owns the system back press and the keyboard
/// focus switch between the navigation and the page content.
class MyAdaptiveLayout extends HookConsumerWidget {
  const MyAdaptiveLayout({super.key, required this.navigationShell, required this.isMobileBreakpoint});

  final StatefulNavigationShell navigationShell;
  final bool isMobileBreakpoint;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = ref.watch(translationsProvider).requireValue;
    final p = context.nexa;
    final navScopeNode = useFocusScopeNode();
    final primaryFocusHash = useState<int?>(null);
    useEffect(() {
      bool handler(KeyEvent event) {
        final arrows = isMobileBreakpoint ? KeyboardConst.verticalArrows : KeyboardConst.horizontalArrows;
        if (!arrows.contains(event.logicalKey)) return false;
        if (event is KeyDownEvent) {
          primaryFocusHash.value = FocusManager.instance.primaryFocus.hashCode;
        } else {
          if (primaryFocusHash.value == FocusManager.instance.primaryFocus.hashCode) {
            if (branchesScope.values.any((node) => node.hasFocus)) {
              navScopeNode.requestFocus();
            } else if (navScopeNode.hasFocus) {
              branchesScope[getNameOfBranch(isMobileBreakpoint, navigationShell.currentIndex)]?.requestFocus();
            }
          }
        }
        return true;
      }

      HardwareKeyboard.instance.addHandler(handler);
      return () => HardwareKeyboard.instance.removeHandler(handler);
    }, [isMobileBreakpoint, navigationShell.currentIndex]);

    // Each destination names its branch and asks the routing map for its
    // index: on mobile the 'connections' branch does not exist, so 'settings'
    // and 'logs' sit at 2 and 3 there and at 3 and 4 on wide layouts.
    _NexaDestination dest(String name, IconData icon, String label) =>
        _NexaDestination(icon, label, name, getIndexOfBranch(isMobileBreakpoint, name));
    final destinations = <_NexaDestination>[
      dest('home', Icons.power_settings_new_rounded, t.nexa.nav.connect),
      dest('servers', Icons.public_rounded, t.nexa.nav.servers),
      if (!isMobileBreakpoint) dest('connections', Icons.swap_vert_rounded, t.nexa.nav.connections),
      dest('settings', Icons.settings_rounded, t.nexa.nav.settings),
      dest('logs', Icons.terminal_rounded, t.nexa.nav.logs),
    ];

    void onTap(int branchIndex) {
      navigationShell.goBranch(branchIndex, initialLocation: branchIndex == navigationShell.currentIndex);
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        final homeIndex = getIndexOfBranch(isMobileBreakpoint, 'home');
        if (navigationShell.currentIndex != homeIndex) {
          navigationShell.goBranch(homeIndex);
        } else {
          SystemNavigator.pop();
        }
      },
      // Keeps the back-press claim alive on the platform side (see the
      // explanation in the previous layout; go_router branch navigators report
      // "cannot handle" after a pop, which made Android close the app).
      child: NotificationListener<NavigationNotification>(
        onNotification: (notification) {
          if (notification.canHandlePop) return false;
          const NavigationNotification(canHandlePop: true).dispatch(context);
          return true;
        },
        child: Material(
          color: p.canvas,
          child: Scaffold(
            backgroundColor: p.canvas,
            body: isMobileBreakpoint
                ? navigationShell
                : Row(
                    children: [
                      FocusScope(
                        node: navScopeNode,
                        child: _NexaRail(
                          destinations: destinations,
                          selectedIndex: navigationShell.currentIndex,
                          onTap: onTap,
                        ),
                      ),
                      // Keeps the rail visible to screen readers behind modal barriers.
                      Expanded(child: Semantics(container: true, child: navigationShell)),
                    ],
                  ),
            bottomNavigationBar: isMobileBreakpoint
                ? FocusScope(
                    node: navScopeNode,
                    child: _NexaDock(
                      destinations: destinations,
                      selectedIndex: navigationShell.currentIndex,
                      onTap: onTap,
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }
}

class _NexaDestination {
  const _NexaDestination(this.icon, this.label, this.name, this.branchIndex);
  final IconData icon;
  final String label;
  final String name;
  final int branchIndex;
}

class _NexaRail extends StatelessWidget {
  const _NexaRail({required this.destinations, required this.selectedIndex, required this.onTap});

  final List<_NexaDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    return Container(
      width: 74,
      decoration: BoxDecoration(
        color: p.shell,
        border: BorderDirectional(end: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            const NexaBrand(compact: true),
            const SizedBox(height: 12),
            for (var i = 0; i < destinations.length; i++)
              _RailDestination(
                destination: destinations[i],
                selected: destinations[i].branchIndex == selectedIndex,
                onTap: () => onTap(destinations[i].branchIndex),
              ),
          ],
        ),
      ),
    );
  }
}

class _RailDestination extends StatelessWidget {
  const _RailDestination({required this.destination, required this.selected, required this.onTap});

  final _NexaDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    final duration = NexaTokens.motion(context, NexaTokens.fast);
    return Semantics(
      key: ValueKey('nexa-dest-${destination.name}'),
      button: true,
      selected: selected,
      label: destination.label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Tooltip(
          message: destination.label,
          excludeFromSemantics: true,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(11),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                hoverColor: p.surfaceHover,
                child: SizedBox(
                  height: 52,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedContainer(
                        duration: duration,
                        curve: NexaTokens.easeOut,
                        width: 34,
                        height: 25,
                        decoration: BoxDecoration(
                          color: selected ? p.accentDim : Colors.transparent,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: selected ? p.accentGlow : Colors.transparent),
                        ),
                        child: Icon(destination.icon, size: 17, color: selected ? p.accent : p.textSecondary),
                      ),
                      const SizedBox(height: 3),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2),
                        child: Text(
                          destination.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.labelSmall?.copyWith(
                            fontSize: 9.5,
                            letterSpacing: 0,
                            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                            color: selected ? p.accent : p.textMuted,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NexaDock extends StatelessWidget {
  const _NexaDock({required this.destinations, required this.selectedIndex, required this.onTap});

  final List<_NexaDestination> destinations;
  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    return Container(
      decoration: BoxDecoration(
        color: p.shell,
        border: Border(top: BorderSide(color: p.border)),
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          child: Row(
            children: [
              for (var i = 0; i < destinations.length; i++)
                Expanded(
                  child: _DockDestination(
                    destination: destinations[i],
                    selected: destinations[i].branchIndex == selectedIndex,
                    onTap: () => onTap(destinations[i].branchIndex),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DockDestination extends StatelessWidget {
  const _DockDestination({required this.destination, required this.selected, required this.onTap});

  final _NexaDestination destination;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    final duration = NexaTokens.motion(context, NexaTokens.fast);
    return Semantics(
      key: ValueKey('nexa-dest-${destination.name}'),
      button: true,
      selected: selected,
      label: destination.label,
      onTap: onTap,
      child: ExcludeSemantics(
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedContainer(
                  duration: duration,
                  curve: NexaTokens.easeOut,
                  width: 38,
                  height: 25,
                  decoration: BoxDecoration(
                    color: selected ? p.accentDim : Colors.transparent,
                    borderRadius: BorderRadius.circular(NexaTokens.pill),
                    border: Border.all(color: selected ? p.accentGlow : Colors.transparent),
                  ),
                  child: Icon(destination.icon, size: 17, color: selected ? p.accent : p.textSecondary),
                ),
                const SizedBox(height: 3),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Text(
                    destination.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      fontSize: 10,
                      letterSpacing: 0,
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? p.accent : p.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
