import 'package:drift/drift.dart';

/// Verified Honda ADV160 Workshop Manual technical specifications, service
/// limits, and tightening torque values.
///
/// Primary source: Official Honda ADV160 Special Service Manual (AHASS / IN & PH),
/// Sections 1-6 through 1-15 and 2-39.
@DataClassName('ServiceSpecificationRow')
@TableIndex(name: 'idx_service_specs_category', columns: {#category})
@TableIndex(name: 'idx_service_specs_type', columns: {#specType})
@TableIndex(name: 'idx_service_specs_item', columns: {#maintenanceItemName})
class ServiceSpecifications extends Table {
  @override
  String get tableName => 'service_specifications';

  IntColumn get id => integer().autoIncrement()();
  TextColumn get specKey => text().withLength(min: 1, max: 100).unique()();

  /// One of the 13 organized ADV160 technical categories (e.g. 'Engine',
  /// 'Cylinder Head and Valves', 'Transmission / CVT', 'Braking System', etc.).
  TextColumn get category => text().withLength(min: 1, max: 80)();

  /// STANDARD | SERVICE_LIMIT | TORQUE
  TextColumn get specType => text().withLength(min: 1, max: 20)();

  /// Component or fastener name as specified in the workshop manual.
  TextColumn get componentName => text().withLength(min: 1, max: 160)();

  /// Factory standard specification with metric unit (e.g. '24.2 mm', '0.75 L').
  TextColumn get standardValue => text().nullable()();

  /// Allowable wear/service limit with metric unit (e.g. '23.2 mm', '3.5 mm').
  TextColumn get serviceLimit => text().nullable()();

  /// Tightening torque value in N·m (for TORQUE rows).
  RealColumn get torqueValue => real().nullable()();

  /// Number of fasteners (for TORQUE rows).
  IntColumn get fastenerQty => integer().nullable()();

  /// Thread diameter in mm (for TORQUE rows).
  IntColumn get threadDiameterMm => integer().nullable()();

  /// Primary metric unit (mm, N·m, kPa, °C, L, cm³, Ω, V, etc.).
  TextColumn get unit => text().nullable()();

  /// Special installation or inspection remarks from the manual.
  TextColumn get remarks => text().nullable()();

  /// Official manual section reference (e.g. '1-7', '1-8', '1-11', '2-39').
  TextColumn get manualSection => text().withLength(min: 1, max: 20)();

  /// 1-based page number in the Workshop Manual PDF.
  IntColumn get pdfPage => integer()();

  /// Source document citation.
  TextColumn get sourceDocument => text().withLength(min: 1, max: 160)();

  /// Optional link to a `maintenance_items.name` for contextual display inside
  /// Maintenance Item Detail screens.
  TextColumn get maintenanceItemName => text().nullable()();
}
