import 'package:app/features/auth/services/owner_auth_service.dart';
import 'package:flutter_test/flutter_test.dart';

final class FakeGateway implements AuthGateway {
  String uid = 'synthetic-owner';
  int signedIn = 0;
  int signedOut = 0;
  bool fail = false;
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
}
