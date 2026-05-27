import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_debug_dashboard/flutter_debug_dashboard.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DebugDashboardController', () {
    test('does not collect when collection is disabled', () {
      final controller = DebugDashboardController(
        config: const DebugDashboardConfig(collectEnabled: false),
      );

      controller.registerModule(DebugModule(id: 'cache', title: 'Cache'));
      controller.addRecord(
        DebugRecord(
          moduleId: 'cache',
          type: DebugRecordType.event,
          title: 'ignored',
        ),
      );

      expect(controller.modules, isEmpty);
      expect(controller.recordsFor('cache'), isEmpty);
    });

    test('keeps records within module limit', () {
      final controller = DebugDashboardController(
        config: const DebugDashboardConfig(maxRecordsPerModule: 2),
      );
      controller.registerModule(DebugModule(id: 'cache', title: 'Cache'));

      controller.addRecord(
        DebugRecord(
          moduleId: 'cache',
          type: DebugRecordType.event,
          title: 'first',
        ),
      );
      controller.addRecord(
        DebugRecord(
          moduleId: 'cache',
          type: DebugRecordType.event,
          title: 'second',
        ),
      );
      controller.addRecord(
        DebugRecord(
          moduleId: 'cache',
          type: DebugRecordType.event,
          title: 'third',
        ),
      );

      final records = controller.recordsFor('cache');
      expect(records, hasLength(2));
      expect(records.first.title, 'second');
      expect(records.last.title, 'third');
    });

    test('masks values before storing records', () {
      final controller = DebugDashboardController(
        config: DebugDashboardConfig(
          maskValue: (key, value) => key == 'token' ? '<masked>' : value,
        ),
      );

      controller.addRecord(
        DebugRecord(
          moduleId: 'network',
          type: DebugRecordType.event,
          title: 'request',
          summary: const <String, Object?>{'token': 'secret'},
          rawData: const <String, Object?>{
            'headers': <String, Object?>{'token': 'secret'},
          },
        ),
      );

      final record = controller.recordsFor('network').single;
      expect(record.summary['token'], '<masked>');
      expect(
        (record.rawData! as Map<String, Object?>)['headers'],
        <String, Object?>{'token': '<masked>'},
      );
    });

    test('clearModule clears records and resets status', () {
      final controller = DebugDashboardController();
      controller.registerModule(DebugModule(id: 'module', title: 'Module'));
      controller.addRecord(
        DebugRecord(
          moduleId: 'module',
          type: DebugRecordType.error,
          level: DebugRecordLevel.error,
          title: 'error',
        ),
      );

      expect(controller.errorCountFor('module'), 1);
      expect(controller.modules.single.status, DebugModuleStatus.error);

      controller.clearModule('module');

      expect(controller.recordsFor('module'), isEmpty);
      expect(controller.modules.single.status, DebugModuleStatus.normal);
    });

    test('restores modules and records from local storage', () async {
      final storage = _MemoryDebugDashboardStorage();
      final snapshot = DebugDashboardSnapshot(
        createdAt: DateTime(2026),
        modules: <DebugModule>[DebugModule(id: 'cache', title: 'Cache')],
        recordsByModule: <String, List<DebugRecord>>{
          'cache': <DebugRecord>[
            DebugRecord(
              id: 'record-1',
              moduleId: 'cache',
              type: DebugRecordType.event,
              title: 'persisted',
            ),
          ],
        },
      );
      await storage.write('debug_snapshot', jsonEncode(snapshot.toJson()));

      final controller = DebugDashboardController(
        config: DebugDashboardConfig(
          storage: storage,
          storageKey: 'debug_snapshot',
        ),
      );
      await controller.restore();

      expect(controller.modules.single.title, 'Cache');
      expect(controller.recordsFor('cache').single.title, 'persisted');
    });

    test('persists modules and records to local storage', () async {
      final storage = _MemoryDebugDashboardStorage();
      final controller = DebugDashboardController(
        config: DebugDashboardConfig(
          storage: storage,
          storageKey: 'debug_snapshot',
        ),
      );

      controller.registerModule(DebugModule(id: 'cache', title: 'Cache'));
      controller.addRecord(
        DebugRecord(
          moduleId: 'cache',
          type: DebugRecordType.event,
          title: 'stored',
        ),
      );
      await controller.persist();

      final encoded = await storage.read('debug_snapshot');
      final decoded = jsonDecode(encoded!) as Map<String, Object?>;
      final restored = DebugDashboardSnapshot.fromJson(decoded);

      expect(restored.modules.single.title, 'Cache');
      expect(restored.recordsByModule['cache']!.single.title, 'stored');
    });

    test('keeps restored data when registering runtime actions', () async {
      final storage = _MemoryDebugDashboardStorage();
      final snapshot = DebugDashboardSnapshot(
        createdAt: DateTime(2026),
        modules: <DebugModule>[
          DebugModule(
            id: 'cache',
            title: 'Cached title',
            summary: const <String, Object?>{'files': 2},
          ),
        ],
        recordsByModule: const <String, List<DebugRecord>>{},
      );
      await storage.write('debug_snapshot', jsonEncode(snapshot.toJson()));

      final controller = DebugDashboardController(
        config: DebugDashboardConfig(
          storage: storage,
          storageKey: 'debug_snapshot',
        ),
      );
      await controller.restore();
      controller.registerModule(
        DebugModule(
          id: 'cache',
          title: 'Cache',
          actions: <DebugAction>[
            DebugAction(id: 'clear', title: 'Clear', onInvoke: (_) async {}),
          ],
        ),
      );

      final module = controller.modules.single;
      expect(module.title, 'Cache');
      expect(module.summary, <String, Object?>{'files': 2});
      expect(module.actions.single.id, 'clear');
    });

    test('updates module details independently from records', () {
      final controller = DebugDashboardController(
        config: const DebugDashboardConfig(localStorageEnabled: false),
      );

      controller.updateModuleDetail(
        'cache',
        detailId: 'default',
        title: 'nady_cache_manager',
        summaryKey: 'nady_cache_manager',
        imageUrlKey: 'url',
        summaryFields: const <String>['url'],
        records: <Map<String, Object?>>[
          <String, Object?>{'url': 'https://example.com/a.png'},
        ],
        fields: const <String>['url'],
      );

      final detail = controller.detailFor('cache', 'default');
      expect(detail, isNotNull);
      expect(detail!.summaryKey, 'nady_cache_manager');
      expect(detail.imageUrlKey, 'url');
      expect(detail.summaryFields, const <String>['url']);
      expect(detail.records.single['url'], 'https://example.com/a.png');
      expect(controller.recordsFor('cache'), isEmpty);
    });
  });

  group('debug formatters', () {
    test('formats byte values with readable units', () {
      expect(
        formatDebugDisplayValue(1572864, key: 'totalSizeBytes'),
        '1.5 MB (1,572,864 bytes)',
      );
      expect(formatDebugDisplayValue(512, key: 'totalSizeBytes'), '512 B');
      expect(formatDebugDisplayValue(8, key: 'fileCount'), '8');
    });
  });

  group('DebugDashboardPage', () {
    testWidgets('confirms before clearing all debug data', (tester) async {
      final controller = DebugDashboardController(
        config: const DebugDashboardConfig(localStorageEnabled: false),
      );
      controller.registerModule(DebugModule(id: 'cache', title: 'Cache'));

      await tester.pumpWidget(
        MaterialApp(home: DebugDashboardPage(controller: controller)),
      );

      await tester.tap(find.byTooltip('Clear all'));
      await tester.pumpAndSettle();

      expect(find.text('Clear debug data?'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();

      expect(controller.modules, hasLength(1));

      await tester.tap(find.byTooltip('Clear all'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear'));
      await tester.pumpAndSettle();

      expect(controller.modules, isEmpty);
    });
  });
}

class _MemoryDebugDashboardStorage extends DebugDashboardStorage {
  final Map<String, String> _values = <String, String>{};

  @override
  Future<String?> read(String key) async {
    return _values[key];
  }

  @override
  Future<void> write(String key, String value) async {
    _values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _values.remove(key);
  }
}
