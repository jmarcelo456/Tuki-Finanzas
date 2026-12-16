using Microsoft.AspNetCore.Mvc;

[ApiController]
[Route("api/sync")]
public class SyncController : ControllerBase
{
    private readonly ISyncRepository _repo;
    public SyncController(ISyncRepository repo) => _repo = repo;

    [HttpGet("pull")]
    public async Task<IActionResult> Pull([FromQuery] long since = 0) =>
        Ok(await _repo.ObtenerCambiosDesdeAsync(since));

    [HttpPost("push")]
    public async Task<IActionResult> Push([FromBody] List<MovimientoSyncDto> lote)
    {
        var (ins, act, lww) = await _repo.ProcesarLoteAsync(lote);
        return Ok(new { insertados = ins, actualizados = act, conflictosServidorGana = lww });
    }
}