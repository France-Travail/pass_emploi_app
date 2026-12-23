import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/features/comptage_des_heures/compteur_session.dart';
import 'package:pass_emploi_app/models/comptage_des_heures.dart';
import 'package:pass_emploi_app/repositories/compteur_repository.dart';

class _Repository extends Mock implements CompteurRepository {}

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));
  test("la semaine commence le lundi", () {
    expect(semaineCompteur(DateTime(2026, 11, 30, 8)), '2026-11-30');
    expect(semaineCompteur(DateTime(2026, 12, 3)), '2026-11-30');
    expect(semaineCompteur(DateTime(2026, 12, 6, 23, 59)), '2026-11-30');
    expect(semaineCompteur(DateTime(2027, 1, 2)), '2026-12-28');
  });

  test('une célébration par compte et par semaine', () async {
    const a = CompteurRepository('A');
    const b = CompteurRepository('B');
    await a.retenirFete('semaine précédente');
    expect(await CompteurSession(a).premiereFeteDeLaSemaine(), isTrue);
    expect(await CompteurSession(a).premiereFeteDeLaSemaine(), isFalse);
    expect(await CompteurSession(b).premiereFeteDeLaSemaine(), isTrue);
    expect(await b.derniereFete(), semaineCompteur(clock.now()));
  });

  test('la démo ne consomme pas la célébration', () async {
    final demo = CompteurSession(null);
    expect(await demo.premiereFeteDeLaSemaine(), isTrue);
    expect(await demo.premiereFeteDeLaSemaine(), isTrue);
  });

  test('une actualisation pendant la lecture conserve les derniers totaux', () async {
    final repository = _Repository();
    final lecture = Completer<(double, double)?>();
    final semaine = semaineCompteur(clock.now());
    when(() => repository.lire(semaine)).thenAnswer((_) => lecture.future);
    when(() => repository.retenir(semaine, (12, 10))).thenAnswer((_) async {});
    final session = CompteurSession(repository);
    final ouverture = session.ouvrir((10, 8));
    session.actualiser((12, 10));
    lecture.complete((7.0, 5.0));
    expect(await ouverture, (7, 5));
    verify(() => repository.retenir(semaine, (12, 10))).called(1);
    verifyNever(() => repository.retenir(semaine, (10, 8)));
  });

  test('quitter le compte pendant la lecture annule les écritures', () async {
    final repository = _Repository();
    final semaine = semaineCompteur(clock.now());
    when(() => repository.lire(semaine)).thenAnswer((_) async => null);
    when(() => repository.derniereFete()).thenAnswer((_) async => null);
    final session = CompteurSession(repository);
    final ouverture = session.ouvrir((15, 15));
    final fete = session.premiereFeteDeLaSemaine();
    session.fermer();
    await ouverture;
    expect(await fete, isFalse);
    verifyNever(() => repository.retenir(semaine, (15, 15)));
    verifyNever(() => repository.retenirFete(semaine));
  });
}
