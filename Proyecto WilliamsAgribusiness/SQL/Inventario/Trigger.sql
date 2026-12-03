CREATE OR ALTER TRIGGER tr_ActualizarInventario
ON MovimientoInventario
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- Evitar movimientos duplicados para el mismo inventario
    -- dentro de una misma operación INSERT.
    IF EXISTS (
        SELECT IdInventario
        FROM inserted
        GROUP BY IdInventario
        HAVING COUNT(*) > 1
    )
    BEGIN
        THROW 50001,
        'No se permiten varios movimientos para el mismo inventario en una operacion.',
        1;
    END;

    -- Validar que las salidas no superen las existencias.
    IF EXISTS (
        SELECT 1
        FROM inserted M
        INNER JOIN Inventario I
            ON M.IdInventario = I.IdInventario
        WHERE M.TipoMovimiento = 'Salida'
          AND M.Cantidad > I.CantidadDisponible
    )
    BEGIN
        THROW 50002,
        'No hay suficiente inventario disponible para realizar la salida.',
        1;
    END;

    -- Actualizar las existencias según el tipo de movimiento.
    UPDATE I
    SET
        I.CantidadDisponible =
            CASE
                WHEN M.TipoMovimiento = 'Entrada'
                    THEN I.CantidadDisponible + M.Cantidad

                WHEN M.TipoMovimiento = 'Salida'
                    THEN I.CantidadDisponible - M.Cantidad

                WHEN M.TipoMovimiento = 'Ajuste'
                    THEN M.Cantidad
            END,
        I.FechaActualizacion = GETDATE()
    FROM Inventario I
    INNER JOIN inserted M
        ON I.IdInventario = M.IdInventario;

END;
GO

