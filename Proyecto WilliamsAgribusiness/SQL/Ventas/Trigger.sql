F OBJECT_ID('dbo.trg_ActualizarTotalesVenta', 'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_ActualizarTotalesVenta;
GO

CREATE TRIGGER dbo.trg_ActualizarTotalesVenta
ON DetalleVenta
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE v
    SET 
        v.Subtotal = ISNULL((SELECT SUM(Cantidad * PrecioUnitario) FROM DetalleVenta WHERE IdVenta = v.IdVenta), 0),
        v.MontoDescuento = ISNULL((SELECT SUM((Cantidad * PrecioUnitario) * (PorcentajeDescuento / 100.0)) FROM DetalleVenta WHERE IdVenta = v.IdVenta), 0),
        v.MontoImpuesto = ISNULL((SELECT SUM(SubtotalLinea) * 0.01 FROM DetalleVenta WHERE IdVenta = v.IdVenta), 0),
        v.TotalVenta = ISNULL((SELECT SUM(SubtotalLinea) * 1.01 FROM DetalleVenta WHERE IdVenta = v.IdVenta), 0)
    FROM Venta v
    WHERE v.IdVenta IN (SELECT IdVenta FROM inserted UNION SELECT IdVenta FROM deleted);
END;
GO

IF OBJECT_ID('dbo.trg_ControlCadenaFrio', 'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_ControlCadenaFrio;
GO

CREATE TRIGGER dbo.trg_ControlCadenaFrio
ON Entrega
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE e
    SET e.Observaciones = ISNULL(e.Observaciones, '') + ' [ALERTA CADENA DE FRÍO: Temperatura > 6.0°C]'
    FROM Entrega e
    INNER JOIN inserted i ON e.IdEntrega = i.IdEntrega
    WHERE i.TemperaturaDespacho > 6.00 
      AND ISNULL(e.Observaciones, '') NOT LIKE '%ALERTA CADENA DE FRÍO%';
END;
GO