import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

part 'database.g.dart';

enum SyncStatus { synced, pendingInsert, pendingUpdate, pendingDelete }

int nowMs() => DateTime.now().toUtc().millisecondsSinceEpoch;

class Movimientos extends Table {
  TextColumn get id => text()(); // UUID v4 generado offline
  TextColumn get descripcion => text()();
  RealColumn get monto => real()();
  TextColumn get tipo => text()(); // 'GASTO' | 'INGRESO'
  TextColumn get cuentaId => text()();
  IntColumn get syncStatus => intEnum<SyncStatus>()();
  IntColumn get updatedAtMs => integer()(); // epoch UTC en ms
  BoolColumn get isDeleted => boolean().withDefault(const Constant(false))();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Movimientos])
class AppDatabase extends _$AppDatabase {
  AppDatabase() : super(_open());

  @override
  int get schemaVersion => 1;

  // SSOT: la UI solo observa este stream
  Stream<List<Movimiento>> watchActivos() =>
      (select(movimientos)
            ..where((t) => t.isDeleted.equals(false))
            ..orderBy([(t) => OrderingTerm.desc(t.updatedAtMs)]))
          .watch();

  Future<Movimiento?> _porId(String id) =>
      (select(movimientos)..where((t) => t.id.equals(id))).getSingleOrNull();

  Future<void> insertar(
    String id,
    String descripcion,
    double monto,
    String tipo,
    String cuentaId,
  ) {
    return into(movimientos).insert(
      MovimientosCompanion.insert(
        id: id,
        descripcion: descripcion,
        monto: monto,
        tipo: tipo,
        cuentaId: cuentaId,
        syncStatus: SyncStatus.pendingInsert,
        updatedAtMs: nowMs(),
      ),
    );
  }

  Future<void> editar(
    String id,
    String descripcion,
    double monto,
    String tipo,
  ) async {
    final m = await _porId(id);
    if (m == null) return;
    // Si nunca se subió, sigue siendo insert pendiente
    final estado = m.syncStatus == SyncStatus.pendingInsert
        ? SyncStatus.pendingInsert
        : SyncStatus.pendingUpdate;
    await (update(movimientos)..where((t) => t.id.equals(id))).write(
      MovimientosCompanion(
        descripcion: Value(descripcion),
        monto: Value(monto),
        tipo: Value(tipo),
        syncStatus: Value(estado),
        updatedAtMs: Value(nowMs()),
      ),
    );
  }

  // Borrado lógico (NO físico)
  Future<void> eliminar(String id) async {
    final m = await _porId(id);
    if (m == null) return;
    if (m.syncStatus == SyncStatus.pendingInsert) {
      // El servidor nunca lo conoció: se puede borrar directo
      await (delete(movimientos)..where((t) => t.id.equals(id))).go();
      return;
    }
    await (update(movimientos)..where((t) => t.id.equals(id))).write(
      MovimientosCompanion(
        isDeleted: const Value(true),
        syncStatus: const Value(SyncStatus.pendingDelete),
        updatedAtMs: Value(nowMs()),
      ),
    );
  }
}

LazyDatabase _open() => LazyDatabase(() async {
  final dir = await getApplicationDocumentsDirectory();
  return NativeDatabase.createInBackground(
    File(p.join(dir.path, 'tuki_drift.db')),
  );
});
