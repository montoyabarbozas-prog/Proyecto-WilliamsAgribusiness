IF OBJECT_ID('dbo.Finca', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Finca (
        IdFinca INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        CodigoFinca VARCHAR(20) NOT NULL UNIQUE,
        NombreFinca VARCHAR(100) NOT NULL,
        Provincia VARCHAR(50) NOT NULL,
        Canton VARCHAR(50) NOT NULL,
        Distrito VARCHAR(50) NOT NULL,
        Direccion VARCHAR(250) NOT NULL,
        AreaTotalHectareas DECIMAL(10,2) NOT NULL,  -- Area total; la suma de las areas de sus lotes no puede superarla
        TipoProduccion VARCHAR(30) NOT NULL,
        Responsable VARCHAR(100) NOT NULL,
        FechaRegistro DATE NOT NULL,
        EstadoFinca VARCHAR(20) NOT NULL,  -- 'Activa', 'Inactiva'
        Observaciones VARCHAR(500) NULL,
        CONSTRAINT CK_Finca_Area CHECK (AreaTotalHectareas > 0)
    );
END;
GO
-- Tabla 2: Lote (cada lote pertenece a una finca y tiene muchos cultivos)
IF OBJECT_ID('dbo.Lote', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Lote (
        IdLote INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        CodigoLote VARCHAR(20) NOT NULL UNIQUE,
        IdFinca INT NOT NULL,
        NombreLote VARCHAR(100) NOT NULL,
        AreaHectareas DECIMAL(10,2) NOT NULL,  -- Area del lote; la valida el trigger contra el area de la finca
        TipoSuelo VARCHAR(50) NULL,
        SistemaRiego VARCHAR(50) NULL,
        TipoAmbiente VARCHAR(30) NOT NULL,
        EstadoLote VARCHAR(20) NOT NULL,  -- 'Disponible', 'Ocupado', 'Descanso', 'Inactivo'
        FechaRegistro DATE NOT NULL,
        Observaciones VARCHAR(500) NULL,
        CONSTRAINT FK_Lote_Finca FOREIGN KEY (IdFinca) REFERENCES dbo.Finca(IdFinca),
        CONSTRAINT CK_Lote_Area CHECK (AreaHectareas > 0)
    );
END;
GO
-- Tabla 3: Cultivo (cada cultivo se siembra en un lote)
IF OBJECT_ID('dbo.Cultivo', 'U') IS NULL
BEGIN
    CREATE TABLE dbo.Cultivo (
        IdCultivo INT IDENTITY(1,1) NOT NULL PRIMARY KEY,
        CodigoCultivo VARCHAR(20) NOT NULL UNIQUE,
        IdLote INT NOT NULL,
        NombreCultivo VARCHAR(100) NOT NULL,
        Variedad VARCHAR(100) NULL,
        FechaSiembra DATE NOT NULL,
        FechaCosechaEstimada DATE NOT NULL,
        FechaCosechaReal DATE NULL,  -- NULL hasta que se registra la cosecha
        CantidadSembrada INT NOT NULL,
        ProduccionEstimadaKg DECIMAL(12,2) NOT NULL,  -- Meta de produccion
        ProduccionRealKg DECIMAL(12,2) NULL,  -- KPI: se llena al cosechar
        CostoProduccion DECIMAL(14,2) NOT NULL,  -- KPI de costos
        EstadoCultivo VARCHAR(30) NOT NULL,  -- 'Sembrado', 'En crecimiento', 'Cosechado', 'Perdido'
        MetodoCultivo VARCHAR(50) NULL,
        Observaciones VARCHAR(500) NULL,
        CONSTRAINT FK_Cultivo_Lote FOREIGN KEY (IdLote) REFERENCES dbo.Lote(IdLote),
        CONSTRAINT CK_Cultivo_Cantidad CHECK (CantidadSembrada > 0),
        CONSTRAINT CK_Cultivo_Costo CHECK (CostoProduccion >= 0),
        CONSTRAINT CK_Cultivo_Produccion CHECK (
            ProduccionEstimadaKg >= 0 AND
            (ProduccionRealKg IS NULL OR ProduccionRealKg >= 0)
        ),
        CONSTRAINT CK_Cultivo_Fechas CHECK (
            FechaCosechaEstimada >= FechaSiembra AND
            (FechaCosechaReal IS NULL OR FechaCosechaReal >= FechaSiembra)
        )
    );
END;
GO