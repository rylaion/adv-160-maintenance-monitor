import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/database/app_database.dart';
import '../../../core/database/seed/honda_service_specs_seed.dart';
import '../../../shared/providers/providers.dart';

class ServiceSpecsRepository {
  ServiceSpecsRepository(this._db);

  final AppDatabase _db;

  /// Watch all verified Honda ADV160 Workshop Manual specifications with
  /// optional search query, category, and specType (`STANDARD` | `SERVICE_LIMIT` | `TORQUE`).
  Stream<List<ServiceSpecificationRow>> watchSpecs({
    String? query,
    String? category,
    String? specType,
  }) {
    final q = _db.select(_db.serviceSpecifications);

    if (category != null && category.isNotEmpty && category != 'All') {
      q.where((t) => t.category.equals(category));
    }

    if (specType != null && specType.isNotEmpty && specType != 'ALL') {
      q.where((t) => t.specType.equals(specType));
    }

    if (query != null && query.trim().isNotEmpty) {
      final clean = query.trim().toLowerCase();
      q.where((t) =>
          t.componentName.lower().like('%$clean%') |
          t.category.lower().like('%$clean%') |
          t.standardValue.lower().like('%$clean%') |
          t.serviceLimit.lower().like('%$clean%') |
          t.remarks.lower().like('%$clean%') |
          t.manualSection.lower().like('%$clean%'));
    }

    q.orderBy([
      (t) => OrderingTerm.asc(t.id),
    ]);

    return q.watch();
  }

  /// Watch specifications, wear limits, and torque values linked to a specific
  /// maintenance item (e.g. `'Engine Oil'`, `'Drive Belt'`, `'Brake System'`).
  Stream<List<ServiceSpecificationRow>> watchSpecsForMaintenanceItem(
      String itemName) {
    final q = _db.select(_db.serviceSpecifications)
      ..where((t) => t.maintenanceItemName.equals(itemName))
      ..orderBy([(t) => OrderingTerm.asc(t.id)]);
    return q.watch();
  }

  List<String> get orderedCategories => HondaServiceSpecsSeed.categories;
}

final serviceSpecsRepositoryProvider = Provider<ServiceSpecsRepository>((ref) {
  return ServiceSpecsRepository(ref.watch(appDatabaseProvider));
});

final itemServiceSpecsProvider =
    StreamProvider.family<List<ServiceSpecificationRow>, String>(
        (ref, itemName) {
  return ref
      .watch(serviceSpecsRepositoryProvider)
      .watchSpecsForMaintenanceItem(itemName);
});
