IF OBJECT_ID('dbo.fn_CalcularSubtotalLinea', 'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_CalcularSubtotalLinea;
GO

CREATE FUNCTION dbo.fn_CalcularSubtotalLinea (
    @Cantidad DECIMAL(10,2),
    @PrecioUnitario DECIMAL(12,2),
    @PorcentajeDescuento DECIMAL(5,2)
)
RETURNS DECIMAL(14,2)
AS
BEGIN
    DECLARE @Bruto DECIMAL(14,2) = @Cantidad * @PrecioUnitario;
    RETURN @Bruto - (@Bruto * (@PorcentajeDescuento / 100.0));
END;
GO

IF OBJECT_ID('dbo.fn_CalcularDiasAtrasoPago', 'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_CalcularDiasAtrasoPago;
GO

CREATE FUNCTION dbo.fn_CalcularDiasAtrasoPago (
    @FechaVencimiento DATE,
    @EstadoVenta VARCHAR(15)
)
RETURNS INT
AS
BEGIN
    IF @EstadoVenta IN ('Pagada', 'Anulada')
        RETURN 0;
    DECLARE @Dias INT = DATEDIFF(DAY, @FechaVencimiento, CAST(GETDATE() AS DATE));
    RETURN CASE WHEN @Dias > 0 THEN @Dias ELSE 0 END;
END;
GO
