public record MovimientoSyncDto(Guid Id, string Descripcion, decimal Monto,
    string Tipo, string CuentaId, long UpdatedAtMs, bool IsDeleted);