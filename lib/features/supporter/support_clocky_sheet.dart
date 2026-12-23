import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../app/theme/bento_widgets.dart';
import '../../app/theme/clocky_theme.dart';
import '../../services/supporter_service.dart';
import '../../state/clocky_controller.dart';

Future<void> showSupportClockySheet(
  BuildContext context, {
  bool fromCsvExport = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (ctx) => _SupportClockySheet(fromCsvExport: fromCsvExport),
  );
}

class _SupportClockySheet extends StatefulWidget {
  const _SupportClockySheet({required this.fromCsvExport});

  final bool fromCsvExport;

  @override
  State<_SupportClockySheet> createState() => _SupportClockySheetState();
}

class _SupportClockySheetState extends State<_SupportClockySheet> {
  late String _selectedProductId;

  @override
  void initState() {
    super.initState();
    final controller = context.read<ClockyController>();
    controller.clearSupporterMessage();
    final defaultTier = controller.supporterTiers.firstWhere(
      (t) => t.isDefault,
      orElse: () => controller.supporterTiers.first,
    );
    _selectedProductId = defaultTier.productId;
  }

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ClockyController>();
    final p = ClockyPalette.of(context);
    final tiers = controller.supporterTiers;
    final selectedTier = tiers.firstWhere(
      (t) => t.productId == _selectedProductId,
      orElse: () => tiers.first,
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: p.inkSecondary.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(18),
            child: Image.asset(
              'assets/icon/clocky_icon.png',
              width: 56,
              height: 56,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            controller.isSupporterUnlocked
                ? 'Thank You for Supporting Clocky'
                : 'Support Clocky',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            controller.isSupporterUnlocked
                ? 'Your lifetime supporter unlock is active. CSV export, import, and automatic settings restore are unlocked forever!'
                : widget.fromCsvExport
                    ? 'Clocky is completely free and ad-free. CSV export & import (with automatic settings carry-over) are included as a thank-you when you leave a one-time goodwill tip to support independent development.'
                    : 'Clocky is built by an independent developer with no ads, no tracking, and no subscriptions. Choose any one-time tip below to support development and unlock CSV export & import forever.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.4,
              color: p.inkSecondary,
            ),
          ),
          const SizedBox(height: 18),

          if (!controller.isSupporterUnlocked) ...[
            SupporterTierGrid(
              tiers: tiers,
              selectedProductId: _selectedProductId,
              onSelect: (id) => setState(() => _selectedProductId = id),
            ),
            const SizedBox(height: 10),
            Text(
              'Every tier unlocks the exact same lifetime CSV export & import — higher tiers simply leave an extra tip.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: p.inkSecondary),
            ),
            const SizedBox(height: 16),
            BorderlessPillButton(
              key: const Key('support_buy_button'),
              label: controller.isPurchasePending
                  ? 'Processing...'
                  : 'Support Clocky · ${selectedTier.displayPrice}',
              icon: controller.isPurchasePending
                  ? Icons.hourglass_top_rounded
                  : Icons.favorite_rounded,
              expanded: true,
              padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
              onPressed: controller.isPurchasePending
                  ? null
                  : () => controller.buySupporterTier(selectedTier.productId),
            ),
            const SizedBox(height: 6),
            TextButton(
              key: const Key('support_restore_button'),
              onPressed: controller.isPurchasePending
                  ? null
                  : () => controller.restoreSupporterPurchases(),
              child: Text(
                'Restore Previous Purchase',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: p.accentStrong,
                ),
              ),
            ),
          ] else ...[
            BorderlessPillButton(
              label: 'Done',
              icon: Icons.check_rounded,
              expanded: true,
              padding: const EdgeInsets.symmetric(vertical: 14),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],

          if (controller.supporterStatusMessage != null) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: p.ringTrack,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                controller.supporterStatusMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: p.inkPrimary,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 2x2 grid of selectable goodwill supporter tiers (default pre-selected).
class SupporterTierGrid extends StatelessWidget {
  const SupporterTierGrid({
    super.key,
    required this.tiers,
    required this.selectedProductId,
    required this.onSelect,
  });

  final List<SupporterTier> tiers;
  final String selectedProductId;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = ClockyPalette.of(context);
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: tiers.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.05,
      ),
      itemBuilder: (context, index) {
        final tier = tiers[index];
        final selected = tier.productId == selectedProductId;
        return GestureDetector(
          key: Key('tier_${tier.productId}'),
          onTap: () => onSelect(tier.productId),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 160),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: selected ? p.peachAccent : p.ringTrack,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  tier.displayPrice,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: selected ? p.peachAccentInk : p.inkPrimary,
                    fontFeatures: ClockyTheme.tabularFeatures,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  tier.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: selected
                        ? p.peachAccentInk.withValues(alpha: 0.85)
                        : p.inkSecondary,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
