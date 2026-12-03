CREATE OR ALTER PROCEDURE dbo.sp_RegistrarFinca
    @CodigoFinca VARCHAR(20),
    @NombreFinca VARCHAR(100),
    @Provincia VARCHAR(50),
    @Canton VARCHAR(50),
    @Distrito VARCHAR(50),
    @Direccion VARCHAR(250),
    @AreaTotalHectareas DECIMAL(10,2),
    @TipoProduccion VARCHAR(30),
    @Responsable VARCHAR(100)
AS
BEGIN
    SET NOCOUNT ON;
    IF @AreaTotalHectareas IS NULL OR @AreaTotalHectareas <= 0
        THROW 51010, 'El area de la finca debe ser positiva.', 1;
    IF NULLIF(LTRIM(RTRIM(@NombreFinca)), '') IS NULL
        THROW 51029, 'Debes indicar el nombre de la finca.', 1;
    IF NULLIF(LTRIM(RTRIM(@CodigoFinca)), '') IS NULL
        THROW 51011, 'Debes indicar un codigo de finca.', 1;

    INSERT INTO dbo.Finca
        (CodigoFinca, NombreFinca, Provincia, Canton, Distrito, Direccion,
         AreaTotalHectareas, TipoProduccion, Responsable, FechaRegistro, EstadoFinca)
    VALUES
        (@CodigoFinca, @NombreFinca, @Provincia, @Canton, @Distrito, @Direccion,
         @AreaTotalHectareas, @TipoProduccion, @Responsable, CAST(GETDATE() AS DATE), 'Activa');

    SELECT SCOPE_IDENTITY() AS IdFinca, @CodigoFinca AS CodigoFinca;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_RegistrarLote
    @CodigoLote VARCHAR(20),
    @CodigoFinca VARCHAR(20),
    @NombreLote VARCHAR(100),
    @AreaHectareas DECIMAL(10,2),
    @TipoAmbiente VARCHAR(30),
    @TipoSuelo VARCHAR(50) = NULL,
    @SistemaRiego VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @IdFinca INT, @Estado VARCHAR(20);

    BEGIN TRAN;
    SELECT @IdFinca = IdFinca, @Estado = EstadoFinca
    FROM dbo.Finca WITH (UPDLOCK, HOLDLOCK)
    WHERE CodigoFinca = @CodigoFinca;

    IF @IdFinca IS NULL OR @Estado <> 'Activa'
    BEGIN
        ROLLBACK;
        THROW 51012, 'La finca no existe o esta inactiva.', 1;
    END;

    IF NULLIF(LTRIM(RTRIM(@NombreLote)), '') IS NULL
    BEGIN
        ROLLBACK;
        THROW 51030, 'Debes indicar el nombre del lote.', 1;
    END;

    IF NULLIF(LTRIM(RTRIM(@CodigoLote)), '') IS NULL
    BEGIN
        ROLLBACK;
        THROW 51032, 'Debes indicar un codigo de lote.', 1;
    END;

    IF @AreaHectareas IS NULL OR @AreaHectareas <= 0
    BEGIN
        ROLLBACK;
        THROW 51013, 'El area del lote debe ser positiva.', 1;
    END;

    INSERT INTO dbo.Lote
        (CodigoLote, IdFinca, NombreLote, AreaHectareas, TipoSuelo,
         SistemaRiego, TipoAmbiente, EstadoLote, FechaRegistro)
    VALUES
        (@CodigoLote, @IdFinca, @NombreLote, @AreaHectareas, @TipoSuelo,
         @SistemaRiego, @TipoAmbiente, 'Disponible', CAST(GETDATE() AS DATE));

    DECLARE @IdLote INT = SCOPE_IDENTITY();
    COMMIT;
    SELECT @IdLote AS IdLote, @CodigoLote AS CodigoLote;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_RegistrarSiembra
    @CodigoCultivo VARCHAR(20),
    @CodigoLote VARCHAR(20),
    @NombreCultivo VARCHAR(100),
    @FechaSiembra DATE,
    @FechaCosechaEstimada DATE,
    @CantidadSembrada INT,
    @ProduccionEstimadaKg DECIMAL(12,2),
    @CostoProduccion DECIMAL(14,2),
    @Variedad VARCHAR(100) = NULL,
    @MetodoCultivo VARCHAR(50) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    DECLARE @IdLote INT, @EstadoLote VARCHAR(20), @EstadoFinca VARCHAR(20);

    IF NULLIF(LTRIM(RTRIM(@CodigoCultivo)), '') IS NULL
        THROW 51033, 'Debes indicar un codigo de cultivo.', 1;
    IF NULLIF(LTRIM(RTRIM(@NombreCultivo)), '') IS NULL
        THROW 51031, 'Debes indicar el nombre del cultivo.', 1;
    IF @FechaSiembra IS NULL OR @FechaCosechaEstimada IS NULL OR @FechaCosechaEstimada < @FechaSiembra
        THROW 51014, 'Fechas de siembra y cosecha estimada invalidas.', 1;
    IF @CantidadSembrada IS NULL OR @CantidadSembrada <= 0 OR
       @ProduccionEstimadaKg IS NULL OR @ProduccionEstimadaKg <= 0 OR
       @CostoProduccion IS NULL OR @CostoProduccion < 0
        THROW 51015, 'Cantidad, produccion estimada o costo invalidos.', 1;

    BEGIN TRAN;
    SELECT @IdLote = l.IdLote, @EstadoLote = l.EstadoLote,
           @EstadoFinca = f.EstadoFinca
    FROM dbo.Lote l WITH (UPDLOCK, HOLDLOCK)
    INNER JOIN dbo.Finca f ON l.IdFinca = f.IdFinca
    WHERE l.CodigoLote = @CodigoLote;

    IF @IdLote IS NULL OR @EstadoFinca <> 'Activa' OR
       @EstadoLote IN ('Descanso','Inactivo')
    BEGIN
        ROLLBACK;
        THROW 51016, 'El lote no existe o no permite siembras.', 1;
    END;

    -- Un lote solo puede tener un cultivo activo
    IF EXISTS (SELECT 1 FROM dbo.Cultivo
               WHERE IdLote = @IdLote AND EstadoCultivo IN ('Sembrado','En crecimiento'))
    BEGIN
        ROLLBACK;
        THROW 51017, 'Este lote ya tiene un cultivo activo.', 1;
    END;

    INSERT INTO dbo.Cultivo
        (CodigoCultivo, IdLote, NombreCultivo, Variedad,
         FechaSiembra, FechaCosechaEstimada, FechaCosechaReal,
         CantidadSembrada, ProduccionEstimadaKg, ProduccionRealKg,
         CostoProduccion, EstadoCultivo, MetodoCultivo)
    VALUES
        (@CodigoCultivo, @IdLote, @NombreCultivo, @Variedad,
         @FechaSiembra, @FechaCosechaEstimada, NULL,
         @CantidadSembrada, @ProduccionEstimadaKg, NULL,
         @CostoProduccion, 'En crecimiento', @MetodoCultivo);

    DECLARE @IdCultivo INT = SCOPE_IDENTITY();
    COMMIT;
    SELECT @IdCultivo AS IdCultivo, @CodigoCultivo AS CodigoCultivo;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_ActualizarCultivo
    @CodigoCultivo VARCHAR(20),
    @ProduccionEstimadaKg DECIMAL(12,2) = NULL,
    @FechaCosechaEstimada DATE = NULL,
    @CostoProduccion DECIMAL(14,2) = NULL
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.Cultivo
                   WHERE CodigoCultivo = @CodigoCultivo AND EstadoCultivo IN ('Sembrado','En crecimiento'))
        THROW 51018, 'Solo puedes editar cultivos activos existentes.', 1;
    IF @ProduccionEstimadaKg IS NOT NULL AND @ProduccionEstimadaKg <= 0
        THROW 51019, 'La produccion estimada debe ser positiva.', 1;
    IF @CostoProduccion IS NOT NULL AND @CostoProduccion < 0
        THROW 51020, 'El costo no puede ser negativo.', 1;
    IF @FechaCosechaEstimada IS NOT NULL AND EXISTS (
        SELECT 1 FROM dbo.Cultivo
        WHERE CodigoCultivo = @CodigoCultivo AND FechaSiembra > @FechaCosechaEstimada
    ) THROW 51021, 'La cosecha estimada no puede preceder a la siembra.', 1;

    UPDATE dbo.Cultivo
    SET ProduccionEstimadaKg = COALESCE(@ProduccionEstimadaKg, ProduccionEstimadaKg),
        FechaCosechaEstimada = COALESCE(@FechaCosechaEstimada, FechaCosechaEstimada),
        CostoProduccion = COALESCE(@CostoProduccion, CostoProduccion)
    WHERE CodigoCultivo = @CodigoCultivo
      AND EstadoCultivo IN ('Sembrado','En crecimiento');
    IF @@ROWCOUNT = 0 THROW 51027, 'El cultivo dejo de estar activo antes de actualizarse.', 1;
END;
GO

CREATE OR ALTER PROCEDURE dbo.sp_RegistrarCosecha
    @CodigoCultivo VARCHAR(20),
    @ProduccionRealKg DECIMAL(12,2),
    @FechaCosechaReal DATE = NULL
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @FechaCosechaReal = COALESCE(@FechaCosechaReal, CAST(GETDATE() AS DATE));

    IF @ProduccionRealKg IS NULL OR @ProduccionRealKg < 0
        THROW 51022, 'La cosecha no puede tener kilos negativos.', 1;
    IF @FechaCosechaReal > CAST(GETDATE() AS DATE)
        THROW 51023, 'No puedes registrar una cosecha futura.', 1;

    BEGIN TRAN;
    DECLARE @FechaSiembra DATE, @EstadoCultivo VARCHAR(30);
    SELECT @FechaSiembra = FechaSiembra, @EstadoCultivo = EstadoCultivo
    FROM dbo.Cultivo WITH (UPDLOCK, HOLDLOCK)
    WHERE CodigoCultivo = @CodigoCultivo;

    IF @EstadoCultivo IS NULL OR @EstadoCultivo NOT IN ('Sembrado','En crecimiento')
    BEGIN
        ROLLBACK;
        THROW 51024, 'El cultivo no existe o ya no esta activo.', 1;
    END;
    IF @FechaCosechaReal < @FechaSiembra
    BEGIN
        ROLLBACK;
        THROW 51025, 'La cosecha no puede preceder a la siembra.', 1;
    END;

    -- Guarda la produccion real y cambia el estado del cultivo a Cosechado
    UPDATE dbo.Cultivo
    SET FechaCosechaReal = @FechaCosechaReal,
        ProduccionRealKg = @ProduccionRealKg,
        EstadoCultivo = 'Cosechado'
    WHERE CodigoCultivo = @CodigoCultivo;

    COMMIT;
    SELECT CodigoCultivo, EstadoCultivo, ProduccionRealKg, FechaCosechaReal
    FROM dbo.Cultivo WHERE CodigoCultivo = @CodigoCultivo;
END;
GO
-- SP 6: Marcar un cultivo activo como perdido (libera el lote)
CREATE OR ALTER PROCEDURE dbo.sp_MarcarCultivoPerdido
    @CodigoCultivo VARCHAR(20)
AS
BEGIN
    SET NOCOUNT ON;
    IF NOT EXISTS (SELECT 1 FROM dbo.Cultivo
                   WHERE CodigoCultivo = @CodigoCultivo AND EstadoCultivo IN ('Sembrado','En crecimiento'))
        THROW 51026, 'Solo puedes marcar como perdido un cultivo activo.', 1;

    UPDATE dbo.Cultivo
    SET EstadoCultivo = 'Perdido'
    WHERE CodigoCultivo = @CodigoCultivo AND EstadoCultivo IN ('Sembrado','En crecimiento');
    IF @@ROWCOUNT = 0 THROW 51028, 'El cultivo ya no esta activo.', 1;
END;
GO
