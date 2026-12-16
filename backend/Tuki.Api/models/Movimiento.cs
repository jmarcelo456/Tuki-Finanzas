using Microsoft.EntityFrameworkCore;

public class Movimiento
{
    public Guid Id { get; set; }
    public string Descripcion { get; set; } = string.Empty;
    [Precision(18, 2)] public decimal Monto { get; set; }
    public string Tipo { get; set; } = "GASTO";
    public string CuentaId { get; set; } = string.Empty; // texto, sin FK
    public long UpdatedAtMs { get; set; }
    public bool IsDeleted { get; set; }
}