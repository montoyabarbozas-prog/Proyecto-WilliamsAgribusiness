IF OBJECT_ID('dbo.sp_ConsultarVentas', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_ConsultarVentas;
GO

CREATE PROCEDURE dbo.sp_ConsultarVentas
    @IdCliente INT = NULL,
    @EstadoVenta VARCHAR(15) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT v.IdVenta, v.NumeroVenta, v.IdCliente, v.TipoVenta, v.EstadoVenta,
           v.Moneda, v.Subtotal, v.MontoImpuesto, v.TotalVenta, v.FechaVenta, v.FechaVencimientoPago
    FROM Venta v
    WHERE (@IdCliente IS NULL OR v.IdCliente = @IdCliente)
      AND (@EstadoVenta IS NULL OR v.EstadoVenta = @EstadoVenta)
    ORDER BY v.FechaVenta DESC;
END;
GO

IF OBJECT_ID('dbo.sp_RegistrarVenta', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_RegistrarVenta;
GO

CREATE PROCEDURE dbo.sp_RegistrarVenta
    @NumeroVenta VARCHAR(20),
    @IdCliente INT,
    @TipoVenta VARCHAR(20),
    @Moneda CHAR(3),
    @DiasCredito INT,
    @IdProducto INT,
    @LoteProduccion VARCHAR(30),
    @Cantidad DECIMAL(10,2),
    @UnidadMedida VARCHAR(20),
    @PrecioUnitario DECIMAL(12,2),
    @PorcentajeDescuento DECIMAL(5,2) = 0,
    @EspecificacionCalibre VARCHAR(100) = NULL,
    @Observaciones VARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    BEGIN TRY
        BEGIN TRANSACTION;
        DECLARE @FechaActual DATETIME = GETDATE();
        DECLARE @SubLinea DECIMAL(14,2) = dbo.fn_CalcularSubtotalLinea(@Cantidad, @PrecioUnitario, @PorcentajeDescuento);

        INSERT INTO Venta (NumeroVenta, IdCliente, FechaVenta, TipoVenta, EstadoVenta, Moneda, DiasCredito, FechaVencimientoPago, FechaCreacion, Observaciones)
        VALUES (@NumeroVenta, @IdCliente, @FechaActual, @TipoVenta, 'Facturada', @Moneda, @DiasCredito, DATEADD(DAY, @DiasCredito, CAST(@FechaActual AS DATE)), @FechaActual, @Observaciones);

        DECLARE @IdVentaNuevo INT = SCOPE_IDENTITY();

        INSERT INTO DetalleVenta (IdVenta, IdProducto, LoteProduccion, Cantidad, UnidadMedida, PrecioUnitario, PorcentajeDescuento, SubtotalLinea, EspecificacionCalibre)
        VALUES (@IdVentaNuevo, @IdProducto, @LoteProduccion, @Cantidad, @UnidadMedida, @PrecioUnitario, @PorcentajeDescuento, @SubLinea, @EspecificacionCalibre);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

IF OBJECT_ID('dbo.sp_ConfirmarEntrega', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_ConfirmarEntrega;
GO

CREATE PROCEDURE dbo.sp_ConfirmarEntrega
    @CodigoEntrega VARCHAR(20),
    @NombreRecibe VARCHAR(100),
    @TemperaturaDespacho DECIMAL(5,2),
    @CajasRetornables INT,
    @Observaciones VARCHAR(500) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM Entrega WHERE CodigoEntrega = @CodigoEntrega)
        THROW 50001, 'El código de entrega no existe.', 1;

    UPDATE Entrega
    SET FechaEntregaReal = GETDATE(),
        EstadoEntrega = 'Entregada',
        NombreRecibe = @NombreRecibe,
        TemperaturaDespacho = @TemperaturaDespacho,
        CajasRetornablesEntregadas = @CajasRetornables,
        Observaciones = ISNULL(@Observaciones, Observaciones)
    WHERE CodigoEntrega = @CodigoEntrega;
END;
GO

IF OBJECT_ID('dbo.sp_ConsultarTrazabilidadLote', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_ConsultarTrazabilidadLote;
GO

CREATE PROCEDURE dbo.sp_ConsultarTrazabilidadLote
    @LoteProduccion VARCHAR(30) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SELECT dv.LoteProduccion, v.NumeroVenta, v.IdCliente, v.TipoVenta, dv.IdProducto,
           dv.Cantidad, dv.UnidadMedida, dv.EspecificacionCalibre,
           e.CodigoEntrega, e.EstadoEntrega, e.FechaProgramada, e.FechaEntregaReal,
           e.TemperaturaDespacho, e.NombreChofer, e.NombreRecibe
    FROM DetalleVenta dv
    INNER JOIN Venta v ON dv.IdVenta = v.IdVenta
    LEFT JOIN Entrega e ON v.IdVenta = e.IdVenta
    WHERE (@LoteProduccion IS NULL OR dv.LoteProduccion LIKE '%' + @LoteProduccion + '%');
END;
GO

IF OBJECT_ID('dbo.sp_ObtenerKPIsVentasEntregas', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_ObtenerKPIsVentasEntregas;
GO

CREATE PROCEDURE dbo.sp_ObtenerKPIsVentasEntregas
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM vw_KPI_EntregasOTIF;
END;
GO

IF OBJECT_ID('dbo.sp_SabanaMineriaVentas', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_SabanaMineriaVentas;
GO

CREATE PROCEDURE dbo.sp_SabanaMineriaVentas
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM vw_SabanaMineriaDatos;
END;
GO

IF OBJECT_ID('dbo.sp_GenerarDatosMineria', 'P') IS NOT NULL
    DROP PROCEDURE dbo.sp_GenerarDatosMineria;
GO

CREATE PROCEDURE dbo.sp_GenerarDatosMineria
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @i INT = 1;
    DECLARE @IdVenta INT, @Cliente INT, @Prod INT, @Cant DECIMAL(10,2), @Precio DECIMAL(12,2);
    DECLARE @Fecha DATETIME, @Temp DECIMAL(5,2), @MinutosDiff INT, @Tipo VARCHAR(20), @Chofer VARCHAR(50), @Estado VARCHAR(15);

    WHILE @i <= 150
    BEGIN
        SET @Cliente = (ABS(CHECKSUM(NEWID())) % 7) + 1;
        SET @Prod = (ABS(CHECKSUM(NEWID())) % 4) + 1;
        SET @Cant = ((ABS(CHECKSUM(NEWID())) % 40) + 5) * 10; -- Entre 50 y 440 kg
        SET @Precio = CASE @Prod WHEN 1 THEN 2600 WHEN 2 THEN 4000 WHEN 3 THEN 1800 ELSE 3200 END;
        SET @Fecha = DATEADD(DAY, -(ABS(CHECKSUM(NEWID())) % 180), GETDATE());
        SET @Tipo = CASE (ABS(CHECKSUM(NEWID())) % 3) WHEN 0 THEN 'Contrato' WHEN 1 THEN 'Piloto' ELSE 'Directa' END;
        SET @Estado = CASE WHEN (ABS(CHECKSUM(NEWID())) % 5) = 0 THEN 'Facturada' ELSE 'Pagada' END;
        SET @Chofer = CASE (ABS(CHECKSUM(NEWID())) % 3) WHEN 0 THEN 'Carlos Méndez' WHEN 1 THEN 'José Luis Mora' ELSE 'Marcos Solís' END;
        SET @Temp = 3.5 + ((ABS(CHECKSUM(NEWID())) % 40) / 10.0); -- Entre 3.5°C y 7.4°C
        SET @MinutosDiff = (ABS(CHECKSUM(NEWID())) % 60) - 25; -- Algunos adelantados, otros atrasados

        INSERT INTO Venta (NumeroVenta, IdCliente, FechaVenta, TipoVenta, EstadoVenta, Moneda, DiasCredito, FechaVencimientoPago)
        VALUES (
            'VTA-HIST-' + RIGHT('0000' + CAST(@i AS VARCHAR(4)), 4),
            @Cliente, @Fecha, @Tipo, @Estado, 'CRC', 30,
            DATEADD(DAY, 30, CAST(@Fecha AS DATE))
        );

        SET @IdVenta = SCOPE_IDENTITY();

        INSERT INTO DetalleVenta (IdVenta, IdProducto, LoteProduccion, Cantidad, UnidadMedida, PrecioUnitario, PorcentajeDescuento, SubtotalLinea)
        VALUES (
            @IdVenta, @Prod,
            'LOT-' + FORMAT(@Fecha, 'yyyyMMdd') + '-0' + CAST(@Prod AS VARCHAR(1)),
            @Cant, 'Kilogramo', @Precio, 0,
            dbo.fn_CalcularSubtotalLinea(@Cant, @Precio, 0)
        );

        INSERT INTO Entrega (CodigoEntrega, IdVenta, FechaProgramada, FechaEntregaReal, EstadoEntrega, DireccionEntrega, NombreChofer, TemperaturaDespacho, CajasRetornablesEntregadas)
        VALUES (
            'ENT-HIST-' + RIGHT('0000' + CAST(@i AS VARCHAR(4)), 4),
            @IdVenta,
            DATEADD(DAY, 1, @Fecha),
            DATEADD(MINUTE, @MinutosDiff, DATEADD(DAY, 1, @Fecha)),
            'Entregada',
            'Ruta B2B Zona ' + CAST(@Cliente AS VARCHAR(2)),
            @Chofer,
            @Temp,
            CAST(@Cant / 20 AS INT)
        );

        SET @i = @i + 1;
    END
END;
GO