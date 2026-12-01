import 'package:adv_mon/core/database/app_database.dart';
import 'package:adv_mon/core/database/seed/honda_service_specs_seed.dart';
import 'package:adv_mon/features/components/domain/component_models.dart';
import 'package:adv_mon/features/maintenance/data/service_specs_repository.dart';
import 'package:adv_mon/features/parts_catalog/data/parts_catalog_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late ServiceSpecsRepository specsRepo;
  late PartsCatalogRepository partsRepo;

  setUp(() {
    db = AppDatabase.inMemory();
    specsRepo = ServiceSpecsRepository(db);
    partsRepo = PartsCatalogRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  group('Honda ADV160 Workshop Manual Service Specifications (v11)', () {
    test('Seeds all 13 categories with verified manual citations', () async {
      final allSpecs = await specsRepo.watchSpecs().first;
      expect(allSpecs.length, greaterThanOrEqualTo(85));

      final seededCats = allSpecs.map((s) => s.category).toSet();
      for (final cat in HondaServiceSpecsSeed.categories) {
        expect(seededCats, contains(cat),
            reason: 'Missing specification category: $cat');
      }

      for (final s in allSpecs) {
        expect(s.manualSection.trim(), isNotEmpty);
        expect(s.pdfPage, greaterThan(0));
      }
    });

    test('Verifies critical service limits and torque values', () async {
      final allSpecs = await specsRepo.watchSpecs().first;
      final byKey = {for (final s in allSpecs) s.specKey: s};

      // Service Limits
      expect(byKey['cvt_drive_belt_width']?.standardValue, '24.2 mm');
      expect(byKey['cvt_drive_belt_width']?.serviceLimit, '23.2 mm');
      expect(byKey['cvt_drive_belt_width']?.manualSection, '1-8');

      expect(byKey['cvt_clutch_shoe_lining']?.serviceLimit, '2.0 mm');
      expect(byKey['brk_front_disc_thickness']?.serviceLimit, '3.5 mm');
      expect(byKey['brk_rear_disc_thickness']?.serviceLimit, '4.0 mm');
      expect(byKey['pc_crankshaft_runout']?.serviceLimit,
          '(L) 0.05 mm, (R) 0.05 mm');
      expect(byKey['pc_crankshaft_runout']?.manualSection, '2-39');
      expect(byKey['susp_fork_spring_free_length']?.serviceLimit, '286.3 mm');

      // Torque Specifications
      expect(byKey['torque_engine_oil_drain_bolt']?.torqueValue, 24.0);
      expect(byKey['torque_drive_pulley_face_nut']?.torqueValue, 59.0);
      expect(byKey['torque_clutch_outer_nut']?.torqueValue, 49.0);
      expect(byKey['torque_rear_axle_nut']?.torqueValue, 118.0);
      expect(byKey['torque_front_axle_nut']?.torqueValue, 59.0);
      expect(byKey['torque_spark_plug']?.torqueValue, 16.0);
      expect(byKey['torque_o2_sensor']?.torqueValue, 25.0);
      expect(byKey['torque_fr_caliper_mounting_bolt']?.torqueValue, 30.0);
    });

    test('Contextual lookup links specs to maintenance items', () async {
      final oilSpecs =
          await specsRepo.watchSpecsForMaintenanceItem('Engine Oil').first;
      expect(
        oilSpecs.any((s) => s.specKey == 'torque_engine_oil_drain_bolt'),
        isTrue,
      );
      expect(
        oilSpecs.any((s) => s.specKey == 'lub_engine_oil_capacity'),
        isTrue,
      );

      final beltSpecs =
          await specsRepo.watchSpecsForMaintenanceItem('Drive Belt').first;
      expect(
        beltSpecs.any((s) => s.specKey == 'cvt_drive_belt_width'),
        isTrue,
      );
      expect(
        beltSpecs.any((s) => s.specKey == 'torque_drive_pulley_face_nut'),
        isTrue,
      );
    });
  });

  group('Parts Catalogue Maintenance Priority Classification', () {
    test('Preserves all 636 unique OEM parts and classifies priority tiers',
        () async {
      final allParts = await partsRepo.watchParts().first;
      expect(allParts.length, 636);

      final belt = await partsRepo.getPartByPartNumber('23100-K1Z-N21');
      expect(belt?.maintenancePriority, 'Essential');

      final frPads = await partsRepo.getPartByPartNumber('06455-K84-902');
      expect(frPads?.maintenancePriority, 'Essential');

      final batteryCover = await partsRepo.getPartByPartNumber('81322-K1Z-J10');
      expect(batteryCover?.maintenancePriority, 'Low Priority');

      final serviceable =
          await partsRepo.watchParts(priority: 'Serviceable').first;
      expect(
        serviceable.every((p) => p.maintenancePriority != 'Low Priority'),
        isTrue,
      );
      expect(serviceable.length, lessThan(allParts.length));
      expect(serviceable.length, greaterThan(300));
    });
  });

  group('ComponentSpecDefinition Workshop Manual Evaluation', () {
    test('Evaluates Drive Belt and Front Brake Disc wear limits accurately',
        () {
      final beltDef = ComponentSpecDefinition.catalog
          .firstWhere((c) => c.specKey == 'drive_belt_width');
      expect(beltDef.isHondaVerified, isTrue);
      expect(beltDef.hondaStandard, 24.2);
      expect(beltDef.hondaServiceLimit, 23.2);

      final wornBelt = EvaluatedComponentSpec.evaluate(
        definition: beltDef,
        itemMeasurements: [
          ComponentMeasurement(
            id: 1,
            motorcycleId: 1,
            itemId: 1,
            measuredDate: DateTime(2026, 1, 1),
            measurementType: MeasurementType.thicknessMm,
            unit: 'mm',
            value: 23.2,
          ),
        ],
      );
      expect(wornBelt.status, ComponentSpecStatus.replace);

      final discDef = ComponentSpecDefinition.catalog
          .firstWhere((c) => c.specKey == 'front_brake_disc');
      expect(discDef.isHondaVerified, isTrue);
      expect(discDef.hondaServiceLimit, 3.5);

      final midWearDisc = EvaluatedComponentSpec.evaluate(
        definition: discDef,
        itemMeasurements: [
          ComponentMeasurement(
            id: 2,
            motorcycleId: 1,
            itemId: 2,
            measuredDate: DateTime(2026, 1, 1),
            measurementType: MeasurementType.discThicknessMm,
            position: 'FRONT',
            unit: 'mm',
            value: 3.7,
          ),
        ],
      );
      expect(midWearDisc.status, ComponentSpecStatus.monitor);

      // Front brake pad numeric limit is NOT specified in manual
      final padDef = ComponentSpecDefinition.catalog
          .firstWhere((c) => c.specKey == 'front_brake_pad');
      expect(padDef.isHondaVerified, isFalse);
      expect(padDef.hondaServiceLimit, isNull);
    });
  });
}
