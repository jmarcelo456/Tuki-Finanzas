// lib/cubits/movimiento_state.dart
import '../data/database.dart';

class MovimientoState {
  final List<Movimiento> movimientos;
  final bool isLoading;
  final bool isSyncing;
  final String? errorMessage;

  const MovimientoState({
    this.movimientos = const [],
    this.isLoading = false,
    this.isSyncing = false,
    this.errorMessage,
  });

  MovimientoState copyWith({
    List<Movimiento>? movimientos,
    bool? isLoading,
    bool? isSyncing,
    String? errorMessage,
    bool clearError = false,
  }) {
    return MovimientoState(
      movimientos: movimientos ?? this.movimientos,
      isLoading: isLoading ?? this.isLoading,
      isSyncing: isSyncing ?? this.isSyncing,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}
