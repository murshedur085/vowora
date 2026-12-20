import 'package:flutter/material.dart';

import '../core/theme/studio_theme.dart';

enum WeddingPaymentCategory {
  card('Card', Icons.credit_card_outlined),
  mobileBanking('Mobile Banking', Icons.phone_android_rounded),
  netBanking('Net Banking', Icons.account_balance_outlined);

  const WeddingPaymentCategory(this.label, this.icon);

  final String label;
  final IconData icon;
}

class WeddingPaymentMethodPicker extends StatelessWidget {
  const WeddingPaymentMethodPicker({
    super.key,
    this.selected,
    required this.onSelected,
  });

  final WeddingPaymentCategory? selected;
  final ValueChanged<WeddingPaymentCategory> onSelected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: StudioTheme.card(
        fill: StudioTheme.weddingSurface,
        outline: StudioTheme.weddingBorder,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Payment Method',
            style: StudioTheme.heading(StudioTheme.weddingInk, size: 17),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final category in WeddingPaymentCategory.values) ...[
                if (category != WeddingPaymentCategory.card)
                  const SizedBox(width: 6),
                Expanded(
                  child: WeddingPaymentOption(
                    label: category.label,
                    icon: category.icon,
                    selected: category == selected,
                    onTap: () => onSelected(category),
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class WeddingPaymentOption extends StatelessWidget {
  const WeddingPaymentOption({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
    this.detail,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;
  final String? detail;

  @override
  Widget build(BuildContext context) {
    final foreground = selected
        ? StudioTheme.weddingAccent
        : StudioTheme.weddingInk;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? StudioTheme.weddingTint : StudioTheme.weddingSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(
            color: selected
                ? StudioTheme.weddingAccent
                : StudioTheme.weddingBorder,
            width: selected ? 1.5 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: 74,
              minWidth: double.infinity,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    selected ? Icons.check_circle_rounded : icon,
                    size: 18,
                    color: foreground,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: StudioTheme.body(
                      foreground,
                      size: 11,
                    ).copyWith(fontWeight: FontWeight.w700),
                  ),
                  if (detail != null)
                    Text(
                      detail!,
                      textAlign: TextAlign.center,
                      style: StudioTheme.body(foreground, size: 12),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
