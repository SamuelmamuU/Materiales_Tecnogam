import { Test, TestingModule } from '@nestjs/testing';
import {
  AvancesEspecializadosService,
  ORANGE_COLUMNS,
} from './avances-especializados.service';
import { PrismaService } from '../prisma/prisma.service';
import { Rol } from '@prisma/client';
import { ForbiddenException, NotFoundException } from '@nestjs/common';

describe('AvancesEspecializadosService', () => {
  let service: AvancesEspecializadosService;
  let prisma: Partial<PrismaService>;

  beforeEach(async () => {
    prisma = {
      proyecto: {
        findUnique: jest
          .fn()
          .mockResolvedValue({ id: 'proj-1', fechaCulminacion: null }),
      } as any,
      usuario: {
        findUnique: jest
          .fn()
          .mockResolvedValue({ id: 'user-1', nombre: 'Supervisor Prueba' }),
      } as any,
      avanceInstrumentacion: {
        findMany: jest.fn().mockResolvedValue([
          {
            id: 'row-1',
            proyectoId: 'proj-1',
            item: 1,
            tag: 'LI001',
            instaladoPlanta: '0',
            celdasAudit: {
              instaladoPlanta: {
                usuarioId: 'admin-1',
                usuarioNombre: 'Admin',
                fechaEdicion: '2026-10-18T10:00:00Z',
              },
            },
          },
        ]),
        findUnique: jest.fn().mockResolvedValue({
          id: 'row-1',
          proyectoId: 'proj-1',
          item: 1,
          tag: 'LI001',
          instaladoPlanta: '0',
          celdasAudit: {},
        }),
        update: jest.fn().mockImplementation(({ data }) => ({
          id: 'row-1',
          proyectoId: 'proj-1',
          item: 1,
          tag: 'LI001',
          ...data,
        })),
        count: jest.fn().mockResolvedValue(1),
        delete: jest.fn().mockResolvedValue({ id: 'row-1' }),
        deleteMany: jest.fn().mockResolvedValue({ count: 1 }),
      } as any,
      avanceTrayectoria: {
        findMany: jest.fn().mockResolvedValue([
          {
            id: 'tray-1',
            proyectoId: 'proj-1',
            item: 1,
            trayectoria: 'TR-01 Subestación',
            longitud: '45 m',
            noCircuitos: '4',
            soporteria: '0',
            canalizacion: '0',
            cableado: '0',
            encinchado: '0',
            llegadaCampo: '0',
            etiquetadoCampo: '0',
            conexionCampo: '0',
            llegadaTab: '0',
            etiquetadoTab: '0',
            conexionTab: '0',
            celdasAudit: {},
          },
        ]),
        findUnique: jest.fn().mockResolvedValue({
          id: 'tray-1',
          proyectoId: 'proj-1',
          item: 1,
          trayectoria: 'TR-01 Subestación',
          soporteria: '0',
          celdasAudit: {},
        }),
        create: jest.fn().mockImplementation(({ data }) => ({
          id: 'tray-new',
          ...data,
        })),
        createMany: jest.fn().mockResolvedValue({ count: 2 }),
        update: jest.fn().mockImplementation(({ data }) => ({
          id: 'tray-1',
          proyectoId: 'proj-1',
          ...data,
        })),
        count: jest.fn().mockResolvedValue(1),
        delete: jest.fn().mockResolvedValue({ id: 'tray-1' }),
        deleteMany: jest.fn().mockResolvedValue({ count: 1 }),
      } as any,
      avanceLuminaria: {
        findMany: jest.fn().mockResolvedValue([
          {
            id: 'lum-1',
            proyectoId: 'proj-1',
            item: 1,
            tagInterno: 'LUM-001',
            ubicacion: 'Nivel 1',
            soporteria: 'Pendiente',
            soporteriaCliente: 'Pendiente',
            preparacionMontaje: 'Pendiente',
            montaje: '0',
            conexion: '0',
            prueba: '0',
            celdasAudit: {},
          },
        ]),
        findUnique: jest.fn().mockResolvedValue({
          id: 'lum-1',
          proyectoId: 'proj-1',
          item: 1,
          tagInterno: 'LUM-001',
          soporteria: 'Pendiente',
          montaje: '0',
          celdasAudit: {},
        }),
        create: jest.fn().mockImplementation(({ data }) => ({
          id: 'lum-new',
          ...data,
        })),
        createMany: jest.fn().mockResolvedValue({ count: 2 }),
        update: jest.fn().mockImplementation(({ data }) => ({
          id: 'lum-1',
          proyectoId: 'proj-1',
          ...data,
        })),
        count: jest.fn().mockResolvedValue(1),
        delete: jest.fn().mockResolvedValue({ id: 'lum-1' }),
        deleteMany: jest.fn().mockResolvedValue({ count: 1 }),
      } as any,
      avanceCeldaAuditoria: {
        createMany: jest.fn().mockResolvedValue({ count: 1 }),
        deleteMany: jest.fn().mockResolvedValue({ count: 1 }),
      } as any,
    };

    const module: TestingModule = await Test.createTestingModule({
      providers: [
        AvancesEspecializadosService,
        { provide: PrismaService, useValue: prisma },
      ],
    }).compile();

    service = module.get<AvancesEspecializadosService>(
      AvancesEspecializadosService,
    );
  });

  it('debe suprimir celdasAudit cuando el rol es supervisor', async () => {
    const res = await service.getRows('proj-1', 'instrumentacion', {
      id: 'sup-1',
      rol: Rol.supervisor,
    });
    expect(res.rows).toHaveLength(1);
    expect(res.rows[0].celdasAudit).toBeUndefined();
    expect(res.rows[0].tag).toBe('LI001');
  });

  it('debe incluir celdasAudit cuando el rol es administrador', async () => {
    const res = await service.getRows('proj-1', 'instrumentacion', {
      id: 'admin-1',
      rol: Rol.administrador,
    });
    expect(res.rows).toHaveLength(1);
    expect(res.rows[0].celdasAudit).toBeDefined();
    expect(res.rows[0].celdasAudit.instaladoPlanta).toBeDefined();
  });

  it('debe RECHAZAR con 403 Forbidden si un supervisor intenta modificar una columna negra (Admin)', async () => {
    await expect(
      service.updateRow(
        'proj-1',
        'instrumentacion',
        'row-1',
        { tag: 'TAG_HACKEADO' }, // Columna negra
        { id: 'sup-1', rol: Rol.supervisor },
      ),
    ).rejects.toThrow(ForbiddenException);
  });

  it('debe PERMITIR y auditar si un supervisor modifica una columna naranja (Avance)', async () => {
    const res = await service.updateRow(
      'proj-1',
      'instrumentacion',
      'row-1',
      { instaladoPlanta: '1' }, // Columna naranja
      { id: 'sup-1', rol: Rol.supervisor },
    );

    expect(prisma.avanceInstrumentacion!.update).toHaveBeenCalled();
    expect(prisma.avanceCeldaAuditoria!.createMany).toHaveBeenCalled();
    // Como es supervisor, el retorno suprime celdasAudit
    expect(res.celdasAudit).toBeUndefined();
    expect(res.instaladoPlanta).toBe('1');
  });

  it('debe incluir conectorRapido y sensorPosicion en las columnas mutables de valvulas y excluir comisioning', () => {
    expect(ORANGE_COLUMNS.valvulas).toContain('conectorRapido');
    expect(ORANGE_COLUMNS.valvulas).toContain('sensorPosicion');
    expect(ORANGE_COLUMNS.valvulas).not.toContain('comisioning');
    expect(ORANGE_COLUMNS.valvulas).toContain('comisionamiento');
  });

  it('debe generar plantilla CSV para instrumentacion sin Cant ni EVK', () => {
    const { content } = service.generateCsvTemplate('instrumentacion');
    const headerLine = content.split('\n')[0];
    const headers = headerLine.split(',');
    expect(headers).not.toContain('Cant');
    expect(headers).not.toContain('EVK');
    expect(headers).toContain('Item');
    expect(headers).toContain('Tag');
    expect(headers).toContain('Servicio que Suple');
    expect(headers).toContain('Ubicacion');
  });

  it('debe generar plantilla CSV para motor sin las 10 columnas tecnicas eliminadas', () => {
    const { content } = service.generateCsvTemplate('motor');
    const headerLine = content.split('\n')[0];
    const headers = headerLine.split(',');
    expect(headers).not.toContain('FLA Current');
    expect(headers).not.toContain('FLA 1.25 Current');
    expect(headers).not.toContain('Temperature Factor');
    expect(headers).not.toContain('Grouping Factor');
    expect(headers).not.toContain('Wires Per Phase');
    expect(headers).not.toContain('Voltage Loss Factor');
    expect(headers).not.toContain('Cable Length Mts');
    expect(headers).not.toContain('Voltage Loss Pct');
    expect(headers).not.toContain('Wire Gauge');
    expect(headers).not.toContain('Ground Wire Gauge');
    expect(headers).toContain('Part');
    expect(headers).toContain('TAG');
    expect(headers).toContain('Description');
    expect(headers).toContain('Operating Mode');
    expect(headers).toContain('Voltage');
    expect(headers).toContain('HP');
    expect(headers).toContain('Phases');
    expect(headers).toContain('Ubicacion');
    expect(headers).toContain('Tamano Cable');
  });

  describe('Operaciones CRUD para Administrador (Eliminar y Modificar registros)', () => {
    it('debe PERMITIR al administrador modificar columnas negras (especificación técnica)', async () => {
      const res = await service.updateRow(
        'proj-1',
        'instrumentacion',
        'row-1',
        { tag: 'TAG_CORREGIDO', item: 5 },
        { id: 'admin-1', rol: Rol.administrador },
      );

      expect(prisma.avanceInstrumentacion!.update).toHaveBeenCalled();
      expect(res.tag).toBe('TAG_CORREGIDO');
    });

    it('debe PERMITIR al administrador eliminar un registro específico y sus auditorías', async () => {
      const res = await service.deleteRow(
        'proj-1',
        'instrumentacion',
        'row-1',
        { id: 'admin-1', rol: Rol.administrador },
      );

      expect(res.success).toBe(true);
      expect(res.deletedId).toBe('row-1');
      expect(prisma.avanceCeldaAuditoria!.deleteMany).toHaveBeenCalledWith({
        where: { modulo: 'instrumentacion', filaId: 'row-1' },
      });
      expect(prisma.avanceInstrumentacion!.delete).toHaveBeenCalledWith({
        where: { id: 'row-1' },
      });
    });

    it('debe RECHAZAR con 403 Forbidden si un supervisor intenta eliminar un registro', async () => {
      await expect(
        service.deleteRow('proj-1', 'instrumentacion', 'row-1', {
          id: 'sup-1',
          rol: Rol.supervisor,
        }),
      ).rejects.toThrow(ForbiddenException);
    });

    it('debe lanzar NotFoundException si se intenta eliminar una fila inexistente', async () => {
      (prisma.avanceInstrumentacion!.findUnique as jest.Mock).mockResolvedValueOnce(null);

      await expect(
        service.deleteRow('proj-1', 'instrumentacion', 'row-inexistente', {
          id: 'admin-1',
          rol: Rol.administrador,
        }),
      ).rejects.toThrow(NotFoundException);
    });

    it('debe PERMITIR al administrador vaciar todos los registros de una especialidad', async () => {
      const res = await service.clearRows('proj-1', 'instrumentacion', {
        id: 'admin-1',
        rol: Rol.administrador,
      });

      expect(res.success).toBe(true);
      expect(res.deletedCount).toBe(1);
      expect(prisma.avanceInstrumentacion!.deleteMany).toHaveBeenCalledWith({
        where: { proyectoId: 'proj-1' },
      });
      expect(prisma.avanceCeldaAuditoria!.deleteMany).toHaveBeenCalled();
    });

    it('debe RECHAZAR con 403 Forbidden si un supervisor intenta vaciar la tabla', async () => {
      await expect(
        service.clearRows('proj-1', 'instrumentacion', {
          id: 'sup-1',
          rol: Rol.supervisor,
        }),
      ).rejects.toThrow(ForbiddenException);
    });
  });

  describe('Nuevos Módulos: Trayectorias y Luminarias, Contactos y Apagadores', () => {
    it('debe definir correctamente las columnas mutables (naranjas) para trayectorias y luminarias', () => {
      expect(ORANGE_COLUMNS.trayectorias).toEqual([
        'soporteria',
        'canalizacion',
        'cableado',
        'encinchado',
        'llegadaCampo',
        'etiquetadoCampo',
        'conexionCampo',
        'llegadaTab',
        'etiquetadoTab',
        'conexionTab',
        'notas',
        'colaboradores',
      ]);
      expect(ORANGE_COLUMNS.luminarias).toEqual([
        'soporteria',
        'soporteriaCliente',
        'preparacionMontaje',
        'montaje',
        'conexion',
        'prueba',
        'notas',
        'colaboradores',
      ]);
    });

    it('debe generar plantilla CSV correcta para trayectorias y luminarias', () => {
      const trayCsv = service.generateCsvTemplate('trayectorias');
      expect(trayCsv.filename).toBe('Plantilla_Trayectorias.csv');
      expect(trayCsv.content.split('\n')[0].split(',')).toEqual([
        'Item',
        'Trayectoria',
        'Longitud',
        'No. Circuitos',
      ]);

      const lumCsv = service.generateCsvTemplate('luminarias');
      expect(lumCsv.filename).toBe('Plantilla_Luminarias.csv');
      expect(lumCsv.content.split('\n')[0].split(',')).toEqual([
        'Item',
        'Tag Interno',
        'Ubicacion',
      ]);
    });

    it('debe PERMITIR al administrador crear, importar CSV y vaciar en trayectorias y luminarias', async () => {
      const createdTray = await service.createRow(
        'proj-1',
        'trayectorias',
        { trayectoria: 'TR-10', longitud: '25m', noCircuitos: '3' },
        { id: 'admin-1', rol: Rol.administrador },
      );
      expect(createdTray.trayectoria).toBe('TR-10');

      const importedLum = await service.importFromCsv(
        'proj-1',
        'luminarias',
        'Item,Tag Interno,Ubicacion\n1,LUM-10,Bodega\n2,APG-20,Acceso',
        { id: 'admin-1', rol: Rol.administrador },
      );
      expect(importedLum.success).toBe(true);
      expect(importedLum.count).toBe(2);

      const clearedTray = await service.clearRows('proj-1', 'trayectorias', {
        id: 'admin-1',
        rol: Rol.administrador,
      });
      expect(clearedTray.deletedCount).toBe(1);
    });

    it('debe PERMITIR al supervisor editar columnas naranjas en luminarias y RECHAZAR columnas negras', async () => {
      const ok = await service.updateRow(
        'proj-1',
        'luminarias',
        'lum-1',
        { soporteria: 'Listo', montaje: '1' },
        { id: 'sup-1', rol: Rol.supervisor },
      );
      expect(prisma.avanceLuminaria!.update).toHaveBeenCalled();
      expect(ok.celdasAudit).toBeUndefined();

      await expect(
        service.updateRow(
          'proj-1',
          'luminarias',
          'lum-1',
          { tagInterno: 'HACKEADO' },
          { id: 'sup-1', rol: Rol.supervisor },
        ),
      ).rejects.toThrow(ForbiddenException);
    });

    it('debe PERMITIR al supervisor editar columnas naranjas en trayectorias y RECHAZAR columnas negras', async () => {
      const ok = await service.updateRow(
        'proj-1',
        'trayectorias',
        'tray-1',
        { soporteria: '1', conexionTab: '1' },
        { id: 'sup-1', rol: Rol.supervisor },
      );
      expect(prisma.avanceTrayectoria!.update).toHaveBeenCalled();
      expect(ok.celdasAudit).toBeUndefined();

      await expect(
        service.updateRow(
          'proj-1',
          'trayectorias',
          'tray-1',
          { longitud: '999m' },
          { id: 'sup-1', rol: Rol.supervisor },
        ),
      ).rejects.toThrow(ForbiddenException);
    });

    it('debe incluir colaboradores en ORANGE_COLUMNS y permitir al supervisor reportar colaboradores en todos los módulos especializados', async () => {
      for (const mod of [
        'instrumentacion',
        'valvulas',
        'motor',
        'trayectorias',
        'luminarias',
      ]) {
        expect(ORANGE_COLUMNS[mod]).toContain('colaboradores');
      }

      const instRes = await service.updateRow(
        'proj-1',
        'instrumentacion',
        'row-1',
        { colaboradores: 'Juan Pérez, Ana López' },
        { id: 'sup-1', rol: Rol.supervisor },
      );
      expect(prisma.avanceInstrumentacion!.update).toHaveBeenCalled();
      expect(instRes.colaboradores).toBe('Juan Pérez, Ana López');
    });
  });
});
