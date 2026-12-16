public interface ISyncRepository
{
    Task<List<MovimientoSyncDto>> ObtenerCambiosDesdeAsync(long sinceMs);
    Task<(int Insertados, int Actualizados, int RechazadosPorLww)> ProcesarLoteAsync(List<MovimientoSyncDto> lote);
}