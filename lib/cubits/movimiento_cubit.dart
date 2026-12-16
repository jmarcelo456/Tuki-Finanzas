// lib/cubits/movimiento_cubit.dart
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:uuid/uuid.dart';

import 'movimiento_state.dart';
import '../data/database.dart';
import '../data/sync_engine.dart';

class MovimientoCubit extends Cubit<MovimientoState> {
  final AppDatabase db;
  final SyncEngine syncEngine;
  final _uuid = const Uuid();
  StreamSubscription<List<Movimiento>>? _sub;

  MovimientoCubit(this.db, this.syncEngine)
    : super(const MovimientoState(isLoading: true)) {
    _sub = db.watchActivos().listen(
      (lista) => emit(
        state.copyWith(movimientos: lista, isLoading: false, clearError: true),
      ),
      onError: (e) =>
          emit(state.copyWith(isLoading: false, errorMessage: e.toString())),
    );
  }

  Future<void> agregarMovimiento(
    String descripcion,
    double monto,
    String tipo,
  ) => db.insertar(_uuid.v4(), descripcion, monto, tipo, 'cuenta_1');

  Future<void> editarMovimiento(
    String id,
    String descripcion,
    double monto,
    String tipo,
  ) => db.editar(id, descripcion, monto, tipo);

  Future<void> eliminarMovimiento(String id) => db.eliminar(id);

  /// Devuelve el mensaje a mostrar en un SnackBar
  Future<String> sincronizar() async {
    if (state.isSyncing) return 'Sincronización en curso...';
    emit(state.copyWith(isSyncing: true));
    try {
      final resumen = await syncEngine.synchronize();
      return 'Sincronizado ✅ $resumen';
    } catch (_) {
      return 'Sin conexión con el servidor. Tus datos siguen guardados 🟡';
    } finally {
      emit(state.copyWith(isSyncing: false));
    }
  }

  @override
  Future<void> close() {
    _sub?.cancel();
    return super.close();
  }
}
