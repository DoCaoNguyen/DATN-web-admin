import 'package:flutter/material.dart';
import '../../../../core/theme/app_typography.dart';

// Presentation-only components. Actions without a callback are intentionally inert.
const merchantBlue = Color(0xFF0754CA);
const merchantNavy = Color(0xFF093B91);
const merchantInk = Color(0xFF152238);
const merchantMuted = Color(0xFF6B7285);
const merchantTint = Color(0xFFF0F4FF);
const merchantBorder = Color(0xFFEBEEF5);
const merchantGreen = Color(0xFF07876C);
const merchantAmber = Color(0xFFC9820A);
const merchantRed = Color(0xFFC32635);

bool _isMerchantDark(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark;

Color merchantTintColor(BuildContext context) =>
    _isMerchantDark(context) ? const Color(0xFF0F172A) : merchantTint;

Color merchantSurfaceColor(BuildContext context) =>
    _isMerchantDark(context) ? const Color(0xFF1E293B) : Colors.white;

Color merchantBorderColor(BuildContext context) =>
    _isMerchantDark(context) ? const Color(0xFF334155) : merchantBorder;

Color merchantInkColor(BuildContext context) =>
    _isMerchantDark(context) ? const Color(0xFFF8FAFC) : merchantInk;

Widget merchantText(
  String text, {
  double size = 13,
  Color color = merchantInk,
  FontWeight weight = FontWeight.w400,
  bool mono = false,
  TextAlign? align,
}) {
  return Builder(
    builder: (context) {
      final isDark = _isMerchantDark(context);
      final effectiveColor = isDark
          ? (color == merchantInk
              ? const Color(0xFFF8FAFC)
              : color == merchantNavy
                  ? const Color(0xFF93C5FD)
                  : color == merchantMuted
                      ? const Color(0xFF94A3B8)
                      : color)
          : color;
      return Text(
        text,
        textAlign: align,
        style: mono
            ? AppTypography.monoCode(
                color: effectiveColor,
                fontSize: size,
              ).copyWith(fontWeight: weight)
            : TextStyle(
                fontSize: size,
                color: effectiveColor,
                fontWeight: weight,
                height: 1.5,
              ),
      );
    },
  );
}

class MerchantPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  const MerchantPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(24),
    this.color,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = _isMerchantDark(context);
    final panelBg = color == null
        ? (isDark ? const Color(0xFF1E293B) : Colors.white)
        : (isDark && color == merchantTint
            ? const Color(0xFF0F172A)
            : color!);
    final borderColor = isDark ? const Color(0xFF334155) : merchantBorder;

    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: panelBg,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: borderColor),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x030B2550),
                  offset: Offset(0, 2),
                  blurRadius: 4,
                ),
              ],
      ),
      child: child,
    );
  }
}

class MerchantBadge extends StatelessWidget {
  final String label;
  final Color color;
  final bool dot;
  const MerchantBadge(
    this.label, {
    super.key,
    this.color = merchantGreen,
    this.dot = true,
  });

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (dot) ...[
          Icon(Icons.circle, size: 5, color: color),
          const SizedBox(width: 5),
        ],
        Flexible(
          child: merchantText(
            label,
            size: 10,
            color: color,
            weight: FontWeight.w500,
          ),
        ),
      ],
    ),
  );
}

class MerchantButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool primary;
  final Color color;
  final VoidCallback? onPressed;
  const MerchantButton(
    this.label, {
    super.key,
    required this.icon,
    this.primary = false,
    this.color = merchantBlue,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) => Tooltip(
    message: onPressed == null ? 'Chỉ hiển thị giao diện' : label,
    child: TextButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: TextButton.styleFrom(
        foregroundColor: primary ? Colors.white : color,
        disabledForegroundColor: primary ? Colors.white : color,
        backgroundColor: primary ? color : color.withValues(alpha: .07),
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 14),
        textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
      ),
    ),
  );
}

class MerchantIconTile extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;
  const MerchantIconTile(
    this.icon, {
    super.key,
    this.color = merchantBlue,
    this.size = 38,
  });
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: color.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(7),
    ),
    child: Icon(icon, size: size * .48, color: color),
  );
}

class MerchantSectionTitle extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Widget? trailing;
  const MerchantSectionTitle(
    this.title, {
    super.key,
    this.subtitle,
    required this.icon,
    this.trailing,
  });
  @override
  Widget build(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      MerchantIconTile(icon, size: 32),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            merchantText(title, size: 15, weight: FontWeight.w600),
            if (subtitle != null)
              merchantText(subtitle!, size: 11, color: merchantMuted),
          ],
        ),
      ),
      if (trailing != null) ...[
        const SizedBox(width: 12),
        Flexible(child: trailing!),
      ],
    ],
  );
}

class MerchantField extends StatelessWidget {
  final String label;
  final String value;
  final bool filled;
  final bool mono;
  final Color color;
  final IconData? leadingIcon;
  final IconData? trailingIcon;
  final Color? trailingIconColor;
  final VoidCallback? onTrailingTap;
  final Widget? trailingBadge;
  const MerchantField(
    this.label,
    this.value, {
    super.key,
    this.filled = false,
    this.mono = false,
    this.color = merchantInk,
    this.leadingIcon,
    this.trailingIcon,
    this.trailingIconColor,
    this.onTrailingTap,
    this.trailingBadge,
  });
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: filled ? const EdgeInsets.all(13) : EdgeInsets.zero,
    decoration: BoxDecoration(
      color: filled ? merchantTintColor(context) : null,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        merchantText(label, size: 11, color: merchantMuted),
        const SizedBox(height: 6),
        if (trailingBadge != null)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (leadingIcon != null) ...[
                    Icon(leadingIcon, size: 15, color: merchantMuted),
                    const SizedBox(width: 6),
                  ],
                  Flexible(
                    child: merchantText(
                      value,
                      size: 13,
                      color: color,
                      mono: mono,
                    ),
                  ),
                ],
              ),
              trailingBadge!,
            ],
          )
        else
          Row(
            children: [
              if (leadingIcon != null) ...[
                Icon(leadingIcon, size: 15, color: merchantMuted),
                const SizedBox(width: 6),
              ],
              Expanded(
                child: merchantText(value, size: 13, color: color, mono: mono),
              ),
              if (trailingIcon != null) ...[
                const SizedBox(width: 6),
                if (onTrailingTap != null)
                  InkWell(
                    onTap: onTrailingTap,
                    borderRadius: BorderRadius.circular(4),
                    child: Padding(
                      padding: const EdgeInsets.all(2),
                      child: Icon(
                        trailingIcon,
                        size: 15,
                        color: trailingIconColor ?? merchantMuted,
                      ),
                    ),
                  )
                else
                  Icon(
                    trailingIcon,
                    size: 15,
                    color: trailingIconColor ?? merchantMuted,
                  ),
              ],
            ],
          ),
      ],
    ),
  );
}

class MerchantMetricCard extends StatelessWidget {
  final String title;
  final String value;
  final String note;
  final IconData icon;
  final IconData? trendIcon;
  final Color color;
  final bool bottomAccentBar;
  const MerchantMetricCard({
    super.key,
    required this.title,
    required this.value,
    required this.note,
    required this.icon,
    this.trendIcon,
    this.color = merchantBlue,
    this.bottomAccentBar = false,
  });

  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(8),
    child: Stack(
      children: [
        MerchantPanel(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: merchantText(
                      title,
                      size: 11,
                      color: merchantMuted,
                      weight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 8),
                  MerchantIconTile(icon, color: color),
                ],
              ),
              const SizedBox(height: 6),
              merchantText(
                value,
                size: 28,
                color: color == merchantBlue
                    ? (Theme.of(context).brightness == Brightness.dark
                        ? const Color(0xFFF8FAFC)
                        : merchantInk)
                    : color,
                mono: true,
                weight: FontWeight.w700,
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (trendIcon != null) ...[
                      Icon(trendIcon, size: 12, color: color),
                      const SizedBox(width: 4),
                    ],
                    Flexible(
                      child: merchantText(
                        note,
                        size: 10,
                        color: color,
                        weight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Positioned(
          right: -18,
          bottom: -18,
          child: IgnorePointer(
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .05),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
        if (bottomAccentBar)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(height: 3, color: color),
          ),
      ],
    ),
  );
}

class MerchantShortcutCard extends StatelessWidget {
  final String title;
  final String description;
  final String badge;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;
  const MerchantShortcutCard({
    super.key,
    required this.title,
    required this.description,
    required this.badge,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: MerchantPanel(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                MerchantIconTile(icon, color: color, size: 32),
                const Spacer(),
                Flexible(
                  flex: 4,
                  child: MerchantBadge(badge, color: color, dot: false),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: merchantText(
                    title,
                    size: 13,
                    weight: FontWeight.w600,
                    color: merchantNavy,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(Icons.arrow_forward, size: 15, color: merchantBlue),
              ],
            ),
            const SizedBox(height: 6),
            merchantText(description, size: 11, color: merchantMuted),
          ],
        ),
      ),
    ),
  );
}

class MerchantGrid extends StatelessWidget {
  final List<Widget> children;
  final int columns;
  final double minWidth;
  final double gap;
  const MerchantGrid({
    super.key,
    required this.children,
    this.columns = 2,
    this.minWidth = 210,
    this.gap = 20,
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final count = ((constraints.maxWidth + gap) / (minWidth + gap))
          .floor()
          .clamp(1, columns);
      final width = (constraints.maxWidth - gap * (count - 1)) / count;
      return Wrap(
        spacing: gap,
        runSpacing: gap,
        children: children
            .map((child) => SizedBox(width: width, child: child))
            .toList(),
      );
    },
  );
}

class MerchantColumns extends StatelessWidget {
  final Widget left;
  final Widget right;
  final int leftFlex;
  final int rightFlex;
  const MerchantColumns({
    super.key,
    required this.left,
    required this.right,
    this.leftFlex = 7,
    this.rightFlex = 5,
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 900) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [left, const SizedBox(height: 24), right],
        );
      }
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(flex: leftFlex, child: left),
          const SizedBox(width: 24),
          Expanded(flex: rightFlex, child: right),
        ],
      );
    },
  );
}

class MerchantFilter extends StatelessWidget {
  final String label;
  final IconData icon;
  final double width;
  final VoidCallback? onTap;
  const MerchantFilter(
    this.label, {
    super.key,
    this.icon = Icons.keyboard_arrow_down,
    this.width = 166,
    this.onTap,
  });
  @override
  Widget build(BuildContext context) {
    final content = Container(
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: merchantTintColor(context),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: merchantInkColor(context)),
            ),
          ),
          Icon(icon, size: 16, color: merchantMuted),
        ],
      ),
    );
    if (onTap == null) return content;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: content,
    );
  }
}

class MerchantSearchField extends StatelessWidget {
  final TextEditingController controller;
  final String hintText;
  final double width;
  final ValueChanged<String>? onChanged;
  final VoidCallback? onClear;

  const MerchantSearchField({
    super.key,
    required this.controller,
    this.hintText = 'Tìm kiếm Merchant theo mã, tên, email...',
    this.width = 290,
    this.onChanged,
    this.onClear,
  });

  @override
  Widget build(BuildContext context) => Container(
    width: width,
    height: 38,
    padding: const EdgeInsets.symmetric(horizontal: 12),
    decoration: BoxDecoration(
      color: merchantTintColor(context),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            style: TextStyle(fontSize: 11, color: merchantInkColor(context)),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: const TextStyle(fontSize: 11, color: merchantMuted),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ),
        if (controller.text.isNotEmpty && onClear != null)
          InkWell(
            onTap: onClear,
            child: const Icon(Icons.close, size: 15, color: merchantMuted),
          )
        else
          const Icon(Icons.search, size: 16, color: merchantMuted),
      ],
    ),
  );
}

class MerchantFilterOption<T> {
  final T value;
  final String label;
  const MerchantFilterOption({required this.value, required this.label});
}

class MerchantDropdownFilter<T> extends StatelessWidget {
  final String label;
  final T value;
  final List<MerchantFilterOption<T>> options;
  final ValueChanged<T> onSelected;
  final IconData icon;
  final double width;

  const MerchantDropdownFilter({
    super.key,
    required this.label,
    required this.value,
    required this.options,
    required this.onSelected,
    this.icon = Icons.keyboard_arrow_down,
    this.width = 166,
  });

  @override
  Widget build(BuildContext context) => PopupMenuButton<T>(
    tooltip: label,
    onSelected: onSelected,
    offset: const Offset(0, 38),
    itemBuilder: (context) => [
      for (final opt in options)
        PopupMenuItem<T>(
          value: opt.value,
          height: 36,
          child: Row(
            children: [
              Icon(
                opt.value == value ? Icons.check : null,
                size: 14,
                color: merchantBlue,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  opt.label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: opt.value == value
                        ? FontWeight.w600
                        : FontWeight.w400,
                    color: opt.value == value
                        ? (_isMerchantDark(context)
                            ? const Color(0xFF60A5FA)
                            : merchantBlue)
                        : merchantInkColor(context),
                  ),
                ),
              ),
            ],
          ),
        ),
    ],
    child: Container(
      width: width,
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: merchantTintColor(context),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11, color: merchantInkColor(context)),
            ),
          ),
          Icon(icon, size: 16, color: merchantMuted),
        ],
      ),
    ),
  );
}

class MerchantPagination extends StatelessWidget {
  final String label;
  final String lastPage;
  final int currentPage;
  final int totalPages;
  final ValueChanged<int>? onPageChanged;
  const MerchantPagination(
    this.label, {
    super.key,
    this.lastPage = '128',
    this.currentPage = 1,
    this.totalPages = 1,
    this.onPageChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = _isMerchantDark(context);
    final footerBg = isDark
        ? const Color(0xFF0F172A).withValues(alpha: .6)
        : merchantTint.withValues(alpha: .6);
    final inactivePageBg = isDark ? const Color(0xFF1E293B) : Colors.white;

    if (onPageChanged == null) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
        color: footerBg,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 20,
          runSpacing: 12,
          children: [
            merchantText(label, size: 11, color: merchantMuted),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final page in ['‹', '1', '2', '3', '…', lastPage, '›'])
                  Container(
                    width: 30,
                    height: 30,
                    margin: const EdgeInsets.only(left: 4),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: page == '1' ? merchantBlue : inactivePageBg,
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: merchantText(
                      page,
                      size: 11,
                      color: page == '1' ? Colors.white : merchantInk,
                    ),
                  ),
              ],
            ),
          ],
        ),
      );
    }

    final safeTotal = totalPages < 1 ? 1 : totalPages;
    final safeCurrent = currentPage.clamp(1, safeTotal);
    final pageNumbers = <int>[];
    for (var p = 1; p <= safeTotal; p++) {
      if (p == 1 || p == safeTotal || (p - safeCurrent).abs() <= 1) {
        pageNumbers.add(p);
      }
    }

    final pageWidgets = <Widget>[];
    pageWidgets.add(
      _pageButton(
        text: '‹',
        active: false,
        enabled: safeCurrent > 1,
        inactiveBg: inactivePageBg,
        onTap: () => onPageChanged!(safeCurrent - 1),
      ),
    );

    int? prev;
    for (final p in pageNumbers) {
      if (prev != null && p - prev > 1) {
        pageWidgets.add(
          _pageButton(
            text: '…',
            active: false,
            enabled: false,
            inactiveBg: inactivePageBg,
          ),
        );
      }
      pageWidgets.add(
        _pageButton(
          text: '$p',
          active: p == safeCurrent,
          enabled: p != safeCurrent,
          inactiveBg: inactivePageBg,
          onTap: () => onPageChanged!(p),
        ),
      );
      prev = p;
    }

    pageWidgets.add(
      _pageButton(
        text: '›',
        active: false,
        enabled: safeCurrent < safeTotal,
        inactiveBg: inactivePageBg,
        onTap: () => onPageChanged!(safeCurrent + 1),
      ),
    );

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      color: footerBg,
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 20,
        runSpacing: 12,
        children: [
          merchantText(label, size: 11, color: merchantMuted),
          Row(mainAxisSize: MainAxisSize.min, children: pageWidgets),
        ],
      ),
    );
  }

  Widget _pageButton({
    required String text,
    required bool active,
    required bool enabled,
    required Color inactiveBg,
    VoidCallback? onTap,
  }) {
    final box = Container(
      width: 30,
      height: 30,
      margin: const EdgeInsets.only(left: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: active ? merchantBlue : inactiveBg,
        borderRadius: BorderRadius.circular(4),
      ),
      child: merchantText(
        text,
        size: 11,
        color: active
            ? Colors.white
            : enabled
            ? merchantInk
            : merchantMuted,
      ),
    );
    if (!enabled || onTap == null) return box;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(4),
      child: box,
    );
  }
}

class MerchantNotice extends StatelessWidget {
  final String title;
  final String text;
  final IconData icon;
  final Widget? trailing;
  const MerchantNotice(
    this.title,
    this.text, {
    super.key,
    this.icon = Icons.info_outline,
    this.trailing,
  });
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      color: _isMerchantDark(context)
          ? merchantBlue.withValues(alpha: 0.16)
          : const Color(0xFFEAF0FD),
      borderRadius: BorderRadius.circular(6),
    ),
    child: Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 12,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            MerchantIconTile(icon),
            const SizedBox(width: 14),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  merchantText(
                    title,
                    size: 12,
                    color: merchantNavy,
                    weight: FontWeight.w600,
                  ),
                  const SizedBox(height: 4),
                  merchantText(text, size: 12, color: merchantMuted),
                ],
              ),
            ),
          ],
        ),
        ?trailing,
      ],
    ),
  );
}

class MerchantTable extends StatelessWidget {
  final List<String> headings;
  final List<List<Widget>> rows;
  final List<double> widths;
  final ValueChanged<int>? onRowTap;
  final int? selectedRow;
  final List<Color?>? rowColors;
  final List<String?>? sortKeys;
  final List<String>? defaultSortDirs;
  final String? sortBy;
  final String? sortDir;
  final void Function(String sortBy, String sortDir)? onSortChanged;
  const MerchantTable({
    super.key,
    required this.headings,
    required this.rows,
    required this.widths,
    this.onRowTap,
    this.selectedRow,
    this.rowColors,
    this.sortKeys,
    this.defaultSortDirs,
    this.sortBy,
    this.sortDir,
    this.onSortChanged,
  });
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final isDark = _isMerchantDark(context);
      final minWidth = widths.fold<double>(0, (sum, width) => sum + width);
      final tableWidth = constraints.maxWidth > minWidth
          ? constraints.maxWidth
          : minWidth;
      Widget row(List<Widget> cells, {bool header = false}) => Padding(
        padding: EdgeInsets.symmetric(vertical: header ? 13 : 19),
        child: Row(
          children: [
            for (var i = 0; i < cells.length; i++)
              SizedBox(
                width: widths[i] * tableWidth / minWidth,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: cells[i],
                ),
              ),
          ],
        ),
      );
      Widget buildHeaderCell(int index) {
        final title = headings[index];
        final key =
            (sortKeys != null && index < sortKeys!.length) ? sortKeys![index] : null;
        if (key == null || onSortChanged == null) {
          return merchantText(
            title,
            size: 10,
            color: merchantNavy,
            weight: FontWeight.w600,
          );
        }
        final isSorted = sortBy == key;
        final isAsc = (sortDir ?? 'desc').toLowerCase() == 'asc';
        final defaultDir =
            (defaultSortDirs != null && index < defaultSortDirs!.length)
                ? defaultSortDirs![index]
                : 'desc';
        final nextDir = isSorted ? (isAsc ? 'desc' : 'asc') : defaultDir;
        final activeColor = isDark ? const Color(0xFF60A5FA) : merchantBlue;
        final tooltipMsg = isSorted
            ? (isAsc
                ? 'Đang sắp xếp tăng dần — bấm để đổi sang giảm dần'
                : 'Đang sắp xếp giảm dần — bấm để đổi sang tăng dần')
            : 'Bấm để sắp xếp theo $title';
        return Tooltip(
          message: tooltipMsg,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: GestureDetector(
              key: ValueKey('merchant_table_sort_header_$key'),
              behavior: HitTestBehavior.opaque,
              onTap: () => onSortChanged!(key, nextDir),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
                    child: merchantText(
                      title,
                      size: 10,
                      color: isSorted ? activeColor : merchantNavy,
                      weight: isSorted ? FontWeight.w700 : FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    isSorted
                        ? (isAsc
                            ? Icons.arrow_upward_rounded
                            : Icons.arrow_downward_rounded)
                        : Icons.unfold_more_rounded,
                    size: 14,
                    color: isSorted ? activeColor : merchantMuted,
                  ),
                ],
              ),
            ),
          ),
        );
      }
      Color resolveRowColor(int i) {
        if (selectedRow == i) {
          return isDark
              ? merchantBlue.withValues(alpha: 0.22)
              : const Color(0xFFEAF1FF);
        }
        final custom = (rowColors != null && i < rowColors!.length)
            ? rowColors![i]
            : null;
        if (custom != null) {
          if (isDark) {
            if (custom == const Color(0xFFFFFBF0)) {
              return merchantAmber.withValues(alpha: 0.12);
            }
            if (custom == const Color(0xFFFFF5F5)) {
              return merchantRed.withValues(alpha: 0.12);
            }
          }
          return custom;
        }
        return isDark ? const Color(0xFF1E293B) : Colors.white;
      }

      return SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: SizedBox(
          width: tableWidth,
          child: Column(
            children: [
              Container(
                color: merchantTintColor(context),
                child: row(
                  List.generate(headings.length, buildHeaderCell),
                  header: true,
                ),
              ),
              for (var i = 0; i < rows.length; i++)
                Material(
                  color: resolveRowColor(i),
                  child: InkWell(
                    onTap: onRowTap == null ? null : () => onRowTap!(i),
                    hoverColor: isDark
                        ? const Color(0xFF334155)
                        : merchantTint,
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: merchantBorderColor(context)),
                        ),
                      ),
                      child: row(rows[i]),
                    ),
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}
