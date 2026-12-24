import 'package:app/features/auth/services/owner_auth_service.dart';
import 'package:flutter_test/flutter_test.dart';

final class FakeGateway implements AuthGateway {
  String uid = 'synthetic-owner';
  int signedIn = 0;
  int signedOut = 0;
  bool fail = false;
  bool refreshFailure = false;
  bool networkUnavailable = false;
  int refreshes = 0;
  @override
  Future<String> signIn() async {
    signedIn++;
    if (fail) throw StateError('synthetic failure');
    return uid;
  }

  @override
  Future<void> signOut() async {
    signedOut++;
  }

  @override
  Future<String?> refreshSessionUid() async {
    refreshes++;
    if (networkUnavailable) throw OwnerAuthFailure.networkUnavailable;
    if (refreshFailure) throw StateError('synthetic refresh failure');
    return uid.isEmpty ? null : uid;
  }
}

void main() {
  test('missing explicit approval prevents sign-in', () async {
    final gateway = FakeGateway();
    final service = OwnerAuthService(gateway);
    await expectLater(
      service.signInOwner(null),
      throwsA(OwnerAuthFailure.ownerNotApproved),
    );
    expect(gateway.signedIn, 0);
    expect(gateway.signedOut, 1);
  });
  test('discovery returns identity but always ends the session', () async {
    final gateway = FakeGateway();
    final service = OwnerAuthService(gateway);
    expect(await service.discoverUid(), 'synthetic-owner');
    expect(gateway.signedOut, 1);
  });
  test('only an explicitly approved exact UID retains its session', () async {
    final gateway = FakeGateway();
    final service = OwnerAuthService(gateway);
    await expectLater(
      service.signInOwner('other'),
      throwsA(OwnerAuthFailure.unauthorized),
    );
    expect(gateway.signedOut, 1);
    await service.signInOwner('synthetic-owner');
    expect(gateway.signedOut, 1);
    await service.signOut();
    expect(gateway.signedOut, 2);
  });
  test('failed sign-in and invalid discovery clean up', () async {
    final gateway = FakeGateway()..fail = true;
    final service = OwnerAuthService(gateway);
    await expectLater(service.signInOwner('synthetic-owner'), throwsStateError);
    expect(gateway.signedOut, 1);
    gateway.fail = false;
    gateway.uid = '';
    await expectLater(
      service.discoverUid(),
      throwsA(OwnerAuthFailure.invalidIdentity),
    );
    expect(gateway.signedOut, 2);
  });
  test('restored session requires a fresh matching identity', () async {
    final gateway = FakeGateway();
    final service = OwnerAuthService(gateway);
    await service.verifySession('synthetic-owner');
    expect(gateway.refreshes, 1);
    gateway.networkUnavailable = true;
    await expectLater(service.verifySession('synthetic-owner'), throwsA(OwnerAuthFailure.networkUnavailable));
    expect(gateway.signedOut, 0);
    gateway.networkUnavailable = false;
    gateway.uid = 'different-account';
    await expectLater(
      service.verifySession('synthetic-owner'),
      throwsA(OwnerAuthFailure.unauthorized),
    );
    expect(gateway.signedOut, 1);
    gateway.uid = 'synthetic-owner';
    gateway.refreshFailure = true;
    await expectLater(
      service.verifySession('synthetic-owner'),
      throwsStateError,
    );
    expect(gateway.signedOut, 2);
    await expectLater(
      service.verifySession(null),
      throwsA(OwnerAuthFailure.ownerNotApproved),
    );
    expect(gateway.signedOut, 3);
  });
}
