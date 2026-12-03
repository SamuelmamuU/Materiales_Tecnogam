import 'package:flutter/material.dart';
import '../../data/repositories/project_service.dart';
import '../../data/repositories/specialized_avance_service.dart';
import '../../data/sources/api_config.dart';
import '../widgets/project_header_banner.dart';

class CaptureAvanceEspecializadoScreen extends StatefulWidget {
  final String? projectId;

  const CaptureAvanceEspecializadoScreen({super.key, this.projectId});

  @override
  State<CaptureAvanceEspecializadoScreen> createState() =>
      _CaptureAvanceEspecializadoScreenState();
}

enum _StatusFilter { todos, pendientes, completados }

class _ModuleMeta {
  final String key;
  final String label;
  final IconData icon;
  final Color accentColor;
  final String itemNoun;

  const _ModuleMeta({
    required this.key,
    required this.label,
    required this.icon,
    required this.accentColor,
    required this.itemNoun,
  });
}

const List<_ModuleMeta> _modules = [
  _ModuleMeta(
    key: 'instrumentacion',
    label: 'Instrumentación',
    icon: Icons.tune,
    accentColor: Color(0xFF27500A),
    itemNoun: 'equipos',
  ),
  _ModuleMeta(
    key: 'valvulas',
    label: 'Válvulas',
    icon: Icons.water_drop_outlined,
    accentColor: Color(0xFF0C447C),
    itemNoun: 'válvulas',
  ),
  _ModuleMeta(
    key: 'motor',
    label: 'Motores',
    icon: Icons.electric_bolt,
    accentColor: Color(0xFF6B21A8),
    itemNoun: 'motores',
  ),
  _ModuleMeta(
    key: 'trayectorias',
    label: 'Trayectorias',
    icon: Icons.alt_route,
    accentColor: Color(0xFF0369A1),
    itemNoun: 'rutas',
  ),
  _ModuleMeta(
    key: 'luminarias',
    label: 'Luminarias',
    icon: Icons.lightbulb_outline,
    accentColor: Color(0xFFA16207),
    itemNoun: 'puntos',
  ),
];

class _CaptureAvanceEspecializadoScreenState
    extends State<CaptureAvanceEspecializadoScreen> {
  String _selectedModulo = 'instrumentacion';
  List<Map<String, dynamic>> _rows = [];
  List<Map<String, String>> _projectPersonal = [];
  bool _loading = true;
  String? _errorMessage;
  String _searchQuery = '';
  _StatusFilter _statusFilter = _StatusFilter.todos;
  late String _activeProjectId;
  final Set<String> _savingCellKeys = {};
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _activeProjectId = widget.projectId ?? ApiConfig.defaultProjectId;
    _initData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<String> _parseColaboradores(dynamic raw) {
    if (raw == null) return [];
    final text = raw.toString().trim();
    if (text.isEmpty || text == 'null') return [];
    return text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  Future<void> _initData() async {
    final pid = widget.projectId ?? await ApiConfig.instance.getActiveProjectId();
    if (!mounted) return;
    setState(() {
      _activeProjectId = pid ?? ApiConfig.defaultProjectId;
    });
    await Future.wait([
      _loadRows(),
      _loadProjectPersonal(),
    ]);
  }

  Future<void> _loadProjectPersonal() async {
    try {
      final dashboard =
          await ProjectService.instance.getProjectDashboard(_activeProjectId);
      final parsed = <Map<String, String>>[];
      if (dashboard != null &&
          dashboard['proyecto'] is Map &&
          dashboard['proyecto']['personalObra'] is List) {
        for (final item in (dashboard['proyecto']['personalObra'] as List)) {
          if (item is Map) {
            final nombre = (item['nombre'] ?? '').toString().trim();
            final rol = (item['rol'] ?? 'colaborador').toString().trim();
            if (nombre.isNotEmpty) {
              parsed.add({'nombre': nombre, 'rol': rol});
            }
          }
        }
      }
      if (!mounted) return;
      setState(() {
        _projectPersonal = parsed;
      });
    } catch (_) {
      // Mantiene lista actual o vacía si no hay caché offline disponible
    }
  }

  Future<void> _loadRows() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
    });

    final result = await SpecializedAvanceService.instance.fetchRows(
      _activeProjectId,
      _selectedModulo,
    );

    if (!mounted) return;
    setState(() {
      _rows = result.rows;
      _errorMessage = result.errorMessage;
      _loading = false;
    });
  }

  Future<void> _updateSingleField(
    String rowId,
    String columnKey,
    dynamic newVal,
    dynamic oldVal,
  ) async {
    final cellToken = '$rowId:$columnKey';
    setState(() {
      _savingCellKeys.add(cellToken);
      final index = _rows.indexWhere((r) => r['id'] == rowId);
      if (index != -1) {
        _rows[index][columnKey] = newVal;
      }
    });

    final res = await SpecializedAvanceService.instance.updateRowDetailed(
      _activeProjectId,
      _selectedModulo,
      rowId,
      {columnKey: newVal},
    );

    if (!mounted) return;
    setState(() {
      _savingCellKeys.remove(cellToken);
      if (!res.success) {
        final index = _rows.indexWhere((r) => r['id'] == rowId);
        if (index != -1) {
          _rows[index][columnKey] = oldVal;
        }
      } else if (res.updatedRow != null) {
        final index = _rows.indexWhere((r) => r['id'] == rowId);
        if (index != -1) {
          _rows[index] = res.updatedRow!;
        }
      }
    });

    if (!res.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.errorMessage ?? 'Error al guardar cambio en el servidor.'),
          backgroundColor: const Color(0xFFC23939),
        ),
      );
    }
  }

  Future<void> _toggleCell(String rowId, String columnKey, dynamic currentVal) async {
    final isCurrentlyChecked = SpecializedAvanceService.isChecked(currentVal);
    final newVal = isCurrentlyChecked ? '0' : '1';
    await _updateSingleField(rowId, columnKey, newVal, currentVal);
  }

  Future<void> _saveBatchFieldsForRow(
    String rowId,
    Map<String, dynamic> updates,
  ) async {
    if (updates.isEmpty) return;

    final res = await SpecializedAvanceService.instance.updateRowDetailed(
      _activeProjectId,
      _selectedModulo,
      rowId,
      updates,
    );

    if (!mounted) return;
    if (res.success) {
      setState(() {
        final index = _rows.indexWhere((r) => r['id'] == rowId);
        if (index != -1) {
          if (res.updatedRow != null) {
            _rows[index] = res.updatedRow!;
          } else {
            _rows[index].addAll(updates);
          }
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Avance actualizado correctamente.'),
          backgroundColor: Color(0xFF27500A),
          duration: Duration(seconds: 2),
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(res.errorMessage ?? 'No se pudo guardar la actualización.'),
          backgroundColor: const Color(0xFFC23939),
        ),
      );
    }
  }

  bool _isRowComplete(Map<String, dynamic> row, List<SpecializedColumnDef> cols) {
    if (cols.isEmpty) return false;
    return cols.every((c) => SpecializedAvanceService.isChecked(row[c.key]));
  }

  int _completedCountForRow(Map<String, dynamic> row, List<SpecializedColumnDef> cols) {
    int count = 0;
    for (final c in cols) {
      if (SpecializedAvanceService.isChecked(row[c.key])) count++;
    }
    return count;
  }

  String _primaryTitle(Map<String, dynamic> row) {
    return (row['tag'] ??
            row['tagInterno'] ??
            row['trayectoria'] ??
            row['part'] ??
            (row['item'] != null ? 'Ítem ${row['item']}' : 'Sin Identificador'))
        .toString();
  }

  String _secondarySubtitle(Map<String, dynamic> row) {
    final parts = <String>[];
    if (_selectedModulo == 'instrumentacion') {
      if ((row['tipoVariable'] ?? '').toString().isNotEmpty) {
        parts.add(row['tipoVariable'].toString());
      }
      if ((row['equipoAsoc'] ?? '').toString().isNotEmpty) {
        parts.add('Eq: ${row['equipoAsoc']}');
      }
      if ((row['servicioSuple'] ?? '').toString().isNotEmpty) {
        parts.add(row['servicioSuple'].toString());
      }
    } else if (_selectedModulo == 'valvulas') {
      if ((row['tipoValvula'] ?? '').toString().isNotEmpty) {
        parts.add(row['tipoValvula'].toString());
      }
      if ((row['funcionamiento'] ?? '').toString().isNotEmpty) {
        parts.add(row['funcionamiento'].toString());
      }
      if ((row['servicioCumple'] ?? '').toString().isNotEmpty) {
        parts.add(row['servicioCumple'].toString());
      }
    } else if (_selectedModulo == 'motor') {
      if ((row['description'] ?? '').toString().isNotEmpty) {
        parts.add(row['description'].toString());
      }
      if ((row['hp'] ?? '').toString().isNotEmpty) {
        parts.add('${row['hp']} HP');
      }
      if ((row['voltage'] ?? '').toString().isNotEmpty) {
        parts.add('${row['voltage']} V');
      }
    } else if (_selectedModulo == 'trayectorias') {
      if ((row['longitud'] ?? '').toString().isNotEmpty) {
        parts.add('Longitud: ${row['longitud']}');
      }
      if ((row['noCircuitos'] ?? '').toString().isNotEmpty) {
        parts.add('Circuitos: ${row['noCircuitos']}');
      }
    } else if (_selectedModulo == 'luminarias') {
      if ((row['ubicacion'] ?? '').toString().isNotEmpty) {
        parts.add('Ubicación: ${row['ubicacion']}');
      }
    }
    return parts.join(' • ');
  }

  bool _matchesSearch(Map<String, dynamic> row, String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();
    final haystack = [
      row['item'],
      row['tag'],
      row['tagInterno'],
      row['trayectoria'],
      row['part'],
      row['ubicacion'],
      row['tipoVariable'],
      row['equipoAsoc'],
      row['servicioSuple'],
      row['servicioCumple'],
      row['description'],
      row['tipoValvula'],
    ].map((e) => (e ?? '').toString().toLowerCase()).join(' ');
    return haystack.contains(q);
  }

  @override
  Widget build(BuildContext context) {
    const surface0 = Color(0xFFF7F7F5);
    const surface1 = Color(0xFFF1EFE8);
    const textPrimary = Color(0xFF1C1C1A);
    const textSecondary = Color(0xFF5F5E5A);

    final activeModuleMeta = _modules.firstWhere(
      (m) => m.key == _selectedModulo,
      orElse: () => _modules.first,
    );
    final columns = SpecializedAvanceService.instance.getColumnsForModule(_selectedModulo);
    final extraFields = SpecializedAvanceService.instance.getExtraFieldsForModule(_selectedModulo);

    final searchedRows = _rows.where((row) => _matchesSearch(row, _searchQuery)).toList();
    final totalRows = searchedRows.length;
    final completedRowsCount = searchedRows.where((r) => _isRowComplete(r, columns)).length;
    final pendingRowsCount = totalRows - completedRowsCount;

    final filteredRows = searchedRows.where((row) {
      final complete = _isRowComplete(row, columns);
      if (_statusFilter == _StatusFilter.pendientes) return !complete;
      if (_statusFilter == _StatusFilter.completados) return complete;
      return true;
    }).toList();

    int totalTasks = _rows.length * columns.length;
    int completedTasks = 0;
    for (final r in _rows) {
      completedTasks += _completedCountForRow(r, columns);
    }
    final double modulePct = totalTasks > 0 ? (completedTasks / totalTasks) * 100.0 : 0.0;

    return Scaffold(
      backgroundColor: surface0,
      appBar: AppBar(
        backgroundColor: surface1,
        elevation: 0,
        title: const Text(
          'Avances Especializados',
          style: TextStyle(color: textPrimary, fontSize: 16, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: textSecondary),
            tooltip: 'Actualizar registros',
            onPressed: _loading ? null : _loadRows,
          ),
        ],
      ),
      body: Column(
        children: [
          // Banner de Proyecto Activo
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
            child: ProjectHeaderBanner(
              compact: true,
              onProjectChanged: (p) {
                setState(() {
                  _activeProjectId = p.id;
                  _projectPersonal = [];
                });
                _loadRows();
                _loadProjectPersonal();
              },
            ),
          ),

          // Selector Horizontal Desplazable de 5 Módulos
          Container(
            color: surface1,
            padding: const EdgeInsets.symmetric(vertical: 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                children: _modules.map((mod) {
                  final isSelected = _selectedModulo == mod.key;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      onTap: () {
                        if (_selectedModulo != mod.key) {
                          setState(() {
                            _selectedModulo = mod.key;
                            _statusFilter = _StatusFilter.todos;
                          });
                          _loadRows();
                        }
                      },
                      borderRadius: BorderRadius.circular(10),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFF1C1C1A) : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: isSelected
                                ? const Color(0xFF1C1C1A)
                                : const Color(0xFFDAD7CC),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              mod.icon,
                              size: 16,
                              color: isSelected ? Colors.white : mod.accentColor,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              mod.label,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: isSelected ? Colors.white : textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Barra de Progreso del Módulo + Buscador + Filtros Rápidos
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            color: surface0,
            child: Column(
              children: [
                if (!_loading && _errorMessage == null && _rows.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFE3E1D9)),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: activeModuleMeta.accentColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Icon(
                            activeModuleMeta.icon,
                            color: activeModuleMeta.accentColor,
                            size: 18,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Text(
                                    'Avance ${activeModuleMeta.label}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: textPrimary,
                                    ),
                                  ),
                                  Text(
                                    '${modulePct.toStringAsFixed(1)}% ($completedTasks/$totalTasks etapas)',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: activeModuleMeta.accentColor,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 5),
                              ClipRRect(
                                borderRadius: BorderRadius.circular(4),
                                child: LinearProgressIndicator(
                                  value: (modulePct / 100.0).clamp(0.0, 1.0),
                                  minHeight: 6,
                                  backgroundColor: const Color(0xFFF1EFE8),
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    activeModuleMeta.accentColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                // Buscador táctil
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Buscar por Tag, ruta, ítem o ubicación...',
                    hintStyle: const TextStyle(fontSize: 13, color: textSecondary),
                    prefixIcon: const Icon(Icons.search, size: 20, color: textSecondary),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE3E1D9)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10),
                      borderSide: const BorderSide(color: Color(0xFFE3E1D9)),
                    ),
                  ),
                  onChanged: (val) => setState(() => _searchQuery = val.trim()),
                ),
                const SizedBox(height: 8),

                // Filtros rápidos Todos / Pendientes / Completados
                Row(
                  children: [
                    _buildFilterChip(
                      filter: _StatusFilter.todos,
                      label: 'Todos ($totalRows)',
                    ),
                    const SizedBox(width: 6),
                    _buildFilterChip(
                      filter: _StatusFilter.pendientes,
                      label: 'Pendientes ($pendingRowsCount)',
                      activeColor: const Color(0xFFC55A11),
                    ),
                    const SizedBox(width: 6),
                    _buildFilterChip(
                      filter: _StatusFilter.completados,
                      label: 'Completos ($completedRowsCount)',
                      activeColor: const Color(0xFF27500A),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Contenido principal
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage != null
                    ? _buildErrorState()
                    : filteredRows.isEmpty
                        ? _buildEmptyState(activeModuleMeta)
                        : RefreshIndicator(
                            onRefresh: _loadRows,
                            child: ListView.builder(
                              padding: const EdgeInsets.fromLTRB(12, 2, 12, 24),
                              itemCount: filteredRows.length,
                              itemBuilder: (context, index) {
                                final row = filteredRows[index];
                                return _buildEquipmentCard(
                                  row,
                                  columns,
                                  extraFields,
                                  activeModuleMeta,
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required _StatusFilter filter,
    required String label,
    Color activeColor = const Color(0xFF1C1C1A),
  }) {
    final isSelected = _statusFilter == filter;
    return Expanded(
      child: InkWell(
        onTap: () => setState(() => _statusFilter = filter),
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 7),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: isSelected ? activeColor : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: isSelected ? activeColor : const Color(0xFFE3E1D9),
            ),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: isSelected ? Colors.white : const Color(0xFF5F5E5A),
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFF8B4B4)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.cloud_off, size: 42, color: Color(0xFFC23939)),
              const SizedBox(height: 12),
              const Text(
                'No se pudieron cargar los registros',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1C1C1A),
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                _errorMessage ?? 'Error desconocido de conexión',
                style: const TextStyle(fontSize: 12, color: Color(0xFF5F5E5A)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _loadRows,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1C1C1A),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text('Reintentar'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(_ModuleMeta activeMeta) {
    return RefreshIndicator(
      onRefresh: _loadRows,
      child: ListView(
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 64),
            child: Column(
              children: [
                Icon(activeMeta.icon, size: 48, color: const Color(0xFFB5B2A8)),
                const SizedBox(height: 12),
                Text(
                  _rows.isEmpty
                      ? 'No hay ${activeMeta.itemNoun} cargados en ${activeMeta.label}.'
                      : 'No se encontraron coincidencias con los filtros actuales.',
                  style: const TextStyle(
                    color: Color(0xFF5F5E5A),
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (_rows.isEmpty) ...[
                  const SizedBox(height: 6),
                  const Text(
                    'El Administrador debe cargar la lista técnica en la plataforma web para habilitar el reporte.',
                    style: TextStyle(color: Color(0xFF8B8A84), fontSize: 11),
                    textAlign: TextAlign.center,
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEquipmentCard(
    Map<String, dynamic> row,
    List<SpecializedColumnDef> columns,
    List<SpecializedColumnDef> extraFields,
    _ModuleMeta activeMeta,
  ) {
    final rowId = row['id'].toString();
    final title = _primaryTitle(row);
    final subtitle = _secondarySubtitle(row);
    final itemNum = row['item'] ?? row['part'];
    final ubicacion = row['ubicacion']?.toString() ?? '';

    final completed = _completedCountForRow(row, columns);
    final pct = columns.isNotEmpty ? (completed / columns.length * 100).round() : 0;
    final isFullyDone = completed == columns.length && columns.isNotEmpty;

    final hasSubgroups = columns.any((c) => c.subgroup != null);
    final subgroupNames = hasSubgroups
        ? columns.map((c) => c.subgroup ?? 'General').toSet().toList()
        : <String>[];

    // Vista previa de campos extra capturados (metros / notas) y colaboradores
    final capturedExtras = <String>[];
    for (final ef in extraFields) {
      final raw = row[ef.key];
      if (raw != null && raw.toString().trim().isNotEmpty && raw.toString().trim() != '0') {
        final unit = ef.unitHint != null ? ' ${ef.unitHint}' : '';
        capturedExtras.add('${ef.label}: $raw$unit');
      }
    }
    final rowColaboradores = _parseColaboradores(row['colaboradores']);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 12),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(
          color: isFullyDone ? const Color(0xFFC0DD9D) : const Color(0xFFE3E1D9),
          width: isFullyDone ? 1.2 : 0.9,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Cabecera de Tarjeta
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (itemNum != null && itemNum.toString().isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF1C1C1A),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                '#$itemNum',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          Text(
                            title,
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF1C1C1A),
                            ),
                          ),
                        ],
                      ),
                      if (subtitle.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          subtitle,
                          style: const TextStyle(fontSize: 12, color: Color(0xFF5F5E5A)),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      if (ubicacion.isNotEmpty && _selectedModulo != 'luminarias') ...[
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.place_outlined, size: 13, color: Color(0xFF8B8A84)),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Text(
                                ubicacion,
                                style: const TextStyle(fontSize: 11, color: Color(0xFF5F5E5A)),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // Píldora de avance
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: isFullyDone ? const Color(0xFFEAF3DE) : const Color(0xFFFFF3E0),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isFullyDone ? const Color(0xFFC0DD9D) : const Color(0xFFE6D2B5),
                    ),
                  ),
                  child: Text(
                    '$completed/${columns.length} • $pct%',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: isFullyDone ? const Color(0xFF27500A) : const Color(0xFF8C3B00),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 10),
            const Divider(height: 1, color: Color(0xFFF1EFE8)),
            const SizedBox(height: 10),

            // Controles táctiles ergonómicos agrupados (si aplica)
            if (hasSubgroups)
              ...subgroupNames.map((group) {
                final groupCols =
                    columns.where((c) => (c.subgroup ?? 'General') == group).toList();
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        margin: const EdgeInsets.only(bottom: 6),
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1EFE8),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          group.toUpperCase(),
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            letterSpacing: 0.5,
                            color: Color(0xFF5F5E5A),
                          ),
                        ),
                      ),
                      _buildColumnControlsList(rowId, row, groupCols),
                    ],
                  ),
                );
              })
            else
              _buildColumnControlsList(rowId, row, columns),

            // Colaboradores asignados + Campos extra capturados + botón de Captura Detallada
            const SizedBox(height: 10),
            if (rowColaboradores.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: rowColaboradores.map((name) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F1FB),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: const Color(0xFFB5D4F1)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.person_outline, size: 12, color: Color(0xFF0C447C)),
                        const SizedBox(width: 4),
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF0C447C),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
            ],
            if (capturedExtras.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                runSpacing: 4,
                children: capturedExtras.map((text) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF7F7F5),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: const Color(0xFFE3E1D9)),
                    ),
                    child: Text(
                      text,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF1C1C1A)),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
            ],
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _openRowDetailsSheet(row, columns, extraFields, activeMeta),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF1C1C1A),
                  side: const BorderSide(color: Color(0xFFDAD7CC)),
                  backgroundColor: const Color(0xFFFBFBFA),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                ),
                icon: const Icon(Icons.group_add_outlined, size: 18, color: Color(0xFFC55A11)),
                label: Text(
                  extraFields.isNotEmpty
                      ? 'Capturar Metros, Notas y Colaboradores'
                      : 'Asignar Colaboradores',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColumnControlsList(
    String rowId,
    Map<String, dynamic> row,
    List<SpecializedColumnDef> cols,
  ) {
    final optionCols = cols.where((c) => c.options != null && c.options!.isNotEmpty).toList();
    final checkCols = cols.where((c) => c.options == null || c.options!.isEmpty).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Selectores Tri-Estado (1 toque directo a Pendiente / Listo / No Aplica)
        ...optionCols.map((col) => _buildTriStateRow(rowId, row, col)),
        if (optionCols.isNotEmpty && checkCols.isNotEmpty) const SizedBox(height: 6),
        // Botonera de Checkboxes táctiles en grilla cómoda de 2 columnas
        if (checkCols.isNotEmpty)
          LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = (constraints.maxWidth - 8) / 2;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: checkCols.map((col) {
                  return SizedBox(
                    width: itemWidth,
                    child: _buildCheckButton(rowId, row, col),
                  );
                }).toList(),
              );
            },
          ),
      ],
    );
  }

  Widget _buildCheckButton(
    String rowId,
    Map<String, dynamic> row,
    SpecializedColumnDef col,
  ) {
    final isDone = SpecializedAvanceService.isChecked(row[col.key]);
    final isSaving = _savingCellKeys.contains('$rowId:${col.key}');

    return InkWell(
      onTap: isSaving ? null : () => _toggleCell(rowId, col.key, row[col.key]),
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        constraints: const BoxConstraints(minHeight: 42),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isDone ? const Color(0xFFEAF3DE) : const Color(0xFFF7F7F5),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isDone ? const Color(0xFFA7D47A) : const Color(0xFFE3E1D9),
            width: 1,
          ),
        ),
        child: Row(
          children: [
            if (isSaving)
              const SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              Icon(
                isDone ? Icons.check_circle : Icons.radio_button_unchecked,
                size: 18,
                color: isDone ? const Color(0xFF27500A) : const Color(0xFF8B8A84),
              ),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                col.label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isDone ? const Color(0xFF27500A) : const Color(0xFF3B3A36),
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTriStateRow(
    String rowId,
    Map<String, dynamic> row,
    SpecializedColumnDef col,
  ) {
    final opts = col.options!;
    final currentVal = row[col.key]?.toString() ?? opts.first;
    final isSaving = _savingCellKeys.contains('$rowId:${col.key}');

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: const Color(0xFFFBFBFA),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE3E1D9)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  col.label,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1C1C1A),
                  ),
                ),
              ),
              if (isSaving)
                const SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: opts.map((opt) {
              final isSelected = currentVal.trim().toLowerCase() == opt.trim().toLowerCase() ||
                  (opt == 'No Aplica' && currentVal.trim().toUpperCase() == 'NA');
              final isListo = opt == 'Listo';
              final isNa = opt == 'No Aplica';

              final Color activeBg = isListo
                  ? const Color(0xFF27500A)
                  : (isNa ? const Color(0xFF5F5E5A) : const Color(0xFFC55A11));
              final Color idleBg = Colors.white;

              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: InkWell(
                    onTap: (isSaving || isSelected)
                        ? null
                        : () => _updateSingleField(rowId, col.key, opt, row[col.key]),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: isSelected ? activeBg : idleBg,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected ? activeBg : const Color(0xFFDAD7CC),
                        ),
                      ),
                      child: Text(
                        opt == 'No Aplica' ? 'N/A' : opt,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.white : const Color(0xFF5F5E5A),
                        ),
                      ),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Future<void> _openRowDetailsSheet(
    Map<String, dynamic> row,
    List<SpecializedColumnDef> columns,
    List<SpecializedColumnDef> extraFields,
    _ModuleMeta activeMeta,
  ) async {
    final rowId = row['id'].toString();
    final controllers = <String, TextEditingController>{};
    for (final ef in extraFields) {
      final raw = row[ef.key];
      controllers[ef.key] = TextEditingController(
        text: (raw == null || raw.toString() == 'null') ? '' : raw.toString(),
      );
    }

    final initialColaboradores = _parseColaboradores(row['colaboradores']);
    final Set<String> selectedColaboradores = initialColaboradores.toSet();
    final knownLower =
        _projectPersonal.map((p) => (p['nombre'] ?? '').toLowerCase()).toSet();
    final extraSavedNames = initialColaboradores
        .where((n) => !knownLower.contains(n.toLowerCase()))
        .toList();
    final rosterEntries = <Map<String, String>>[
      ..._projectPersonal,
      ...extraSavedNames.map((name) => {'nombre': name, 'rol': ''}),
    ];
    final hasChipRoster = rosterEntries.isNotEmpty;
    final customColabController =
        TextEditingController(text: initialColaboradores.join(', '));

    // Copia editable local de estado para guardar junto con metros/notas y colaboradores
    final Map<String, dynamic> draftUpdates = {};
    bool saving = false;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (modalCtx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 16,
                right: 16,
                top: 16,
                bottom: MediaQuery.of(modalCtx).viewInsets.bottom + 16,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Icon(activeMeta.icon, color: activeMeta.accentColor),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _primaryTitle(row),
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1C1C1A),
                                ),
                              ),
                              if (_secondarySubtitle(row).isNotEmpty)
                                Text(
                                  _secondarySubtitle(row),
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Color(0xFF5F5E5A),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () => Navigator.of(modalCtx).pop(),
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    if (extraFields.isNotEmpty) ...[
                      const Text(
                        'MEDICIONES Y NOTAS EN PLANTA',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                          color: Color(0xFFC55A11),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...extraFields.map((ef) {
                        final isNum = ef.type == SpecializedFieldType.number ||
                            ef.unitHint != null;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: TextField(
                            controller: controllers[ef.key],
                            keyboardType: isNum
                                ? const TextInputType.numberWithOptions(decimal: true)
                                : TextInputType.multiline,
                            maxLines: isNum ? 1 : 3,
                            decoration: InputDecoration(
                              labelText: ef.unitHint != null
                                  ? '${ef.label} (${ef.unitHint})'
                                  : ef.label,
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              filled: true,
                              fillColor: const Color(0xFFFBFBFA),
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 4),
                    ],
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Text(
                            'COLABORADORES QUE TRABAJARON EN ESTE AVANCE',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.4,
                              color: Color(0xFF0C447C),
                            ),
                          ),
                        ),
                        if (hasChipRoster && selectedColaboradores.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFE6F1FB),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              '${selectedColaboradores.length} sel.',
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0C447C),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    if (hasChipRoster)
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: rosterEntries.map((person) {
                          final nombre = person['nombre'] ?? '';
                          final rawRol = person['rol'] ?? '';
                          final labelText = rawRol.isEmpty
                              ? nombre
                              : '$nombre (${rawRol == 'supervisor' ? 'Sup.' : 'Colab.'})';
                          final selected = selectedColaboradores.any(
                            (n) => n.toLowerCase() == nombre.toLowerCase(),
                          );
                          return FilterChip(
                            selected: selected,
                            label: Text(
                              labelText,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: selected
                                    ? const Color(0xFF0C447C)
                                    : const Color(0xFF5F5E5A),
                              ),
                            ),
                            selectedColor: const Color(0xFFE6F1FB),
                            checkmarkColor: const Color(0xFF0C447C),
                            backgroundColor: const Color(0xFFF7F7F5),
                            side: BorderSide(
                              color: selected
                                  ? const Color(0xFF0C447C)
                                  : const Color(0xFFE3E1D9),
                            ),
                            onSelected: (isSelected) {
                              setModalState(() {
                                selectedColaboradores.removeWhere(
                                  (n) => n.toLowerCase() == nombre.toLowerCase(),
                                );
                                if (isSelected) {
                                  selectedColaboradores.add(nombre);
                                }
                              });
                            },
                          );
                        }).toList(),
                      )
                    else ...[
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(10),
                        margin: const EdgeInsets.only(bottom: 10),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF7F7F5),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFE3E1D9)),
                        ),
                        child: const Text(
                          'Aún no hay personal asignado en la ficha de este proyecto. El administrador puede agregarlo en "Editar Ficha" para seleccionarlo con un toque.',
                          style: TextStyle(fontSize: 11, color: Color(0xFF5F5E5A)),
                        ),
                      ),
                      TextField(
                        controller: customColabController,
                        decoration: InputDecoration(
                          labelText: 'Colaboradores (separados por coma)',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          filled: true,
                          fillColor: const Color(0xFFFBFBFA),
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    ElevatedButton.icon(
                      onPressed: saving
                          ? null
                          : () async {
                              setModalState(() => saving = true);
                              for (final ef in extraFields) {
                                final txt = controllers[ef.key]!.text.trim();
                                if (ef.type == SpecializedFieldType.number) {
                                  draftUpdates[ef.key] = double.tryParse(txt) ?? 0;
                                } else {
                                  draftUpdates[ef.key] = txt;
                                }
                              }
                              draftUpdates['colaboradores'] = hasChipRoster
                                  ? selectedColaboradores.join(', ')
                                  : customColabController.text
                                      .split(',')
                                      .map((s) => s.trim())
                                      .where((s) => s.isNotEmpty)
                                      .join(', ');
                              await _saveBatchFieldsForRow(rowId, draftUpdates);
                              if (modalCtx.mounted) Navigator.of(modalCtx).pop();
                            },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF1C1C1A),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: saving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save),
                      label: Text(
                        saving ? 'Guardando...' : 'Guardar Avance y Colaboradores',
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    customColabController.dispose();
    for (final c in controllers.values) {
      c.dispose();
    }
  }
}
