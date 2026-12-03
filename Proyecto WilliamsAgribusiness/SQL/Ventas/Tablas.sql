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
    );
END;
GO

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
    );
END;
GO

IF OBJECT_ID('dbo.Entrega', 'U') IS NULL
BEGIN
    CREATE TABLE Entrega (
        IdEntrega INT PRIMARY KEY IDENTITY(1,1),
        CodigoEntrega VARCHAR(20) UNIQUE NOT NULL,
        IdVenta INT NOT NULL,
        FechaProgramada DATETIME NOT NULL,
        FechaEntregaReal DATETIME NULL,
        EstadoEntrega VARCHAR(20) NOT NULL,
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