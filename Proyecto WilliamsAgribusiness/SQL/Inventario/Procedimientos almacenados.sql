CREATE OR ALTER PROCEDURE sp_RegistrarEntradaInventario
    @IdInventario INT,
    @Cantidad DECIMAL(12,2),
    @Motivo VARCHAR(150),
    @ReferenciaDocumento VARCHAR(30) = NULL,
    @Observaciones VARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @Cantidad <= 0
        THROW 50003, 'La cantidad de entrada debe ser mayor que cero.', 1;

    IF NOT EXISTS (
        SELECT 1
        FROM Inventario
        WHERE IdInventario = @IdInventario
    )
        THROW 50004, 'El inventario indicado no existe.', 1;

    INSERT INTO MovimientoInventario (
        IdInventario,
        TipoMovimiento,
        Cantidad,
        FechaMovimiento,
        Motivo,
        ReferenciaDocumento,
        Observaciones
    )
    VALUES (
        @IdInventario,
        'Entrada',
        @Cantidad,
        GETDATE(),
        @Motivo,
        @ReferenciaDocumento,
        @Observaciones
    );

    PRINT 'Entrada registrada correctamente.';
END;
GO

CREATE OR ALTER PROCEDURE sp_RegistrarSalidaInventario
    @IdInventario INT,
    @Cantidad DECIMAL(12,2),
    @Motivo VARCHAR(150),
    @ReferenciaDocumento VARCHAR(30) = NULL,
    @Observaciones VARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;

    IF @Cantidad <= 0
        THROW 50005, 'La cantidad de salida debe ser mayor que cero.', 1;

    IF NOT EXISTS (
        SELECT 1
        FROM Inventario
        WHERE IdInventario = @IdInventario
    )
        THROW 50006, 'El inventario indicado no existe.', 1;

    INSERT INTO MovimientoInventario (
        IdInventario,
        TipoMovimiento,
        Cantidad,
        FechaMovimiento,
        Motivo,
        ReferenciaDocumento,
        Observaciones
    )
    VALUES (
        @IdInventario,
        'Salida',
        @Cantidad,
        GETDATE(),
        @Motivo,
        @ReferenciaDocumento,
        @Observaciones
    );

    PRINT 'Salida registrada correctamente.';
END;
GO

CREATE OR ALTER PROCEDURE sp_RegistrarAjusteInventario
    @IdInventario INT,
    @Cantidad DECIMAL(12,2),
    @Motivo VARCHAR(150),
    @ReferenciaDocumento VARCHAR(30) = NULL,
    @Observaciones VARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF @Cantidad < 0
        THROW 50007, 'La cantidad del ajuste no puede ser negativa.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Bloquear el registro mientras se realiza el ajuste.
        IF NOT EXISTS (
            SELECT 1
            FROM Inventario WITH (UPDLOCK, HOLDLOCK)
            WHERE IdInventario = @IdInventario
        )
            THROW 50008, 'El inventario indicado no existe.', 1;

        INSERT INTO MovimientoInventario (
            IdInventario,
            TipoMovimiento,
            Cantidad,
            FechaMovimiento,
            Motivo,
            ReferenciaDocumento,
            Observaciones
        )
        VALUES (
            @IdInventario,
            'Ajuste',
            @Cantidad,
            GETDATE(),
            @Motivo,
            @ReferenciaDocumento,
            @Observaciones
        );

        COMMIT TRANSACTION;

        PRINT 'Ajuste de inventario registrado correctamente.';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH;
END;
GO

CREATE OR ALTER PROCEDURE sp_ConsultarInventario
    @IdProducto INT = NULL,
    @IdCultivo INT = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        I.IdInventario,
        P.CodigoProducto,
        P.NombreProducto,
        P.Categoria,
        P.UnidadMedida,
        C.IdCultivo,
        I.CantidadDisponible,
        I.StockMinimo,
        I.Ubicacion,
        I.FechaActualizacion,
        CASE
            WHEN I.CantidadDisponible <= I.StockMinimo
                THEN 'Stock bajo'
            ELSE 'Stock suficiente'
        END AS EstadoInventario
    FROM Inventario I
    INNER JOIN Producto P
        ON I.IdProducto = P.IdProducto
    INNER JOIN Cultivo C
        ON I.IdCultivo = C.IdCultivo
    WHERE
        (@IdProducto IS NULL OR I.IdProducto = @IdProducto)
        AND
        (@IdCultivo IS NULL OR I.IdCultivo = @IdCultivo);
END;
GO

CREATE OR ALTER PROCEDURE sp_ConsultarMovimientosInventario
    @IdInventario INT = NULL,
    @FechaInicio DATE = NULL,
    @FechaFin DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        M.IdMovimiento,
        M.IdInventario,
        P.NombreProducto,
        M.TipoMovimiento,
        M.Cantidad,
        M.FechaMovimiento,
        M.Motivo,
        M.ReferenciaDocumento,
        M.Observaciones
    FROM MovimientoInventario M
    INNER JOIN Inventario I
        ON M.IdInventario = I.IdInventario
    INNER JOIN Producto P
        ON I.IdProducto = P.IdProducto
    WHERE
        (@IdInventario IS NULL OR M.IdInventario = @IdInventario)
        AND
        (@FechaInicio IS NULL OR M.FechaMovimiento >= @FechaInicio)
        AND
        (@FechaFin IS NULL OR M.FechaMovimiento < DATEADD(DAY, 1, @FechaFin))
    ORDER BY M.FechaMovimiento DESC;
END;
GO