import 'package:app/features/sync/models/mod_sync.dart';
import 'package:app/features/sync/services/conflict_resolver.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const resolver = ConflictResolver();

  test('covers all TRSP v1 conflict policies without timestamp LWW', () {
    // 1. Stale generation blocked.
    expect(
      resolver
          .evaluate(
            localGeneration: 'gen-1',
            activeGeneration: 'gen-2',
            entityType: 'daily_records',
            entityKey: '["c","2026-12-20"]',
            localAction: 'setValue',
            localPayload: const {
              'record': {'actualValue': 10},
            },
            cloudEntityType: 'daily_records',
            cloudEntityKey: '["c","2026-12-20"]',
            cloudAction: 'setValue',
            cloudPayload: const {
              'record': {'actualValue': 15},
            },
            cloudHasTombstone: false,
          )
          .action,
      ConflictAction.blockStaleGeneration,
    );

    // 2. Tombstone beats stale edit.
    expect(
      resolver
          .evaluate(
            localGeneration: 'gen-1',
            activeGeneration: 'gen-1',
            entityType: 'daily_constants',
            entityKey: 'c1',
            localAction: 'details',
            localPayload: const {
              'constant': {'name': 'Updated'},
            },
            cloudEntityType: 'daily_constants',
            cloudEntityKey: 'c1',
            cloudAction: 'delete',
            cloudPayload: null,
            cloudHasTombstone: true,
          )
          .action,
      ConflictAction.protectDeletion,
    );

    // 3. Excuse and daily record coexist.
    expect(
      resolver
          .evaluate(
            localGeneration: 'gen-1',
            activeGeneration: 'gen-1',
            entityType: 'daily_records',
            entityKey: '["c1","2026-12-20"]',
            localAction: 'setValue',
            localPayload: const {
              'record': {'actualValue': 5},
            },
            cloudEntityType: 'daily_excuses',
            cloudEntityKey: '["c1","2026-12-20"]',
            cloudAction: 'saveExcuse',
            cloudPayload: const {
              'excuse': {'reason': 'sick'},
            },
            cloudHasTombstone: false,
          )
          .kind,
      ConflictKind.excuseAndRecordCoexist,
    );

    // 4. Identical record facts unify ignoring timestamps.
    expect(
      resolver
          .evaluate(
            localGeneration: 'gen-1',
            activeGeneration: 'gen-1',
            entityType: 'daily_records',
            entityKey: '["c1","2026-12-20"]',
            localAction: 'setValue',
            localPayload: const {
              'record': {'actualValue': 10, 'updatedAt': 100},
            },
            cloudEntityType: 'daily_records',
            cloudEntityKey: '["c1","2026-12-20"]',
            cloudAction: 'setValue',
            cloudPayload: const {
              'record': {'actualValue': 10, 'updatedAt': 999},
            },
            cloudHasTombstone: false,
          )
          .action,
      ConflictAction.unify,
    );

    // 5. Differing totals require explicit user choice (never auto-add 10+15).
    final totals = resolver.evaluate(
      localGeneration: 'gen-1',
      activeGeneration: 'gen-1',
      entityType: 'daily_records',
      entityKey: '["c1","2026-12-20"]',
      localAction: 'setValue',
      localPayload: const {
        'record': {'actualValue': 10},
      },
      cloudEntityType: 'daily_records',
      cloudEntityKey: '["c1","2026-12-20"]',
      cloudAction: 'setValue',
      cloudPayload: const {
        'record': {'actualValue': 15},
      },
      cloudHasTombstone: false,
    );
    expect(totals.action, ConflictAction.requireUserChoice);
    expect(totals.kind, ConflictKind.differentRecordTotals);
    expect(totals.mergedPayload, isNull);

    // 6. Remove vs edit requires explicit user choice.
    expect(
      resolver
          .evaluate(
            localGeneration: 'gen-1',
            activeGeneration: 'gen-1',
            entityType: 'daily_records',
            entityKey: '["c1","2026-12-20"]',
            localAction: 'removeRecord',
            localPayload: const {},
            cloudEntityType: 'daily_records',
            cloudEntityKey: '["c1","2026-12-20"]',
            cloudAction: 'setValue',
            cloudPayload: const {
              'record': {'actualValue': 5},
            },
            cloudHasTombstone: false,
          )
          .kind,
      ConflictKind.removeVsEdit,
    );

    // 7. Differing excuses require explicit user choice.
    expect(
      resolver
          .evaluate(
            localGeneration: 'gen-1',
            activeGeneration: 'gen-1',
            entityType: 'daily_excuses',
            entityKey: '["c1","2026-12-20"]',
            localAction: 'saveExcuse',
            localPayload: const {
              'excuse': {'reason': 'A'},
            },
            cloudEntityType: 'daily_excuses',
            cloudEntityKey: '["c1","2026-12-20"]',
            cloudAction: 'saveExcuse',
            cloudPayload: const {
              'excuse': {'reason': 'B'},
            },
            cloudHasTombstone: false,
          )
          .kind,
      ConflictKind.differentExcuses,
    );

    // 8. Name/details vs criteria merge.
    expect(
      resolver
          .evaluate(
            localGeneration: 'gen-1',
            activeGeneration: 'gen-1',
            entityType: 'daily_constants',
            entityKey: 'c1',
            localAction: 'details',
            localPayload: const {
              'constant': {'name': 'New'},
            },
            cloudEntityType: 'daily_constants',
            cloudEntityKey: 'c1',
            cloudAction: 'schedule',
            cloudPayload: const {
              'criteria': {'versionNo': 2},
            },
            cloudHasTombstone: false,
          )
          .kind,
      ConflictKind.nameVsCriteria,
    );

    // 9. Concurrent criteria versions blocked.
    expect(
      resolver
          .evaluate(
            localGeneration: 'gen-1',
            activeGeneration: 'gen-1',
            entityType: 'daily_constants',
            entityKey: 'c1',
            localAction: 'schedule',
            localPayload: const {
              'criteria': {'versionNo': 2},
            },
            cloudEntityType: 'daily_constants',
            cloudEntityKey: 'c1',
            cloudAction: 'editFuture',
            cloudPayload: const {
              'criteria': {'versionNo': 2},
            },
            cloudHasTombstone: false,
          )
          .action,
      ConflictAction.blockUnsafeCriteria,
    );

    // 10. Concurrent lifecycle transitions revalidate.
    expect(
      resolver
          .evaluate(
            localGeneration: 'gen-1',
            activeGeneration: 'gen-1',
            entityType: 'lifecycle_transitions',
            entityKey: '["c1",1]',
            localAction: 'insert',
            localPayload: const {
              'transition': {'targetState': 'paused'},
            },
            cloudEntityType: 'lifecycle_transitions',
            cloudEntityKey: '["c1",1]',
            cloudAction: 'insert',
            cloudPayload: const {
              'transition': {'targetState': 'archived'},
            },
            cloudHasTombstone: false,
          )
          .action,
      ConflictAction.revalidateLifecycle,
    );
  });
}
