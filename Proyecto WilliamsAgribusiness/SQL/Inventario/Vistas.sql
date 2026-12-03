CREATE OR ALTER VIEW dbo.vw_InventarioGeneral
AS
SELECT
    i.IdInventario,
    p.IdProducto,
    p.CodigoProducto,
    p.NombreProducto,
    p.Categoria,
    p.UnidadMedida,
    p.PrecioVentaBase,
    i.IdCultivo,
    i.CantidadDisponible,
    i.StockMinimo,
    i.Ubicacion,
    i.FechaActualizacion,
    dbo.fn_EstadoStock(i.IdInventario) AS EstadoStock,
    dbo.fn_ValorTotalInventario(i.IdInventario) AS ValorTotalInventario
FROM dbo.Inventario AS i
INNER JOIN dbo.Producto AS p
    ON p.IdProducto = i.IdProducto;
GO

CREATE OR ALTER VIEW dbo.vw_InventarioStockBajo
AS
SELECT
    i.IdInventario,
    p.IdProducto,
    p.CodigoProducto,
    p.NombreProducto,
    p.Categoria,
    p.UnidadMedida,
    i.IdCultivo,
    i.CantidadDisponible,
    i.StockMinimo,
    (i.StockMinimo - i.CantidadDisponible) AS CantidadFaltante,
    i.Ubicacion,
    i.FechaActualizacion,
    dbo.fn_EstadoStock(i.IdInventario) AS EstadoStock
FROM dbo.Inventario AS i
INNER JOIN dbo.Producto AS p
    ON p.IdProducto = i.IdProducto
WHERE i.CantidadDisponible <= i.StockMinimo;
GO

CREATE OR ALTER VIEW dbo.vw_ResumenMovimientosInventario
AS
SELECT
    m.IdMovimiento,
    m.IdInventario,
    p.IdProducto,
    p.CodigoProducto,
    p.NombreProducto,
    i.IdCultivo,
    m.TipoMovimiento,
    m.Cantidad,
    p.UnidadMedida,
    m.FechaMovimiento,
    m.Motivo,
    m.ReferenciaDocumento,
    m.Observaciones,
    i.Ubicacion
FROM dbo.MovimientoInventario AS m
INNER JOIN dbo.Inventario AS i
    ON i.IdInventario = m.IdInventario
INNER JOIN dbo.Producto AS p
    ON p.IdProducto = i.IdProducto;
GO