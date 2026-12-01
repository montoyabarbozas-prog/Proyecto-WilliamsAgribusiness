-----------------------------Tablas---------------------------------
CREATE DATABASE BDWilliamsAgribusiness;
GO
USE BDWilliamsAgribusiness;
GO

-- 1. Tabla venta 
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
    FechaPagoReal DATE NULL, --clave para KPI 
    FechaCreacion DATETIME NOT NULL DEFAULT GETDATE(),
    Observaciones VARCHAR(500) NULL
    

    -- ,FOREIGN KEY (IdCliente) REFERENCES Cliente(IdCliente)
    -- ,FOREIGN KEY (IdContrato) REFERENCES Contrato(IdContrato)
);

-- 2. Tabla detalleVenta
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

-- 3. Tabla entrega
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
    CantidadRechazada DECIMAL(10,2) NOT NULL DEFAULT 0, -- KPI
    FechaCreacion DATETIME NOT NULL DEFAULT GETDATE(),
    Observaciones VARCHAR(500) NULL,
    FOREIGN KEY (IdVenta) REFERENCES Venta(IdVenta)
);
GO

--------------------------Tablas------------------------





--------------------------Funciones---------------------

-- Funcion 1: Calcular el subtotal de una línea aplicando descuento
CREATE FUNCTION fn_CalcularSubtotalLinea (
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

-- Funcion 2: Calcular los días de atraso en el pago de una factura
CREATE FUNCTION fn_CalcularDiasAtrasoPago (
    @FechaVencimiento DATE,
    @FechaPagoReal DATE
)
RETURNS INT
AS
BEGIN
    DECLARE @FechaComparacion DATE = ISNULL(@FechaPagoReal, CAST(GETDATE() AS DATE));
    DECLARE @Dias INT = DATEDIFF(DAY, @FechaVencimiento, @FechaComparacion);
    RETURN CASE WHEN @Dias > 0 THEN @Dias ELSE 0 END;
END;
GO

--------------------------Funciones---------------------


--------------------------Triggers----------------------

-- Trigger 1: Recalcula automáticamente los totales de Venta al insertar/editar detalles
CREATE TRIGGER trg_ActualizarTotalesVenta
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
CREATE TRIGGER trg_ControlCadenaFrio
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


-- SP 1: Confirmar una entrega desde el sistema
CREATE PROCEDURE sp_ConfirmarEntrega
    @CodigoEntrega VARCHAR(20),
    @NombreRecibe VARCHAR(100),
    @TemperaturaDespacho DECIMAL(5,2),
    @CajasRetornables INT,
    @CantidadRechazada DECIMAL(10,2) = 0
AS
BEGIN
    SET NOCOUNT ON;
    UPDATE Entrega
    SET FechaEntregaReal = GETDATE(),
        EstadoEntrega = 'Entregada',
        NombreRecibe = @NombreRecibe,
        TemperaturaDespacho = @TemperaturaDespacho,
        CajasRetornablesEntregadas = @CajasRetornables,
        CantidadRechazada = @CantidadRechazada
    WHERE CodigoEntrega = @CodigoEntrega;
END;
GO

-- SP 2: Generador de 150 registros históricos para Minería de Datos
CREATE PROCEDURE sp_GenerarDatosMineria
AS
BEGIN
    SET NOCOUNT ON;
    DECLARE @i INT = 1;
    DECLARE @IdVenta INT, @Cliente INT, @Prod INT, @Cant DECIMAL(10,2), @Precio DECIMAL(12,2);
    DECLARE @Fecha DATETIME, @Temp DECIMAL(5,2), @MinutosDiff INT, @Tipo VARCHAR(20), @Chofer VARCHAR(50);

    WHILE @i <= 150
    BEGIN
        SET @Cliente = (ABS(CHECKSUM(NEWID())) % 7) + 1;
        SET @Prod = (ABS(CHECKSUM(NEWID())) % 4) + 1;
        SET @Cant = ((ABS(CHECKSUM(NEWID())) % 40) + 5) * 10; -- Entre 50 y 440 kg
        SET @Precio = CASE @Prod WHEN 1 THEN 2600 WHEN 2 THEN 4000 WHEN 3 THEN 1800 ELSE 3200 END;
        SET @Fecha = DATEADD(DAY, -(ABS(CHECKSUM(NEWID())) % 180), GETDATE());
        SET @Tipo = CASE (ABS(CHECKSUM(NEWID())) % 3) WHEN 0 THEN 'Contrato' WHEN 1 THEN 'Piloto' ELSE 'Directa' END;
        SET @Chofer = CASE (ABS(CHECKSUM(NEWID())) % 3) WHEN 0 THEN 'Carlos Méndez' WHEN 1 THEN 'José Luis Mora' ELSE 'Marcos Solís' END;
        SET @Temp = 3.5 + ((ABS(CHECKSUM(NEWID())) % 40) / 10.0); -- Entre 3.5°C y 7.4°C
        SET @MinutosDiff = (ABS(CHECKSUM(NEWID())) % 60) - 25; -- Algunos adelantados, otros atrasados

        INSERT INTO Venta (NumeroVenta, IdCliente, FechaVenta, TipoVenta, EstadoVenta, Moneda, DiasCredito, FechaVencimientoPago, FechaPagoReal)
        VALUES (
            'VTA-HIST-' + RIGHT('0000' + CAST(@i AS VARCHAR(4)), 4),
            @Cliente, @Fecha, @Tipo, 'Pagada', 'CRC', 30,
            DATEADD(DAY, 30, CAST(@Fecha AS DATE)),
            DATEADD(DAY, 25 + (ABS(CHECKSUM(NEWID())) % 15), CAST(@Fecha AS DATE))
        );

        SET @IdVenta = SCOPE_IDENTITY();

        INSERT INTO DetalleVenta (IdVenta, IdProducto, LoteProduccion, Cantidad, UnidadMedida, PrecioUnitario, PorcentajeDescuento, SubtotalLinea)
        VALUES (
            @IdVenta, @Prod,
            'LOT-' + FORMAT(@Fecha, 'yyyyMMdd') + '-0' + CAST(@Prod AS VARCHAR(1)),
            @Cant, 'Kilogramo', @Precio, 0,
            dbo.fn_CalcularSubtotalLinea(@Cant, @Precio, 0)
        );

        INSERT INTO Entrega (CodigoEntrega, IdVenta, FechaProgramada, FechaEntregaReal, EstadoEntrega, DireccionEntrega, NombreChofer, TemperaturaDespacho, CajasRetornablesEntregadas, CantidadRechazada)
        VALUES (
            'ENT-HIST-' + RIGHT('0000' + CAST(@i AS VARCHAR(4)), 4),
            @IdVenta,
            DATEADD(DAY, 1, @Fecha),
            DATEADD(MINUTE, @MinutosDiff, DATEADD(DAY, 1, @Fecha)),
            'Entregada',
            'Ruta B2B Zona ' + CAST(@Cliente AS VARCHAR(2)),
            @Chofer,
            @Temp,
            CAST(@Cant / 20 AS INT),
            CASE WHEN @Temp > 6.0 THEN @Cant * 0.10 ELSE 0 END -- Si sube la temperatura, hay 10% rechazo
        );

        SET @i = @i + 1;
    END
END;
GO

---------------Procedimientos almacenados----------------





------------------------Vistas---------------------------
-- Vista 1: KPI de Entregas a Tiempo y Calidad (OTIF)
CREATE VIEW vw_KPI_EntregasOTIF
AS
SELECT 
    NombreChofer,
    COUNT(*) AS TotalEntregas,
    SUM(CASE WHEN FechaEntregaReal <= FechaProgramada AND CantidadRechazada = 0 THEN 1 ELSE 0 END) AS EntregasPerfectasOTIF,
    CAST(SUM(CASE WHEN FechaEntregaReal <= FechaProgramada AND CantidadRechazada = 0 THEN 1.0 ELSE 0 END) / COUNT(*) * 100 AS DECIMAL(5,2)) AS PorcentajeOTIF,
    AVG(TemperaturaDespacho) AS TemperaturaPromedio,
    SUM(CantidadRechazada) AS TotalKgRechazados
FROM Entrega
WHERE EstadoEntrega = 'Entregada'
GROUP BY NombreChofer;
GO

-- Vista 2: KPI Financiero y Conversión por Tipo de Venta
CREATE VIEW vw_KPI_VentasPorSegmento
AS
SELECT 
    TipoVenta,
    COUNT(*) AS CantidadVentas,
    SUM(TotalVenta) AS IngresoTotal,
    AVG(TotalVenta) AS TicketPromedio,
    AVG(dbo.fn_CalcularDiasAtrasoPago(FechaVencimientoPago, FechaPagoReal)) AS PromedioDiasAtrasoPago
FROM Venta
WHERE EstadoVenta <> 'Anulada'
GROUP BY TipoVenta;
GO

-- Vista 3: Sábana de Datos Consolidada para leer directamente desde Python
CREATE VIEW vw_SabanaMineriaDatos
AS
SELECT 
    v.IdVenta,
    v.NumeroVenta,
    v.IdCliente,
    DATENAME(WEEKDAY, v.FechaVenta) AS DiaSemanaVenta,
    MONTH(v.FechaVenta) AS MesVenta,
    v.TipoVenta,
    v.TotalVenta,
    dbo.fn_CalcularDiasAtrasoPago(v.FechaVencimientoPago, v.FechaPagoReal) AS DiasAtrasoPago,
    dv.IdProducto,
    dv.LoteProduccion,
    dv.Cantidad AS KgVendidos,
    dv.PrecioUnitario,
    e.NombreChofer,
    e.TemperaturaDespacho,
    DATEDIFF(MINUTE, e.FechaProgramada, e.FechaEntregaReal) AS MinutosDesviacionEntrega,
    e.CantidadRechazada AS KgRechazados,
    CASE WHEN e.CantidadRechazada > 0 OR e.FechaEntregaReal > e.FechaProgramada THEN 1 ELSE 0 END AS TuvoIncidencia
FROM Venta v
INNER JOIN DetalleVenta dv ON v.IdVenta = dv.IdVenta
INNER JOIN Entrega e ON v.IdVenta = e.IdVenta
WHERE e.EstadoEntrega = 'Entregada';
GO



------------------------Vistas---------------------------



EXEC sp_GenerarDatosMineria;

SELECT * FROM vw_KPI_EntregasOTIF; 
SELECT * FROM vw_SabanaMineriaDatos;