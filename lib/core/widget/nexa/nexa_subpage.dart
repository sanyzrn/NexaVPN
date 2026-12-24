import 'package:go_router/go_router.dart';
import 'package:hiddify/core/widget/nexa/nexa_widgets.dart';
import 'package:material_ui/material_ui.dart';

/// Frame for pages opened inside Settings or Profiles: a compact Nexa top bar
/// with a back button, the dotted canvas and the page body.
class NexaSubpageScaffold extends StatelessWidget {
  const NexaSubpageScaffold({
    super.key,
    required this.title,
    required this.body,
    this.actions = const <Widget>[],
    this.floatingActionButton,
    this.backFallback = 'settings',
    this.resizeToAvoidBottomInset,
    this.leading,
    this.titleWidget,
  });

  final String title;
  final Widget body;
  final List<Widget> actions;
  final Widget? floatingActionButton;
  final String backFallback;
  final bool? resizeToAvoidBottomInset;
  final Widget? leading;
  final Widget? titleWidget;

  @override
  Widget build(BuildContext context) {
    final p = context.nexa;
    return Scaffold(
      backgroundColor: p.canvas,
      resizeToAvoidBottomInset: resizeToAvoidBottomInset,
      floatingActionButton: floatingActionButton,
      body: NexaDotBackground(
        child: Column(
          children: [
            Container(
              height: 52,
              padding: const EdgeInsetsDirectional.only(start: 8, end: 8),
              decoration: BoxDecoration(
                color: p.shell,
                border: Border(bottom: BorderSide(color: p.border)),
              ),
              child: Row(
                children: [
                  if (leading != null)
                    leading!
                  else
                    NexaIconButton(
                      icon: Icons.arrow_back_rounded,
                      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: () {
                        if (context.canPop()) {
                          context.pop();
                        } else {
                          context.goNamed(backFallback);
                        }
                      },
                    ),
                  const SizedBox(width: 4),
                  Expanded(
                    child:
                        titleWidget ??
                        Text(
                          title,
                          style: Theme.of(context).textTheme.titleLarge,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                  ),
                  ...actions,
                ],
              ),
            ),
            Expanded(child: body),
          ],
        ),
      ),
    );
  }
}
