
CREATE TABLE Producto (
    IdProducto INT IDENTITY(1,1) PRIMARY KEY,
    CodigoProducto VARCHAR(20) NOT NULL UNIQUE,
    NombreProducto VARCHAR(100) NOT NULL,
    Categoria VARCHAR(50) NOT NULL,
    Descripcion VARCHAR(250) NULL,
    UnidadMedida VARCHAR(20) NOT NULL,
    PrecioVentaBase DECIMAL(12,2) NOT NULL,
    EstadoProducto VARCHAR(20) NOT NULL,
    FechaRegistro DATE NOT NULL,
    Observaciones VARCHAR(500) NULL,

    CONSTRAINT CK_Producto_Precio
    CHECK (PrecioVentaBase >= 0)
);
GO


CREATE TABLE Inventario (
    IdInventario INT IDENTITY(1,1) PRIMARY KEY,
    IdProducto INT NOT NULL,
    IdCultivo INT NOT NULL,
    CantidadDisponible DECIMAL(12,2) NOT NULL,
    StockMinimo DECIMAL(12,2) NOT NULL,
    Ubicacion VARCHAR(100) NULL,
    FechaActualizacion DATETIME NOT NULL,

    CONSTRAINT FK_Inventario_Producto
    FOREIGN KEY (IdProducto)
    REFERENCES Producto(IdProducto),

    CONSTRAINT FK_Inventario_Cultivo
    FOREIGN KEY (IdCultivo)
    REFERENCES Cultivo(IdCultivo),

    CONSTRAINT UQ_Inventario_Producto_Cultivo
    UNIQUE (IdProducto, IdCultivo),

    CONSTRAINT CK_Inventario_Cantidad
    CHECK (CantidadDisponible >= 0),

    CONSTRAINT CK_Inventario_StockMinimo
    CHECK (StockMinimo >= 0)
);
GO


CREATE TABLE MovimientoInventario (
    IdMovimiento INT IDENTITY(1,1) PRIMARY KEY,
    IdInventario INT NOT NULL,
    TipoMovimiento VARCHAR(20) NOT NULL,
    Cantidad DECIMAL(12,2) NOT NULL,
    FechaMovimiento DATETIME NOT NULL,
    Motivo VARCHAR(150) NOT NULL,
    ReferenciaDocumento VARCHAR(30) NULL,
    Observaciones VARCHAR(500) NULL,

    CONSTRAINT FK_Movimiento_Inventario
    FOREIGN KEY (IdInventario)
    REFERENCES Inventario(IdInventario),

    CONSTRAINT CK_Movimiento_Tipo
    CHECK (
        TipoMovimiento IN ('Entrada', 'Salida', 'Ajuste')
    ),

    CONSTRAINT CK_Movimiento_Cantidad
    CHECK (Cantidad > 0)
);
GO

-- Permitir ajustes a cero, pero exigir cantidades positivas
-- para entradas y salidas.

ALTER TABLE MovimientoInventario
DROP CONSTRAINT CK_Movimiento_Cantidad;
GO

ALTER TABLE MovimientoInventario
ADD CONSTRAINT CK_Movimiento_Cantidad
CHECK (
    (TipoMovimiento IN ('Entrada', 'Salida') AND Cantidad > 0)
    OR
    (TipoMovimiento = 'Ajuste' AND Cantidad >= 0)
);
GO