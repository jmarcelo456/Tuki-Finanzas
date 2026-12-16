import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'database.dart';

class SyncEngine {
  final AppDatabase db;
  final String baseUrl; // ej: http://10.0.2.2:5050/api/sync
  final SharedPreferences prefs;

  SyncEngine(this.db, this.baseUrl, this.prefs);

  static const _kLastSync = 'lastSyncMs';
  int get lastSyncMs => prefs.getInt(_kLastSync) ?? 0;

  /// Devuelve un resumen para mostrar en la UI. Lanza excepción si no hay red.
  Future<String> synchronize() async {
    // 1. PUSH
    final pending = await (db.select(
      db.movimientos,
    )..where((t) => t.syncStatus.equalsValue(SyncStatus.synced).not())).get();

    if (pending.isNotEmpty) {
      // HTTP FUERA de la transacción SQLite
      await _sendPushBatch(pending);

      await db.transaction(() async {
        for (final item in pending) {
          if (item.isDeleted) {
            await (db.delete(
              db.movimientos,
            )..where((t) => t.id.equals(item.id))).go();
          } else {
            await (db.update(
              db.movimientos,
            )..where((t) => t.id.equals(item.id))).write(
              const MovimientosCompanion(syncStatus: Value(SyncStatus.synced)),
            );
          }
        }
      });
    }

    // 2. PULL
    final remoteList = await _fetchRemoteChanges(lastSyncMs);
    var maxMs = lastSyncMs;

    await db.transaction(() async {
      for (final r in remoteList) {
        if ((r['updatedAtMs'] as int) > maxMs) maxMs = r['updatedAtMs'] as int;

        final id = r['id'] as String;
        final remoteMs = r['updatedAtMs'] as int;
        final local = await (db.select(
          db.movimientos,
        )..where((t) => t.id.equals(id))).getSingleOrNull();

        final remoteGana =
            local == null ||
            local.syncStatus == SyncStatus.synced ||
            remoteMs > local.updatedAtMs;

        if (!remoteGana) continue; // LWW: gana el local, se subirá luego

        if (r['isDeleted'] == true) {
          await (db.delete(db.movimientos)..where((t) => t.id.equals(id))).go();
        } else {
          await db
              .into(db.movimientos)
              .insertOnConflictUpdate(
                MovimientosCompanion.insert(
                  id: id,
                  descripcion: r['descripcion'] as String,
                  monto: (r['monto'] as num).toDouble(),
                  tipo: r['tipo'] as String,
                  cuentaId: r['cuentaId'] as String,
                  syncStatus: SyncStatus.synced,
                  updatedAtMs: remoteMs,
                ),
              );
        }
      }
    });

    await prefs.setInt(_kLastSync, maxMs);
    return 'Enviados: ${pending.length} · Recibidos: ${remoteList.length}';
  }

  Future<void> _sendPushBatch(List<Movimiento> items) async {
    final body = jsonEncode(
      items
          .map(
            (m) => {
              'id': m.id,
              'descripcion': m.descripcion,
              'monto': m.monto,
              'tipo': m.tipo,
              'cuentaId': m.cuentaId,
              'updatedAtMs': m.updatedAtMs,
              'isDeleted': m.isDeleted,
            },
          )
          .toList(),
    );

    final res = await http
        .post(
          Uri.parse('$baseUrl/push'),
          headers: {'Content-Type': 'application/json'},
          body: body,
        )
        .timeout(const Duration(seconds: 10));

    if (res.statusCode != 200) {
      throw Exception('Push falló (${res.statusCode})');
    }
  }

  Future<List<Map<String, dynamic>>> _fetchRemoteChanges(int since) async {
    final res = await http
        .get(Uri.parse('$baseUrl/pull?since=$since'))
        .timeout(const Duration(seconds: 10));

    if (res.statusCode != 200) {
      throw Exception('Pull falló (${res.statusCode})');
    }
    return (jsonDecode(res.body) as List).cast<Map<String, dynamic>>();
  }
}
