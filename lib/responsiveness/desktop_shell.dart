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

/// Desktop and web frame: a side menu with the school's logo and the sections,
/// and the page beside it.
class DesktopShell extends StatelessWidget {
  const DesktopShell({
    super.key,
    required this.currentIndex,
    required this.onDestinationSelected,
    required this.destinations,
    required this.child,
    this.onSearch,
    this.detailTitle,
    this.onBack,
  });

  final int currentIndex;
  final ValueChanged<int> onDestinationSelected;
  final List<DesktopNavDestination> destinations;
  final Widget child;
  final VoidCallback? onSearch;

  /// Set over a page opened inside a tab, with its way back.
  final String? detailTitle;
  final VoidCallback? onBack;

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
    // Below this width the menu narrows to icons with small labels.
    final wide = MediaQuery.sizeOf(context).width >= 1100;
    final userLabel = _userLabel();
    final initials = userLabel.isEmpty
        ? 'S'
        : userLabel
            .split(' ')
            .where((p) => p.isNotEmpty)
            .take(2)
            .map((p) => p[0].toUpperCase())
            .join();

    final avatar = CircleAvatar(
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
    );

    return Scaffold(
      backgroundColor: t.canvas,
      body: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Material(
            color: t.bar,
            elevation: 3,
            child: SafeArea(
              right: false,
              child: SizedBox(
                width: wide ? 248 : 92,
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(0, 24, 0, 20),
                      child: Image.asset(
                        wide
                            ? 'assets/images/cbs_logo.png'
                            : 'assets/images/cbs_emblem.png',
                        width: wide ? 156 : 46,
                        semanticLabel: l10n.appName,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.menu_book_rounded,
                          color: DesktopTheme.gold,
                          size: 36,
                        ),
                      ),
                    ),
                    Divider(
                      height: 1,
                      indent: 18,
                      endIndent: 18,
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        children: [
                          for (var i = 0; i < destinations.length; i++)
                            _MenuItem(
                              icon: destinations[i].icon,
                              label: destinations[i].label,
                              selected: i == currentIndex,
                              wide: wide,
                              onTap: () => onDestinationSelected(i),
                            ),
                        ],
                      ),
                    ),
                    // Pages with their own search box do not need this one.
                    Obx(() {
                      final inline = ensureDesktopShellController()
                          .inlineSearchEnabled
                          .value;
                      if ((inline && detailTitle == null) || onSearch == null) {
                        return const SizedBox.shrink();
                      }
                      return _MenuItem(
                        icon: Icons.search_rounded,
                        label: l10n.searchHint,
                        selected: false,
                        wide: wide,
                        onTap: onSearch!,
                      );
                    }),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                      child: Material(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(14),
                          onTap: () => onDestinationSelected(
                            destinations.length - 1,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(10),
                            child: wide
                                ? Row(
                                    children: [
                                      avatar,
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          userLabel,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: t.body(
                                            13,
                                            color: Colors.white,
                                            weight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  )
                                : Tooltip(message: userLabel, child: avatar),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: Column(
              children: [
                // Back button and title of an open course, or the page search.
                Obx(() {
                  final shell = ensureDesktopShellController();
                  final inline = shell.inlineSearchEnabled.value;
                  final hint = shell.searchHint.value;
                  final title = (detailTitle ?? '').trim();
                  final Widget row;
                  if (title.isNotEmpty) {
                    row = Row(
                      children: [
                        IconButton(
                          onPressed: onBack,
                          icon: const Icon(Icons.arrow_back_rounded),
                          tooltip: MaterialLocalizations.of(context)
                              .backButtonTooltip,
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
                  } else if (inline) {
                    row = Align(
                      alignment: Alignment.centerRight,
                      child: SizedBox(
                        width: 360,
                        child: _SearchField(
                          controller: shell.searchController,
                          hint: hint.isEmpty ? l10n.searchHint : hint,
                        ),
                      ),
                    );
                  } else {
                    return const SizedBox.shrink();
                  }
                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: DesktopTheme.maxWidth,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(
                          DesktopTheme.gutter,
                          18,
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
          ),
        ],
      ),
    );
  }
}

class _MenuItem extends StatelessWidget {
  const _MenuItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.wide,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final bool wide;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    final colour =
        selected ? DesktopTheme.gold : Colors.white.withValues(alpha: 0.82);
    final glyph = Icon(icon, size: wide ? 20 : 22, color: colour);
    final text = Text(
      label,
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: t.body(
        wide ? 14.5 : 10.5,
        color: colour,
        weight: selected ? FontWeight.w700 : FontWeight.w500,
      ),
    );

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: wide ? 14 : 8, vertical: 3),
      child: Material(
        color: selected
            ? Colors.white.withValues(alpha: 0.11)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: EdgeInsets.symmetric(
              horizontal: wide ? 16 : 2,
              vertical: wide ? 13 : 10,
            ),
            child: wide
                ? Row(
                    children: [
                      glyph,
                      const SizedBox(width: 14),
                      Expanded(child: text),
                    ],
                  )
                : Column(
                    children: [glyph, const SizedBox(height: 4), text],
                  ),
          ),
        ),
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  const _SearchField({required this.controller, required this.hint});

  final TextEditingController controller;
  final String hint;

  @override
  Widget build(BuildContext context) {
    final t = DesktopTheme.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(999),
      borderSide: BorderSide(color: t.line),
    );

    return TextField(
      controller: controller,
      style: t.body(14),
      cursorColor: t.accent,
      decoration: InputDecoration(
        isDense: true,
        filled: true,
        fillColor: t.surface,
        hintText: hint,
        hintStyle: t.body(14, color: t.muted),
        prefixIcon: Icon(Icons.search_rounded, size: 19, color: t.muted),
        suffixIcon: ValueListenableBuilder<TextEditingValue>(
          valueListenable: controller,
          builder: (context, value, _) {
            if (value.text.isEmpty) return const SizedBox.shrink();
            return IconButton(
              icon: Icon(Icons.clear_rounded, size: 18, color: t.muted),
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
