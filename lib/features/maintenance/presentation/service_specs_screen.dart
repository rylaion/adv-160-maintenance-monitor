import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/seed/honda_service_specs_seed.dart';
import '../data/service_specs_repository.dart';

/// Searchable Honda ADV160 Special Service Manual reference screen showing
/// verified Service Limits, Tightening Torques, and Standard Specifications
/// organized across all 13 technical categories.
class ServiceSpecsScreen extends ConsumerStatefulWidget {
  const ServiceSpecsScreen({
    super.key,
    this.initialCategory = 'All',
    this.initialSpecType = 'ALL',
  });

  final String initialCategory;
  final String initialSpecType;

  @override
  ConsumerState<ServiceSpecsScreen> createState() => _ServiceSpecsScreenState();
}

class _ServiceSpecsScreenState extends ConsumerState<ServiceSpecsScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  late String _selectedCategory;
  late String _selectedType;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selectedCategory = widget.initialCategory;
    _selectedType = widget.initialSpecType;
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final repo = ref.watch(serviceSpecsRepositoryProvider);
    final categories = ['All', ...HondaServiceSpecsSeed.categories];

    return Scaffold(
      appBar: AppBar(
        title: const Text('ADV160 Workshop Specs'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Search torque, wear limit, valve, CVT, brake...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _query = '');
                        },
                      )
                    : null,
                filled: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16),
              ),
              onChanged: (val) => setState(() => _query = val),
            ),
          ),

          // Spec Type Filter Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (final entry in const [
                  ('ALL', 'All Specs'),
                  ('SERVICE_LIMIT', 'Service Limits'),
                  ('TORQUE', 'Torque Specs'),
                  ('STANDARD', 'Standard Specs'),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: ChoiceChip(
                      label: Text(entry.$2),
                      selected: _selectedType == entry.$1,
                      onSelected: (_) =>
                          setState(() => _selectedType = entry.$1),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 6),

          // Category Filter Row
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: categories.map((cat) {
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: FilterChip(
                    label: Text(cat),
                    selected: _selectedCategory == cat,
                    onSelected: (_) => setState(() => _selectedCategory = cat),
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),

          Expanded(
            child: StreamBuilder<List<ServiceSpecificationRow>>(
              stream: repo.watchSpecs(
                query: _query,
                category: _selectedCategory,
                specType: _selectedType,
              ),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final specs = snapshot.data ?? const [];
                if (specs.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.menu_book_outlined,
                              size: 48, color: Colors.grey),
                          const SizedBox(height: 12),
                          Text(
                            'No matching workshop specifications',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 8),
                          OutlinedButton(
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() {
                                _query = '';
                                _selectedCategory = 'All';
                                _selectedType = 'ALL';
                              });
                            },
                            child: const Text('Reset Filters'),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  itemCount: specs.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, index) =>
                      ServiceSpecTile(spec: specs[index]),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ServiceSpecTile extends StatelessWidget {
  const ServiceSpecTile({super.key, required this.spec});

  final ServiceSpecificationRow spec;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isTorque = spec.specType == 'TORQUE';
    final isLimit = spec.specType == 'SERVICE_LIMIT';

    final badgeColor = isTorque
        ? theme.colorScheme.secondaryContainer
        : isLimit
            ? theme.colorScheme.errorContainer
            : theme.colorScheme.primaryContainer;
    final badgeTextColor = isTorque
        ? theme.colorScheme.onSecondaryContainer
        : isLimit
            ? theme.colorScheme.onErrorContainer
            : theme.colorScheme.onPrimaryContainer;
    final badgeLabel = isTorque
        ? 'TORQUE'
        : isLimit
            ? 'SERVICE LIMIT'
            : 'STANDARD';

    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    spec.componentName,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    badgeLabel,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: badgeTextColor,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (isTorque && spec.torqueValue != null) ...[
              Row(
                children: [
                  Text(
                    '${_formatTorque(spec.torqueValue!)} N·m',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (spec.threadDiameterMm != null ||
                      spec.fastenerQty != null) ...[
                    const SizedBox(width: 12),
                    Text(
                      [
                        if (spec.threadDiameterMm != null)
                          'M${spec.threadDiameterMm}',
                        if (spec.fastenerQty != null)
                          'Qty: ${spec.fastenerQty}',
                      ].join(' · '),
                      style: theme.textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ] else ...[
              if (spec.standardValue != null)
                Text(
                  'Standard: ${spec.standardValue}',
                  style: theme.textTheme.bodyMedium,
                ),
              if (spec.serviceLimit != null)
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    'Service Limit: ${spec.serviceLimit}',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.error,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
            ],
            if (spec.remarks != null && spec.remarks!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text(
                spec.remarks!,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
            const SizedBox(height: 6),
            Text(
              '${spec.category} · Manual Sec. ${spec.manualSection} (PDF p. ${spec.pdfPage})',
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static String _formatTorque(double val) {
    if (val == val.roundToDouble()) return val.toInt().toString();
    return val.toString();
  }
}
