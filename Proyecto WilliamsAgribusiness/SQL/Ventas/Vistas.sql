IF OBJECT_ID('dbo.vw_KPI_EntregasOTIF', 'V') IS NOT NULL
    DROP VIEW dbo.vw_KPI_EntregasOTIF;
GO

CREATE VIEW dbo.vw_KPI_EntregasOTIF
AS
SELECT 
    e.NombreChofer,
    COUNT(*) AS TotalEntregas,
    SUM(CASE WHEN e.FechaEntregaReal <= e.FechaProgramada AND ISNULL(e.TemperaturaDespacho, 0) <= 6.0 THEN 1 ELSE 0 END) AS EntregasOTIF,
    CAST(SUM(CASE WHEN e.FechaEntregaReal <= e.FechaProgramada AND ISNULL(e.TemperaturaDespacho, 0) <= 6.0 THEN 1.0 ELSE 0 END) / NULLIF(COUNT(*), 0) * 100 AS DECIMAL(5,2)) AS PorcentajeOTIF,
    CAST(AVG(e.TemperaturaDespacho) AS DECIMAL(5,2)) AS TempPromedioC,
    SUM(v.TotalVenta) AS TotalFacturado
FROM Entrega e
INNER JOIN Venta v ON e.IdVenta = v.IdVenta
WHERE e.EstadoEntrega = 'Entregada'
GROUP BY e.NombreChofer;
GO

IF OBJECT_ID('dbo.vw_KPI_VentasPorSegmento', 'V') IS NOT NULL
    DROP VIEW dbo.vw_KPI_VentasPorSegmento;
GO

CREATE VIEW dbo.vw_KPI_VentasPorSegmento
AS
SELECT 
    TipoVenta,
    COUNT(*) AS CantidadVentas,
    SUM(TotalVenta) AS IngresoTotal,
    AVG(TotalVenta) AS TicketPromedio,
    AVG(dbo.fn_CalcularDiasAtrasoPago(FechaVencimientoPago, EstadoVenta)) AS PromedioDiasAtrasoPago
FROM Venta
WHERE EstadoVenta <> 'Anulada'
GROUP BY TipoVenta;
GO

IF OBJECT_ID('dbo.vw_SabanaMineriaDatos', 'V') IS NOT NULL
    DROP VIEW dbo.vw_SabanaMineriaDatos;
GO

CREATE VIEW dbo.vw_SabanaMineriaDatos
AS
SELECT 
    v.IdVenta,
    v.NumeroVenta,
    v.IdCliente,
    CASE DATEPART(WEEKDAY, v.FechaVenta)
        WHEN 1 THEN 'Domingo'
        WHEN 2 THEN 'Lunes'
        WHEN 3 THEN 'Martes'
        WHEN 4 THEN 'Miércoles'
        WHEN 5 THEN 'Jueves'
        WHEN 6 THEN 'Viernes'
        WHEN 7 THEN 'Sábado'
    END AS DiaSemanaVenta,
    MONTH(v.FechaVenta) AS MesVenta,
    v.TipoVenta,
    v.TotalVenta,
    dbo.fn_CalcularDiasAtrasoPago(v.FechaVencimientoPago, v.EstadoVenta) AS DiasAtrasoPago,
    dv.IdProducto,
    dv.LoteProduccion,
    dv.Cantidad AS KgVendidos,
    dv.PrecioUnitario,
    e.NombreChofer,
    e.TemperaturaDespacho,
    DATEDIFF(MINUTE, e.FechaProgramada, e.FechaEntregaReal) AS MinutosDesviacion,
    CASE WHEN e.FechaEntregaReal > e.FechaProgramada OR e.TemperaturaDespacho > 6.0 THEN 1 ELSE 0 END AS TuvoIncidencia
FROM Venta v
INNER JOIN DetalleVenta dv ON v.IdVenta = dv.IdVenta
INNER JOIN Entrega e ON v.IdVenta = e.IdVenta
WHERE e.EstadoEntrega = 'Entregada';
GO