-- ============================================================================
-- SCRIPT MAESTRO: MÓDULO VENTAS, ENTREGAS, TRAZABILIDAD QR Y MINERÍA DE DATOS
-- ============================================================================

IF DB_ID('BDWilliamsAgribusiness') IS NULL
BEGIN
    CREATE DATABASE BDWilliamsAgribusiness;
END;
GO

USE BDWilliamsAgribusiness;
GO

-----------------------------Tablas---------------------------------

-- 1. Tabla Venta
IF OBJECT_ID('dbo.Venta', 'U') IS NULL
BEGIN
    CREATE TABLE Venta (
        IdVenta INT PRIMARY KEY IDENTITY(1,1),
        NumeroVenta VARCHAR(20) UNIQUE NOT NULL,
        IdCliente INT NOT NULL,
        IdContrato INT NULL, 
        FechaVenta DATETIME NOT NULL,
        TipoVenta VARCHAR(20) NOT NULL, 
        EstadoVenta VARCHAR(15) NOT NULL, 
        Moneda CHAR(3) NOT NULL, 
        Subtotal DECIMAL(14,2) NOT NULL DEFAULT 0,
        MontoDescuento DECIMAL(14,2) NOT NULL DEFAULT 0,
        MontoImpuesto DECIMAL(14,2) NOT NULL DEFAULT 0,
        TotalVenta DECIMAL(14,2) NOT NULL DEFAULT 0,
        DiasCredito INT NOT NULL,
        FechaVencimientoPago DATE NOT NULL,
        FechaCreacion DATETIME NOT NULL DEFAULT GETDATE(),
        Observaciones VARCHAR(500) NULL
        -- ,FOREIGN KEY (IdCliente) REFERENCES Cliente(IdCliente)
        -- ,FOREIGN KEY (IdContrato) REFERENCES Contrato(IdContrato)
    );
END;
GO

-- 2. Tabla DetalleVenta
IF OBJECT_ID('dbo.DetalleVenta', 'U') IS NULL
BEGIN
    CREATE TABLE DetalleVenta (
        IdDetalleVenta INT PRIMARY KEY IDENTITY(1,1),
        IdVenta INT NOT NULL,
        IdProducto INT NOT NULL,
        LoteProduccion VARCHAR(30) NULL,
        Cantidad DECIMAL(10,2) NOT NULL,
        UnidadMedida VARCHAR(20) NOT NULL,
        PrecioUnitario DECIMAL(12,2) NOT NULL,
        PorcentajeDescuento DECIMAL(5,2) NOT NULL DEFAULT 0,
        SubtotalLinea DECIMAL(14,2) NOT NULL,
        EspecificacionCalibre VARCHAR(100) NULL,
        FOREIGN KEY (IdVenta) REFERENCES Venta(IdVenta)
        -- ,FOREIGN KEY (IdProducto) REFERENCES Producto(IdProducto)
    );
END;
GO

-- 3. Tabla Entrega
IF OBJECT_ID('dbo.Entrega', 'U') IS NULL
BEGIN
    CREATE TABLE Entrega (
        IdEntrega INT PRIMARY KEY IDENTITY(1,1),
        CodigoEntrega VARCHAR(20) UNIQUE NOT NULL,
        IdVenta INT NOT NULL,
        FechaProgramada DATETIME NOT NULL,
        FechaEntregaReal DATETIME NULL,
        EstadoEntrega VARCHAR(20) NOT NULL, -- 'Programada', 'En Ruta', 'Entregada', 'Rechazada'
        DireccionEntrega VARCHAR(250) NOT NULL,
        VentanaRecibo VARCHAR(50) NULL, 
        NombreRecibe VARCHAR(100) NULL,
        PlacaVehiculo VARCHAR(15) NULL,
        NombreChofer VARCHAR(100) NULL,
        TemperaturaDespacho DECIMAL(5,2) NULL, 
        CajasRetornablesEntregadas INT NULL,
        FechaCreacion DATETIME NOT NULL DEFAULT GETDATE(),
        Observaciones VARCHAR(500) NULL,
        FOREIGN KEY (IdVenta) REFERENCES Venta(IdVenta)
    );
END;
GO

--------------------------Tablas------------------------


--------------------------Funciones---------------------

-- Función 1: Calcular el subtotal de una línea aplicando descuento
CREATE OR ALTER FUNCTION dbo.fn_CalcularSubtotalLinea (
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

-- Función 2: Calcular los días de atraso según vencimiento y estado de factura
CREATE OR ALTER FUNCTION dbo.fn_CalcularDiasAtrasoPago (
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

--------------------------Funciones---------------------


--------------------------Triggers----------------------

-- Trigger 1: Recalcula automáticamente los totales de Venta al insertar/editar detalles
CREATE OR ALTER TRIGGER dbo.trg_ActualizarTotalesVenta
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

-- Trigger 2: Alerta automática en observaciones si la temperatura rompe cadena de frío (> 6°C)
CREATE OR ALTER TRIGGER dbo.trg_ControlCadenaFrio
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

--------------------------Triggers----------------------


---------------Procedimientos almacenados----------------

-- SP 1: Consultar ventas (Consumido por Python)
CREATE OR ALTER PROCEDURE dbo.sp_ConsultarVentas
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

-- SP 2: Registrar venta y detalle con trazabilidad de lote (Consumido por Python)
CREATE OR ALTER PROCEDURE dbo.sp_RegistrarVenta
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

-- SP 3: Confirmar una entrega desde el sistema (Consumido por Python)
CREATE OR ALTER PROCEDURE dbo.sp_ConfirmarEntrega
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

-- SP 4: Consulta de Trazabilidad QR por Lote (Consumido por Python)
CREATE OR ALTER PROCEDURE dbo.sp_ConsultarTrazabilidadLote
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

-- SP 5: Obtener KPIs por Chofer (Consumido por Python)
CREATE OR ALTER PROCEDURE dbo.sp_ObtenerKPIsVentasEntregas
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM vw_KPI_EntregasOTIF;
END;
GO

-- SP 6: Obtener Sábana de Minería de Datos (Consumido por Python)
CREATE OR ALTER PROCEDURE dbo.sp_SabanaMineriaVentas
AS
BEGIN
    SET NOCOUNT ON;
    SELECT * FROM vw_SabanaMineriaDatos;
END;
GO

-- SP 7: Generador de 150 registros históricos para Minería de Datos
CREATE OR ALTER PROCEDURE dbo.sp_GenerarDatosMineria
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

---------------Procedimientos almacenados----------------





------------------------Vistas---------------------------

-- Vista 1: KPI de Entregas a Tiempo y Cadena de Frío (OTIF)
CREATE OR ALTER VIEW dbo.vw_KPI_EntregasOTIF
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

-- Vista 2: KPI Financiero y Conversión por Tipo de Venta
CREATE OR ALTER VIEW dbo.vw_KPI_VentasPorSegmento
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

-- Vista 3: Sábana de Datos Consolidada en Español para Minería de Datos
CREATE OR ALTER VIEW dbo.vw_SabanaMineriaDatos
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

------------------------Vistas---------------------------





-- Ejecutar solo si aún no hay registros históricos cargados
IF NOT EXISTS (SELECT 1 FROM Venta WHERE NumeroVenta LIKE 'VTA-HIST-%')
BEGIN
    EXEC dbo.sp_GenerarDatosMineria;
END;
GO

SELECT * FROM vw_KPI_EntregasOTIF; 
SELECT * FROM vw_SabanaMineriaDatos;
GO
