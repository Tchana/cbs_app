import 'package:center_for_biblical_studies/l10n/app_localizations.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_shell_controller.dart';
import 'package:center_for_biblical_studies/responsiveness/desktop_ui.dart';
import 'package:center_for_biblical_studies/services/auth_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class DesktopNavDestination {
  const DesktopNavDestination({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;
}

/// Desktop and web frame: a top bar with the school's name and the sections,
/// and the page underneath.
class DesktopShell extends StatelessWidget {
  const DesktopShell({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.destinations,
    required this.child,
    this.onSearch,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<DesktopNavDestination> destinations;
  final Widget child;
  final VoidCallback? onSearch;

  String _userLabel() {
    final user = AuthService.currentUser;
    final meta = user?.userMetadata ?? {};
    final first = (meta['first_name'] ?? '').toString().trim();
    final last = (meta['last_name'] ?? '').toString().trim();
    final combined = '$first $last'.trim();
    if (combined.isNotEmpty) return combined;
    final email = user?.email ?? '';
    if (email.contains('@')) return email.split('@').first;
    return email;
  }

  @override
  Widget build(BuildContext context) {
    final l10n =
        AppLocalizations.of(context) ?? AppLocalizations(const Locale('fr'));
    final t = DesktopTheme.of(context);
    final width = MediaQuery.sizeOf(context).width;
    final showName = width >= 1120;
    final showIcons = width >= 960;
    final searchInBar = width >= 1280;
    final userLabel = _userLabel();
    final initials = userLabel.isEmpty
        ? 'S'
        : userLabel
            .split(' ')
            .where((p) => p.isNotEmpty)
            .take(2)
            .map((p) => p[0].toUpperCase())
            .join();

    return Scaffold(
      backgroundColor: t.canvas,
      body: Column(
        children: [
          Material(
            color: t.bar,
            elevation: 3,
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: 68,
                child: Center(
                  child: ConstrainedBox(
                    constraints:
                        const BoxConstraints(maxWidth: DesktopTheme.maxWidth),
                    child: Padding(
                      padding: EdgeInsets.symmetric(
                        horizontal: width >= 1000 ? DesktopTheme.gutter : 16,
                      ),
                      child: Row(
                        children: [
                          Image.asset(
                            'assets/images/cbs_emblem.png',
                            width: 40,
                            height: 40,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.menu_book_rounded,
                              color: DesktopTheme.gold,
                            ),
                          ),
                          if (showName) ...[
                            const SizedBox(width: 12),
                            Text(
                              l10n.appName,
                              style: t.serif(16, color: Colors.white),
                            ),
                          ],
                          const SizedBox(width: 24),
                          Expanded(
                            // Shrinks as a whole on a tight window, so that no
                            // label is ever cut off.
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: showName
                                  ? Alignment.center
                                  : Alignment.centerLeft,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  for (var i = 0; i < destinations.length; i++)
                                    _NavLink(
                                      destination: destinations[i],
                                      selected: i == currentIndex,
                                      showIcon: showIcons,
                                      onTap: () => onDestinationSelected(i),
                                    ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Obx(() {
                            final shell = ensureDesktopShellController();
                            final inline = shell.inlineSearchEnabled.value;
                            final hint = shell.searchHint.value;
                            if (inline) {
                              if (!searchInBar) return const SizedBox.shrink();
                              return SizedBox(
                                width: 210,
                                child: _SearchField(
                                  controller: shell.searchController,
                                  hint: hint.isEmpty ? l10n.searchHint : hint,
                                  onDark: true,
                                ),
                              );
                            }
                            if (onSearch == null) {
                              return const SizedBox.shrink();
                            }
                            return IconButton(
                              onPressed: onSearch,
                              tooltip: l10n.searchHint,
                              icon: const Icon(Icons.search_rounded),
                              color: Colors.white,
                            );
                          }),
                          const SizedBox(width: 12),
                          Tooltip(
                            message: userLabel,
                            child: InkWell(
                              customBorder: const CircleBorder(),
                              onTap: () => onDestinationSelected(
                                destinations.length - 1,
                              ),
                              child: CircleAvatar(
                                radius: 18,
                                backgroundColor: DesktopTheme.gold,
                                child: Text(
                                  initials,
                                  style: t.body(
                                    13,
                                    color: const Color(0xFF2A1608),
                                    weight: FontWeight.w800,
                                  ),
                                ),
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
          Obx(() {
            final shell = ensureDesktopShellController();
            final inline = shell.inlineSearchEnabled.value;
            final hint = shell.searchHint.value;
            final title = (shell.detailTitle.value ?? '').trim();
            final Widget row;
            if (title.isNotEmpty) {
              row = Row(
                children: [
                  IconButton(
                    onPressed: shell.goBackFromDetail,
                    icon: const Icon(Icons.arrow_back_rounded),
                    tooltip:
                        MaterialLocalizations.of(context).backButtonTooltip,
                    color: t.accent,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: t.serif(22),
                    ),
                  ),
                ],
              );
            } else if (inline && !searchInBar) {
              row = Align(
                alignment: Alignment.centerRight,
                child: SizedBox(
                  width: 360,
                  child: _SearchField(
                    controller: shell.searchController,
                    hint: hint.isEmpty ? l10n.searchHint : hint,
                    onDark: false,
                  ),
                ),
              );
            } else {
              return const SizedBox.shrink();
            }
            return Center(
              child: ConstrainedBox(
                constraints:
                    const BoxConstraints(maxWidth: DesktopTheme.maxWidth),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    DesktopTheme.gutter,
                    14,
                    DesktopTheme.gutter,
                    0,
                  ),
                  child: row,
                ),
              ),
            );
          }),
          Expanded(child: child),
        ],
      ),
    );
  }
}

class _NavLink extends StatelessWidget {
  const _NavLink({
    required this.destination,
    required this.selected,
    required this.showIcon,
    required this.onTap,
  });

  final DesktopNavDestination destination;
  final bool selected;
  final bool showIcon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    final colour =
        selected ? DesktopTheme.gold : Colors.white.withValues(alpha: 0.82);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: selected
            ? Colors.white.withValues(alpha: 0.10)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(999),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(999),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showIcon) ...[
                  Icon(destination.icon, size: 18, color: colour),
                  const SizedBox(width: 7),
                ],
                Text(
                  destination.label,
                  maxLines: 1,
                  style: t.body(
                    14,
                    color: colour,
                    weight: selected ? FontWeight.w700 : FontWeight.w500,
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

class _SearchField extends StatelessWidget {
  const _SearchField({
    required this.controller,
    required this.hint,
    required this.onDark,
  });

  final TextEditingController controller;
  final String hint;

  /// True inside the top bar, false on the page.
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    final text = onDark ? Colors.white : t.ink;
    final faded = onDark ? Colors.white.withValues(alpha: 0.65) : t.muted;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(
        color: onDark ? Colors.transparent : t.line,
      ),
    );

    return TextField(
      controller: controller,
      style: t.body(14, color: text),
      cursorColor: onDark ? DesktopTheme.gold : t.accent,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: onDark ? Colors.white.withValues(alpha: 0.12) : t.surface,
        hintText: hint,
        hintStyle: t.body(14, color: faded),
        prefixIcon: Icon(Icons.search_rounded, size: 19, color: faded),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            if (value.text.isEmpty) return const SizedBox.shrink();
            return IconButton(
              icon: Icon(Icons.clear_rounded, size: 18, color: faded),
              onPressed: controller.clear,
              tooltip: MaterialLocalizations.of(context).clearButtonTooltip,
            );
          },
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 4, vertical: 11),
        border: border,
        enabledBorder: border,
        focusedBorder: border.copyWith(
          borderSide: const BorderSide(color: DesktopTheme.gold),
        ),
      ),
    );
  }
}
