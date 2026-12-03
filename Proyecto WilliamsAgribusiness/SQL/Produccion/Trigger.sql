IF OBJECT_ID('dbo.trg_Cultivo_AlertaRendimiento', 'TR') IS NOT NULL
    DROP TRIGGER dbo.trg_Cultivo_AlertaRendimiento;
GO
-- Trigger 1: Impide reducir el area de una finca por debajo de la suma de las areas de sus lotes
CREATE OR ALTER TRIGGER dbo.trg_Finca_ValidarArea
ON dbo.Finca
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;
    -- Solo revisa cuando se modifico el area
    IF NOT UPDATE(AreaTotalHectareas) RETURN;

    IF EXISTS (
        SELECT 1 FROM inserted i
        WHERE i.AreaTotalHectareas < (
            SELECT COALESCE(SUM(l.AreaHectareas),0)
            FROM dbo.Lote l WHERE l.IdFinca = i.IdFinca
        )
    )
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 51001, 'No puedes reducir la finca por debajo del area de sus lotes.', 1;
    END;
END;
GO
-- Trigger 2: Valida que los lotes no superen el area de su finca y que un lote con cultivo activo siga Ocupado
CREATE OR ALTER TRIGGER dbo.trg_Lote_ValidarArea
ON dbo.Lote
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- Revision 1: la suma del area de los lotes no puede superar el area de la finca
    IF EXISTS (
        SELECT 1
        FROM dbo.Finca f WITH (UPDLOCK, HOLDLOCK)
        INNER JOIN (SELECT DISTINCT IdFinca FROM inserted) x ON f.IdFinca = x.IdFinca
        WHERE f.AreaTotalHectareas < (
            SELECT COALESCE(SUM(l.AreaHectareas),0)
            FROM dbo.Lote l WHERE l.IdFinca = f.IdFinca
        )
    )
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 51002, 'La suma del area de los lotes supera el area de la finca.', 1;
    END;

    -- Revision 2: un lote con cultivo activo no puede pasar a Disponible, Descanso o Inactivo
    IF EXISTS (
        SELECT 1 FROM inserted i
        WHERE i.EstadoLote IN ('Disponible','Descanso','Inactivo')
          AND EXISTS (SELECT 1 FROM dbo.Cultivo c
                      WHERE c.IdLote = i.IdLote
                        AND c.EstadoCultivo IN ('Sembrado','En crecimiento'))
    )
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 51003, 'Un lote con cultivo activo debe permanecer Ocupado.', 1;
    END;
END;
GO
-- Trigger 3: Pone el lote Ocupado al sembrar y Disponible al cosechar o perder el cultivo
CREATE OR ALTER TRIGGER dbo.trg_Cultivo_SincronizarEstadoLote
ON dbo.Cultivo
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Evita activar cultivos en lotes que estan inactivos o en descanso.
    IF EXISTS (
        SELECT 1 FROM inserted i
        INNER JOIN dbo.Lote l ON i.IdLote = l.IdLote
        WHERE i.EstadoCultivo IN ('Sembrado','En crecimiento')
          AND l.EstadoLote IN ('Inactivo','Descanso')
    )
    BEGIN
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW 51004, 'No se puede sembrar en un lote inactivo o en descanso.', 1;
    END;

    -- Recalcula el estado: con cultivo activo queda Ocupado; sin cultivo activo vuelve a Disponible
    UPDATE l
    SET EstadoLote = x.NuevoEstado
    FROM dbo.Lote l
    CROSS APPLY (SELECT CASE
        WHEN EXISTS (
            SELECT 1 FROM dbo.Cultivo c
            WHERE c.IdLote = l.IdLote
              AND c.EstadoCultivo IN ('Sembrado','En crecimiento')
        ) THEN 'Ocupado'
        WHEN l.EstadoLote = 'Ocupado' THEN 'Disponible'
        ELSE l.EstadoLote END AS NuevoEstado) x
    WHERE l.IdLote IN (
        SELECT IdLote FROM inserted UNION SELECT IdLote FROM deleted
    ) AND l.EstadoLote <> 'Inactivo'
      AND l.EstadoLote <> x.NuevoEstado;
END;
GO