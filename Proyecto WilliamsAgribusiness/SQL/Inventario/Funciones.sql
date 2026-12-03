CREATE OR ALTER FUNCTION dbo.fn_EstadoStock
(
    @IdInventario INT
)
RETURNS VARCHAR(20)
AS
BEGIN
    DECLARE @Cantidad DECIMAL(12,2);
    DECLARE @StockMinimo DECIMAL(12,2);
    DECLARE @Estado VARCHAR(20);

    SELECT
        @Cantidad = CantidadDisponible,
        @StockMinimo = StockMinimo
    FROM dbo.Inventario
    WHERE IdInventario = @IdInventario;

    IF @Cantidad IS NULL
        SET @Estado = 'No encontrado';
    ELSE IF @Cantidad = 0
        SET @Estado = 'Agotado';
    ELSE IF @Cantidad <= @StockMinimo
        SET @Estado = 'Stock bajo';
    ELSE
        SET @Estado = 'Disponible';

    RETURN @Estado;
END;
GO

CREATE OR ALTER FUNCTION dbo.fn_ValorTotalInventario
(
    @IdInventario INT
)
RETURNS DECIMAL(18,2)
AS
BEGIN
    DECLARE @ValorTotal DECIMAL(18,2);

    SELECT @ValorTotal = CONVERT(DECIMAL(18,2),
                                 i.CantidadDisponible * p.PrecioVentaBase)
    FROM dbo.Inventario AS i
    INNER JOIN dbo.Producto AS p
        ON p.IdProducto = i.IdProducto
    WHERE i.IdInventario = @IdInventario;

    RETURN @ValorTotal;
END;
GO