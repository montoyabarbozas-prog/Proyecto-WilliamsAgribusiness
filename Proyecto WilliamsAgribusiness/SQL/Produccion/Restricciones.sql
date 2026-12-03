IF NOT EXISTS (
    SELECT 1 FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID('dbo.Finca') AND name = 'CK_Finca_Estado'
)
    ALTER TABLE dbo.Finca ADD CONSTRAINT CK_Finca_Estado
        CHECK (EstadoFinca IN ('Activa','Inactiva'));

-- Restriccion 2: estados permitidos del lote
IF NOT EXISTS (
    SELECT 1 FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID('dbo.Lote') AND name = 'CK_Lote_Estado'
)
    ALTER TABLE dbo.Lote ADD CONSTRAINT CK_Lote_Estado
        CHECK (EstadoLote IN ('Disponible','Ocupado','Descanso','Inactivo'));

-- Restriccion 3: estados permitidos del cultivo
IF NOT EXISTS (
    SELECT 1 FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID('dbo.Cultivo') AND name = 'CK_Cultivo_Estado'
)
    ALTER TABLE dbo.Cultivo ADD CONSTRAINT CK_Cultivo_Estado
        CHECK (EstadoCultivo IN ('Sembrado','En crecimiento','Cosechado','Perdido'));

-- Restriccion 4: un cultivo Cosechado siempre tiene fecha y produccion real
IF NOT EXISTS (
    SELECT 1 FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID('dbo.Cultivo') AND name = 'CK_Cultivo_CosechaCompleta'
)
    ALTER TABLE dbo.Cultivo ADD CONSTRAINT CK_Cultivo_CosechaCompleta
        CHECK (EstadoCultivo <> 'Cosechado' OR
               (FechaCosechaReal IS NOT NULL AND ProduccionRealKg IS NOT NULL));
GO

-- Indice unico filtrado: un lote no puede tener dos cultivos activos a la vez
-- Protege contra dos cultivos activos simultaneos en el mismo lote.
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID('dbo.Cultivo') AND name = 'UX_Cultivo_UnActivoPorLote'
)
    CREATE UNIQUE INDEX UX_Cultivo_UnActivoPorLote
    ON dbo.Cultivo(IdLote)
    WHERE EstadoCultivo IN ('Sembrado','En crecimiento');
GO