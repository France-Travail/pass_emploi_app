import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pass_emploi_app/repositories/compteur_repository.dart';

class _Stockage extends Mock implements FlutterSecureStorage {}

void main() {
  const a = CompteurRepository('A');
  const b = CompteurRepository('B');

  test('les heures restent liées au compte et à la semaine et gardent le format existant', () async {
    FlutterSecureStorage.setMockInitialValues({'compteur_heures_A': 'lundi;12.5;10.0', 'compteur_fete_A': 'lundi'});
    expect(await a.lire('lundi'), (12.5, 10.0));
    expect(await a.derniereFete(), 'lundi');
    await a.retenir('lundi', (15, 15));
    expect(await b.lire('lundi'), isNull);
    expect(await a.lire('lundi'), (15.0, 15.0));
    expect(await a.lire('suivant'), isNull);
  });

  test('ignore les valeurs illisibles', () async {
    for (final valeur in ['lundi;5', 'lundi;x;2', 'lundi;NaN;2', 'lundi;1;Infinity']) {
      FlutterSecureStorage.setMockInitialValues({'compteur_heures_A': valeur});
      expect(await a.lire('lundi'), isNull);
    }
  });

  test('un stockage indisponible ne bloque pas la carte', () async {
    final stockage = _Stockage();
    when(() => stockage.read(key: any(named: 'key'))).thenThrow(Exception());
    when(
      () => stockage.write(
        key: any(named: 'key'),
        value: any(named: 'value'),
      ),
    ).thenThrow(Exception());
    final repository = CompteurRepository('A', stockage);
    expect(await repository.lire('lundi'), isNull);
    expect(await repository.derniereFete(), isNull);
    await repository.retenir('lundi', (10, 5));
    await repository.retenirFete('lundi');
  });
}
