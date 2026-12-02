import 'package:flutter_test/flutter_test.dart';
import 'package:mobile/data/repositories/specialized_avance_service.dart';

void main() {
  group('SpecializedAvanceService Logic & Checkbox Tests', () {
    test('isChecked recognises true values properly', () {
      expect(SpecializedAvanceService.isChecked('1'), isTrue);
      expect(SpecializedAvanceService.isChecked(1), isTrue);
      expect(SpecializedAvanceService.isChecked('LISTO'), isTrue);
      expect(SpecializedAvanceService.isChecked('listo'), isTrue);
      expect(SpecializedAvanceService.isChecked('CONECTADO'), isTrue);
      expect(SpecializedAvanceService.isChecked('No Aplica'), isTrue);
      expect(SpecializedAvanceService.isChecked('NO APLICA'), isTrue);
      expect(SpecializedAvanceService.isChecked('NA'), isTrue);
      expect(SpecializedAvanceService.isChecked('N/A'), isTrue);
      expect(SpecializedAvanceService.isChecked('  1  '), isTrue);
    });

    test('isChecked recognises false or uncompleted values properly', () {
      expect(SpecializedAvanceService.isChecked('0'), isFalse);
      expect(SpecializedAvanceService.isChecked(0), isFalse);
      expect(SpecializedAvanceService.isChecked(''), isFalse);
      expect(SpecializedAvanceService.isChecked(null), isFalse);
      expect(SpecializedAvanceService.isChecked('PENDIENTE'), isFalse);
      expect(SpecializedAvanceService.isChecked('----------'), isFalse);
    });

    test('getColumnsForModule returns correct columns for Instrumentacion', () {
      final cols = SpecializedAvanceService.instance.getColumnsForModule('instrumentacion');
      expect(cols.length, 6);
      final keys = cols.map((c) => c.key).toList();
      expect(keys, contains('instaladoPlanta'));
      expect(keys, contains('cableado'));
      expect(keys, contains('peinadoCinchado'));
      expect(keys, contains('conexionPlanta'));
      expect(keys, contains('conexionTablero'));
      expect(keys, contains('pruebas'));
    });

    test('getColumnsForModule returns correct columns for Valvulas (including conectorRapido, sensorPosicion and without comisioning)', () {
      final cols = SpecializedAvanceService.instance.getColumnsForModule('valvulas');
      expect(cols.length, 12);
      final keys = cols.map((c) => c.key).toList();
      expect(keys, contains('cableadoNeum'));
      expect(keys, contains('peinadoNeum'));
      expect(keys, contains('conectorRapido'));
      expect(keys, contains('conexionPlantaNeum'));
      expect(keys, contains('conexionManifold'));
      expect(keys, contains('pruebasNeum'));
      expect(keys, contains('cableadoCtrl'));
      expect(keys, contains('peinadoCtrl'));
      expect(keys, contains('sensorPosicion'));
      expect(keys, contains('conexionPlantaCtrl'));
      expect(keys, contains('conexionTableroCtrl'));
      expect(keys, isNot(contains('comisioning')));
      expect(keys, contains('comisionamiento'));

      final conectorCol = cols.firstWhere((c) => c.key == 'conectorRapido');
      expect(conectorCol.options, ['Pendiente', 'Listo', 'No Aplica']);

      final sensorCol = cols.firstWhere((c) => c.key == 'sensorPosicion');
      expect(sensorCol.options, ['Pendiente', 'Listo', 'No Aplica']);
    });

    test('getColumnsForModule returns correct columns for Motores', () {
      final cols = SpecializedAvanceService.instance.getColumnsForModule('motor');
      expect(cols.length, 7);
      final keys = cols.map((c) => c.key).toList();
      expect(keys, contains('cableado'));
      expect(keys, contains('peinadoCinchado'));
      expect(keys, contains('pruebasAislMotor'));
      expect(keys, contains('pruebasAislCirc'));
      expect(keys, contains('conexionMotor'));
      expect(keys, contains('conexionCcm'));
      expect(keys, contains('motorSoloRun'));
    });

    test('getColumnsForModule returns 10 columns for Trayectorias', () {
      final cols = SpecializedAvanceService.instance.getColumnsForModule('trayectorias');
      expect(cols.length, 10);
      final keys = cols.map((c) => c.key).toList();
      expect(keys, contains('soporteria'));
      expect(keys, contains('canalizacion'));
      expect(keys, contains('cableado'));
      expect(keys, contains('encinchado'));
      expect(keys, contains('llegadaCampo'));
      expect(keys, contains('etiquetadoCampo'));
      expect(keys, contains('conexionCampo'));
      expect(keys, contains('llegadaTab'));
      expect(keys, contains('etiquetadoTab'));
      expect(keys, contains('conexionTab'));
    });

    test('getColumnsForModule returns 6 columns for Luminarias with 3 tri-state options and 3 checks', () {
      final cols = SpecializedAvanceService.instance.getColumnsForModule('luminarias');
      expect(cols.length, 6);
      final keys = cols.map((c) => c.key).toList();
      expect(keys, contains('soporteria'));
      expect(keys, contains('soporteriaCliente'));
      expect(keys, contains('preparacionMontaje'));
      expect(keys, contains('montaje'));
      expect(keys, contains('conexion'));
      expect(keys, contains('prueba'));

      final sop = cols.firstWhere((c) => c.key == 'soporteria');
      expect(sop.options, ['Pendiente', 'Listo', 'No Aplica']);
      final prep = cols.firstWhere((c) => c.key == 'preparacionMontaje');
      expect(prep.options, ['Pendiente', 'Listo', 'No Aplica']);
    });

    test('getExtraFieldsForModule returns numeric meters and note fields cleanly', () {
      final instruExtras = SpecializedAvanceService.instance.getExtraFieldsForModule('instrumentacion');
      expect(instruExtras.map((e) => e.key), containsAll(['cantidadCable', 'nota']));

      final trayExtras = SpecializedAvanceService.instance.getExtraFieldsForModule('trayectorias');
      expect(trayExtras.map((e) => e.key), contains('notas'));

      final lumExtras = SpecializedAvanceService.instance.getExtraFieldsForModule('luminarias');
      expect(lumExtras.map((e) => e.key), contains('notas'));
    });

    test('parseRowsPayload extracts rows from {modulo, rows} envelope and raw lists', () {
      final fromMap = SpecializedAvanceService.parseRowsPayload({
        'modulo': 'trayectorias',
        'rows': [
          {'id': '1', 'trayectoria': 'TR-01'},
          {'id': '2', 'trayectoria': 'TR-02'},
        ],
      });
      expect(fromMap.length, 2);
      expect(fromMap.first['trayectoria'], 'TR-01');

      final fromList = SpecializedAvanceService.parseRowsPayload([
        {'id': 'a', 'tagInterno': 'LUM-001'},
      ]);
      expect(fromList.length, 1);
      expect(fromList.first['tagInterno'], 'LUM-001');

      expect(SpecializedAvanceService.parseRowsPayload(null), isEmpty);
      expect(SpecializedAvanceService.parseRowsPayload({'error': 'fail'}), isEmpty);
    });
  });
}
