import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/models/login_mode.dart';
import 'package:pass_emploi_app/repositories/action_plan/action_plan_help_repository.dart';

import '../../doubles/fixtures.dart';
import '../../doubles/mocks.dart';
import '../../doubles/spies.dart';

void main() {
  final owner = mockUser(id: 'identifiant-utilisateur');
  late FlutterSecureStorageSpy storage;
  late ActionPlanHelpRepository repository;

  setUp(() {
    storage = FlutterSecureStorageSpy(delay: Duration.zero);
    repository = ActionPlanHelpRepository(storage, MockActionPlanRepository());
  });

  test('la clé historique reste compatible et ne contient pas l’identifiant en clair', () async {
    await repository.shouldShowHelp(owner, checked: true);
    final key = (await storage.readAll()).keys.single;
    expect(key, 'actionPlanFirstCheck_c1c64b59d1908efb22a87a7b2e38c4c8acf22e92feab13ac6893b77fac92fa74');
    expect(key, isNot(contains(owner.id)));
    expect(key, isNot(contains(owner.loginMode.name)));
  });

  test('la première coche est définitive pour ce profil uniquement, même après relance', () async {
    expect(await repository.shouldShowHelp(owner, checked: false), isTrue);
    expect(await repository.shouldShowHelp(owner, checked: true), isFalse);
    final next = ActionPlanHelpRepository(storage, MockActionPlanRepository());
    expect(await next.shouldShowHelp(owner, checked: false), isFalse);
    expect(await next.shouldShowHelp(owner.copyWith(id: 'autre'), checked: false), isTrue);
    expect(await next.shouldShowHelp(owner.copyWith(loginMode: LoginMode.INVITE), checked: false), isTrue);
  });

  test('une lecture en échec conserve la visibilité déduite des tâches du plan', () async {
    final unavailable = MockFlutterSecureStorage();
    when(() => unavailable.read(key: any(named: 'key'))).thenThrow(Exception());
    final repository = ActionPlanHelpRepository(unavailable, MockActionPlanRepository());
    expect(await repository.shouldShowHelp(owner, checked: false), isTrue);
    expect(await repository.shouldShowHelp(owner, checked: true), isFalse);
  });

  test('une migration interrompue laisse l’historique disponible pour une nouvelle tentative', () async {
    final plans = MockActionPlanRepository();
    final guest = owner.copyWith(loginMode: LoginMode.INVITE);
    final history = ActionPlanHelpRepository(storage, plans);
    when(() => plans.hasStoredCompletedTasks(excludingPlanId: 'demo')).thenThrow(Exception());
    await history.initializeGuestHistory(guest, restoredSession: true, demoPlanId: 'demo');
    expect(await storage.readAll(), isEmpty);

    when(() => plans.hasStoredCompletedTasks(excludingPlanId: 'demo')).thenAnswer((_) async => true);
    await history.initializeGuestHistory(guest, restoredSession: true, demoPlanId: 'demo');
    expect(await history.shouldShowHelp(guest, checked: false), isFalse);
  });

  test('une suppression pendant la première coche efface aussi l’écriture en cours', () async {
    final pending = repository.shouldShowHelp(owner, checked: true);
    await repository.clearFirstCheck(owner);
    await pending;
    expect(await storage.readAll(), isEmpty);
    expect(await repository.shouldShowHelp(owner, checked: false), isTrue);
  });

  test('une suppression pendant la migration ne laisse aucun historique invité', () async {
    final guest = owner.copyWith(loginMode: LoginMode.INVITE);
    final plans = MockActionPlanRepository();
    when(() => plans.hasStoredCompletedTasks(excludingPlanId: 'demo')).thenAnswer((_) async => true);
    final history = ActionPlanHelpRepository(storage, plans);
    final pending = history.initializeGuestHistory(guest, restoredSession: true, demoPlanId: 'demo');
    await history.clearFirstCheck(guest);
    await pending;
    expect(await storage.readAll(), isEmpty);
  });

  test('après une écriture en échec, la décoche réessaie sans réafficher l’aide', () async {
    final disk = MockFlutterSecureStorage();
    final history = ActionPlanHelpRepository(disk, MockActionPlanRepository());
    when(
      () => disk.write(
        key: any(named: 'key'),
        value: 'true',
      ),
    ).thenThrow(Exception());
    expect(await history.shouldShowHelp(owner, checked: true), isFalse);
    expect(await history.shouldShowHelp(owner.copyWith(id: 'autre'), checked: false), isTrue);

    when(
      () => disk.write(
        key: any(named: 'key'),
        value: 'true',
      ),
    ).thenAnswer((call) {
      return storage.write(key: call.namedArguments[#key] as String, value: 'true');
    });
    expect(await history.shouldShowHelp(owner, checked: false), isFalse);
    final reopened = ActionPlanHelpRepository(storage, MockActionPlanRepository());
    expect(await reopened.shouldShowHelp(owner, checked: false), isFalse);
  });
}
