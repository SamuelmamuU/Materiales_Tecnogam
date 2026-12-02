import '../sources/api_service.dart';

enum SpecializedFieldType { check, options, number, text }

class SpecializedColumnDef {
  final String key;
  final String label;
  final bool isCheck;
  final SpecializedFieldType type;
  final List<String>? options;
  final String? subgroup;
  final String? unitHint;

  const SpecializedColumnDef({
    required this.key,
    required this.label,
    this.isCheck = true,
    this.type = SpecializedFieldType.check,
    this.options,
    this.subgroup,
    this.unitHint,
  });
}

class SpecializedRowsResult {
  final List<Map<String, dynamic>> rows;
  final String? errorMessage;

  const SpecializedRowsResult({
    required this.rows,
    this.errorMessage,
  });

  bool get hasError => errorMessage != null;
}

class SpecializedUpdateResult {
  final bool success;
  final String? errorMessage;
  final Map<String, dynamic>? updatedRow;

  const SpecializedUpdateResult({
    required this.success,
    this.errorMessage,
    this.updatedRow,
  });
}

class SpecializedAvanceService {
  static final SpecializedAvanceService instance = SpecializedAvanceService._init();
  SpecializedAvanceService._init();

  static const List<SpecializedColumnDef> columnsInstrumentacion = [
    SpecializedColumnDef(key: 'instaladoPlanta', label: 'Instalado Planta'),
    SpecializedColumnDef(key: 'cableado', label: 'Cableado'),
    SpecializedColumnDef(key: 'peinadoCinchado', label: 'Peinado y Cinchado'),
    SpecializedColumnDef(key: 'conexionPlanta', label: 'Conexión Planta'),
    SpecializedColumnDef(key: 'conexionTablero', label: 'Conexión Tablero'),
    SpecializedColumnDef(key: 'pruebas', label: 'Pruebas'),
  ];

  static const List<SpecializedColumnDef> extraFieldsInstrumentacion = [
    SpecializedColumnDef(
      key: 'cantidadCable',
      label: 'Cantidad de Cable',
      isCheck: false,
      type: SpecializedFieldType.number,
      unitHint: 'm',
    ),
    SpecializedColumnDef(
      key: 'nota',
      label: 'Nota de Campo',
      isCheck: false,
      type: SpecializedFieldType.text,
    ),
  ];

  static const List<SpecializedColumnDef> columnsValvulas = [
    SpecializedColumnDef(
      key: 'cableadoNeum',
      label: 'Cableado Tubing',
      subgroup: 'Neumática',
    ),
    SpecializedColumnDef(
      key: 'peinadoNeum',
      label: 'Peinado/Cinchado',
      subgroup: 'Neumática',
    ),
    SpecializedColumnDef(
      key: 'conectorRapido',
      label: 'Conector Rápido',
      isCheck: false,
      type: SpecializedFieldType.options,
      options: ['Pendiente', 'Listo', 'No Aplica'],
      subgroup: 'Neumática',
    ),
    SpecializedColumnDef(
      key: 'conexionPlantaNeum',
      label: 'Conexión Planta Neum.',
      subgroup: 'Neumática',
    ),
    SpecializedColumnDef(
      key: 'conexionManifold',
      label: 'Conexión Manifold',
      subgroup: 'Neumática',
    ),
    SpecializedColumnDef(
      key: 'pruebasNeum',
      label: 'Pruebas Neumáticas',
      subgroup: 'Neumática',
    ),
    SpecializedColumnDef(
      key: 'cableadoCtrl',
      label: 'Cableado Eléc.',
      subgroup: 'Control',
    ),
    SpecializedColumnDef(
      key: 'peinadoCtrl',
      label: 'Peinado Cable',
      subgroup: 'Control',
    ),
    SpecializedColumnDef(
      key: 'sensorPosicion',
      label: 'Sensor de posición',
      isCheck: false,
      type: SpecializedFieldType.options,
      options: ['Pendiente', 'Listo', 'No Aplica'],
      subgroup: 'Control',
    ),
    SpecializedColumnDef(
      key: 'conexionPlantaCtrl',
      label: 'Conexión Planta Ctrl',
      subgroup: 'Control',
    ),
    SpecializedColumnDef(
      key: 'conexionTableroCtrl',
      label: 'Conexión Tablero Ctrl',
      subgroup: 'Control',
    ),
    SpecializedColumnDef(
      key: 'comisionamiento',
      label: 'Comisionamiento',
      subgroup: 'Control',
    ),
  ];

  static const List<SpecializedColumnDef> extraFieldsValvulas = [
    SpecializedColumnDef(
      key: 'cableNeumInstal',
      label: 'Tubing Neumático Instalado',
      isCheck: false,
      type: SpecializedFieldType.number,
      subgroup: 'Neumática',
      unitHint: 'm',
    ),
    SpecializedColumnDef(
      key: 'notasNeum',
      label: 'Notas Neumática',
      isCheck: false,
      type: SpecializedFieldType.text,
      subgroup: 'Neumática',
    ),
    SpecializedColumnDef(
      key: 'cableCtrlInstal',
      label: 'Cable Control Instalado',
      isCheck: false,
      type: SpecializedFieldType.text,
      subgroup: 'Control',
      unitHint: 'm',
    ),
    SpecializedColumnDef(
      key: 'notasCtrl',
      label: 'Notas Control',
      isCheck: false,
      type: SpecializedFieldType.text,
      subgroup: 'Control',
    ),
  ];

  static const List<SpecializedColumnDef> columnsMotores = [
    SpecializedColumnDef(key: 'cableado', label: 'Cableado'),
    SpecializedColumnDef(key: 'peinadoCinchado', label: 'Peinado y Cinchado'),
    SpecializedColumnDef(key: 'pruebasAislMotor', label: 'Prueba Aisl. Motor'),
    SpecializedColumnDef(key: 'pruebasAislCirc', label: 'Prueba Aisl. Circuito'),
    SpecializedColumnDef(key: 'conexionMotor', label: 'Conexión Motor'),
    SpecializedColumnDef(key: 'conexionCcm', label: 'Conexión CCM'),
    SpecializedColumnDef(key: 'motorSoloRun', label: 'Motor Solo Run'),
  ];

  static const List<SpecializedColumnDef> extraFieldsMotores = [
    SpecializedColumnDef(
      key: 'cantidadCable',
      label: 'Cantidad de Cable',
      isCheck: false,
      type: SpecializedFieldType.number,
      unitHint: 'm',
    ),
    SpecializedColumnDef(
      key: 'notas',
      label: 'Notas de Campo',
      isCheck: false,
      type: SpecializedFieldType.text,
    ),
  ];

  static const List<SpecializedColumnDef> columnsTrayectorias = [
    SpecializedColumnDef(key: 'soporteria', label: 'Soportería'),
    SpecializedColumnDef(key: 'canalizacion', label: 'Canalización'),
    SpecializedColumnDef(key: 'cableado', label: 'Cableado'),
    SpecializedColumnDef(key: 'encinchado', label: 'Encinchado'),
    SpecializedColumnDef(key: 'llegadaCampo', label: 'Llegada Campo'),
    SpecializedColumnDef(key: 'etiquetadoCampo', label: 'Etiquetado Campo'),
    SpecializedColumnDef(key: 'conexionCampo', label: 'Conexión Campo'),
    SpecializedColumnDef(key: 'llegadaTab', label: 'Llegada Tab'),
    SpecializedColumnDef(key: 'etiquetadoTab', label: 'Etiquetado Tab'),
    SpecializedColumnDef(key: 'conexionTab', label: 'Conexión Tab'),
  ];

  static const List<SpecializedColumnDef> extraFieldsTrayectorias = [
    SpecializedColumnDef(
      key: 'notas',
      label: 'Notas de Trayectoria',
      isCheck: false,
      type: SpecializedFieldType.text,
    ),
  ];

  static const List<SpecializedColumnDef> columnsLuminarias = [
    SpecializedColumnDef(
      key: 'soporteria',
      label: 'Soportería',
      isCheck: false,
      type: SpecializedFieldType.options,
      options: ['Pendiente', 'Listo', 'No Aplica'],
    ),
    SpecializedColumnDef(
      key: 'soporteriaCliente',
      label: 'Soportería por cliente',
      isCheck: false,
      type: SpecializedFieldType.options,
      options: ['Pendiente', 'Listo', 'No Aplica'],
    ),
    SpecializedColumnDef(
      key: 'preparacionMontaje',
      label: 'Preparación p/montaje',
      isCheck: false,
      type: SpecializedFieldType.options,
      options: ['Pendiente', 'Listo', 'No Aplica'],
    ),
    SpecializedColumnDef(key: 'montaje', label: 'Montaje'),
    SpecializedColumnDef(key: 'conexion', label: 'Conexión'),
    SpecializedColumnDef(key: 'prueba', label: 'Prueba'),
  ];

  static const List<SpecializedColumnDef> extraFieldsLuminarias = [
    SpecializedColumnDef(
      key: 'notas',
      label: 'Notas / Observaciones',
      isCheck: false,
      type: SpecializedFieldType.text,
    ),
  ];

  static bool isChecked(dynamic val) {
    if (val == null) return false;
    final str = val.toString().trim().toUpperCase();
    return str == '1' ||
        str == 'LISTO' ||
        str == 'CONECTADO' ||
        str == 'NO APLICA' ||
        str == 'NA' ||
        str == 'N/A';
  }

  /// Extrae la lista de filas desde `{ modulo, rows: [...] }` o directamente desde una lista.
  static List<Map<String, dynamic>> parseRowsPayload(dynamic data) {
    if (data is Map && data['rows'] is List) {
      return List<Map<String, dynamic>>.from(
        (data['rows'] as List).map((item) => Map<String, dynamic>.from(item)),
      );
    }
    if (data is List) {
      return List<Map<String, dynamic>>.from(
        data.map((item) => Map<String, dynamic>.from(item)),
      );
    }
    return [];
  }

  List<SpecializedColumnDef> getColumnsForModule(String modulo) {
    switch (modulo.toLowerCase()) {
      case 'valvulas':
        return columnsValvulas;
      case 'motor':
      case 'motores':
        return columnsMotores;
      case 'trayectorias':
      case 'trayectoria':
        return columnsTrayectorias;
      case 'luminarias':
      case 'luminaria':
        return columnsLuminarias;
      case 'instrumentacion':
      default:
        return columnsInstrumentacion;
    }
  }

  List<SpecializedColumnDef> getExtraFieldsForModule(String modulo) {
    switch (modulo.toLowerCase()) {
      case 'valvulas':
        return extraFieldsValvulas;
      case 'motor':
      case 'motores':
        return extraFieldsMotores;
      case 'trayectorias':
      case 'trayectoria':
        return extraFieldsTrayectorias;
      case 'luminarias':
      case 'luminaria':
        return extraFieldsLuminarias;
      case 'instrumentacion':
      default:
        return extraFieldsInstrumentacion;
    }
  }

  Future<SpecializedRowsResult> fetchRows(String projectId, String modulo) async {
    final res = await ApiService.instance.get('/projects/$projectId/avances-especializados/$modulo');
    if (res.success) {
      return SpecializedRowsResult(rows: parseRowsPayload(res.data));
    }
    return SpecializedRowsResult(
      rows: const [],
      errorMessage: res.errorMessage ?? 'No se pudieron cargar los registros del servidor.',
    );
  }

  Future<List<Map<String, dynamic>>> getRows(String projectId, String modulo) async {
    final result = await fetchRows(projectId, modulo);
    return result.rows;
  }

  Future<SpecializedUpdateResult> updateRowDetailed(
    String projectId,
    String modulo,
    String rowId,
    Map<String, dynamic> updates,
  ) async {
    final res = await ApiService.instance.put(
      '/projects/$projectId/avances-especializados/$modulo/rows/$rowId',
      updates,
    );
    if (res.success) {
      return SpecializedUpdateResult(
        success: true,
        updatedRow: res.data is Map ? Map<String, dynamic>.from(res.data) : null,
      );
    }
    return SpecializedUpdateResult(
      success: false,
      errorMessage: res.errorMessage ?? 'Error al guardar el avance en el servidor.',
    );
  }

  Future<bool> updateRow(
    String projectId,
    String modulo,
    String rowId,
    Map<String, dynamic> updates,
  ) async {
    final result = await updateRowDetailed(projectId, modulo, rowId, updates);
    return result.success;
  }
}
