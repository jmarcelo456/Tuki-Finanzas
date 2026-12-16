using Microsoft.EntityFrameworkCore;

public class SyncRepository : ISyncRepository
{
    private readonly ApplicationDbContext _context;
    public SyncRepository(ApplicationDbContext context) => _context = context;

    public async Task<List<MovimientoSyncDto>> ObtenerCambiosDesdeAsync(long sinceMs) =>
        await _context.Movimientos
            .AsNoTracking()
            .Where(m => m.UpdatedAtMs > sinceMs) // incluye IsDeleted = true
            .Select(m => new MovimientoSyncDto(m.Id, m.Descripcion, m.Monto,
                m.Tipo, m.CuentaId, m.UpdatedAtMs, m.IsDeleted))
            .ToListAsync();

    public async Task<(int, int, int)> ProcesarLoteAsync(List<MovimientoSyncDto> lote)
    {
        int ins = 0, act = 0, lww = 0;
        await using var tx = await _context.Database.BeginTransactionAsync();

        foreach (var dto in lote)
        {
            var existente = await _context.Movimientos.FirstOrDefaultAsync(m => m.Id == dto.Id);

            if (existente == null)
            {
                if (dto.IsDeleted) continue; // creado y borrado offline
                _context.Movimientos.Add(new Movimiento
                {
                    Id = dto.Id, Descripcion = dto.Descripcion, Monto = dto.Monto,
                    Tipo = dto.Tipo, CuentaId = dto.CuentaId,
                    UpdatedAtMs = dto.UpdatedAtMs, IsDeleted = false
                });
                ins++;
            }
            else if (dto.UpdatedAtMs > existente.UpdatedAtMs)
            {
                existente.Descripcion = dto.Descripcion;
                existente.Monto = dto.Monto;
                existente.Tipo = dto.Tipo;
                existente.CuentaId = dto.CuentaId;
                existente.UpdatedAtMs = dto.UpdatedAtMs;
                existente.IsDeleted = dto.IsDeleted;
                act++;
            }
            else lww++; // servidor más nuevo o reintento idempotente
        }

        await _context.SaveChangesAsync();
        await tx.CommitAsync();
        return (ins, act, lww);
    }
}