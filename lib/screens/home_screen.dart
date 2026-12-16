// lib/screens/home_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/movimiento_cubit.dart';
import '../cubits/movimiento_state.dart';
import '../data/database.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Row(
          children: [
            const Text('🦜', style: TextStyle(fontSize: 28)),
            const SizedBox(width: 8),
            RichText(
              text: const TextSpan(
                children: [
                  TextSpan(
                    text: 'Tuki',
                    style: TextStyle(
                      color: Color(0xFFFCD535),
                      fontWeight: FontWeight.bold,
                      fontSize: 24,
                    ),
                  ),
                  TextSpan(
                    text: ' Finanzas',
                    style: TextStyle(color: Colors.white, fontSize: 20),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          // BOTÓN DE SINCRONIZACIÓN REAL
          IconButton(
            icon: BlocBuilder<MovimientoCubit, MovimientoState>(
              buildWhen: (a, b) => a.isSyncing != b.isSyncing,
              builder: (_, s) => s.isSyncing
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Color(0xFFFCD535),
                      ),
                    )
                  : const Icon(Icons.cloud_sync, color: Color(0xFFFCD535)),
            ),
            tooltip: 'Sincronizar',
            onPressed: () async {
              final messenger = ScaffoldMessenger.of(context);
              final msg = await context.read<MovimientoCubit>().sincronizar();
              messenger.showSnackBar(SnackBar(content: Text(msg)));
            },
          ),
        ],
      ),
      body: BlocBuilder<MovimientoCubit, MovimientoState>(
        builder: (context, state) {
          if (state.isLoading) {
            return const Center(
              child: CircularProgressIndicator(color: Color(0xFFFCD535)),
            );
          }

          if (state.movimientos.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text('🦜', style: TextStyle(fontSize: 80)),
                  const SizedBox(height: 16),
                  Text(
                    '¡Hola! Soy Tuki.\nAún no tienes movimientos.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey[400], fontSize: 18),
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: state.movimientos.length,
            itemBuilder: (context, index) {
              final mov = state.movimientos[index];
              final esGasto = mov.tipo == 'GASTO';
              final colorMonto = esGasto
                  ? const Color(0xFFF6465D)
                  : const Color(0xFF0ECB81);
              final sincronizado = mov.syncStatus == SyncStatus.synced;
              final colorEstado = sincronizado
                  ? const Color(0xFF0ECB81)
                  : const Color(0xFFFCD535);

              return Container(
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFF2B3139),
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  // Tocar para EDITAR
                  onTap: () => _mostrarFormulario(context, existente: mov),
                  leading: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: colorMonto.withOpacity(0.15),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      esGasto ? Icons.arrow_downward : Icons.arrow_upward,
                      color: colorMonto,
                    ),
                  ),
                  title: Text(
                    mov.descripcion,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  subtitle: Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: colorEstado.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            sincronizado ? '🟢 Sincronizado' : '🟡 Pendiente',
                            style: TextStyle(
                              fontSize: 10,
                              color: colorEstado,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '${esGasto ? '-' : '+'} Bs ${mov.monto.toStringAsFixed(2)}',
                        style: TextStyle(
                          color: colorMonto,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      IconButton(
                        icon: Icon(
                          Icons.delete_outline,
                          color: Colors.grey[500],
                        ),
                        onPressed: () {
                          context.read<MovimientoCubit>().eliminarMovimiento(
                            mov.id,
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _mostrarFormulario(context),
        backgroundColor: const Color(0xFFFCD535),
        foregroundColor: Colors.black,
        icon: const Icon(Icons.add),
        label: const Text(
          'Nuevo',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
    );
  }

  // Formulario para CREAR (existente == null) o EDITAR (existente != null)
  void _mostrarFormulario(BuildContext context, {Movimiento? existente}) {
    final descController = TextEditingController(text: existente?.descripcion);
    final montoController = TextEditingController(
      text: existente?.monto.toString(),
    );
    String tipoSeleccionado = existente?.tipo ?? 'GASTO';

    showDialog(
      context: context,
      builder: (dialogContext) {
        // StatefulBuilder: permite que el dropdown cambie dentro del diálogo
        return StatefulBuilder(
          builder: (_, setDialogState) {
            return AlertDialog(
              backgroundColor: const Color(0xFF181A20),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
              title: Text(
                existente == null
                    ? 'Registrar Movimiento'
                    : 'Editar Movimiento',
                style: const TextStyle(color: Colors.white),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: descController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Descripción',
                      labelStyle: TextStyle(color: Colors.grey),
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextField(
                    controller: montoController,
                    style: const TextStyle(color: Colors.white),
                    decoration: const InputDecoration(
                      labelText: 'Monto (Bs)',
                      labelStyle: TextStyle(color: Colors.grey),
                    ),
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: const Color(0xFF2B3139),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<String>(
                        value: tipoSeleccionado,
                        dropdownColor: const Color(0xFF2B3139),
                        isExpanded: true,
                        icon: const Icon(
                          Icons.arrow_drop_down,
                          color: Color(0xFFFCD535),
                        ),
                        items: ['GASTO', 'INGRESO'].map((String value) {
                          return DropdownMenuItem<String>(
                            value: value,
                            child: Text(
                              value,
                              style: const TextStyle(color: Colors.white),
                            ),
                          );
                        }).toList(),
                        onChanged: (nuevoValor) {
                          setDialogState(() => tipoSeleccionado = nuevoValor!);
                        },
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text(
                    'Cancelar',
                    style: TextStyle(color: Colors.grey),
                  ),
                ),
                ElevatedButton(
                  onPressed: () {
                    final monto = double.tryParse(montoController.text) ?? 0.0;
                    if (descController.text.isNotEmpty && monto > 0) {
                      final cubit = context.read<MovimientoCubit>();
                      if (existente == null) {
                        cubit.agregarMovimiento(
                          descController.text,
                          monto,
                          tipoSeleccionado,
                        );
                      } else {
                        cubit.editarMovimiento(
                          existente.id,
                          descController.text,
                          monto,
                          tipoSeleccionado,
                        );
                      }
                      Navigator.pop(dialogContext);
                    }
                  },
                  child: const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
    );
  }
}
