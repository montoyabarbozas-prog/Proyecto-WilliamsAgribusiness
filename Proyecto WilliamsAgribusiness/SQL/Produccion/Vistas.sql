CREATE OR ALTER VIEW dbo.vw_Prod_Trazabilidad
AS
SELECT c.CodigoCultivo, c.NombreCultivo, c.Variedad,
       f.CodigoFinca, f.NombreFinca, f.Provincia,
       l.CodigoLote, l.NombreLote, l.AreaHectareas,
       c.FechaSiembra, c.FechaCosechaEstimada, c.FechaCosechaReal,
       c.EstadoCultivo, c.ProduccionEstimadaKg, c.ProduccionRealKg,
       c.CostoProduccion,
       dbo.fn_CumplimientoProduccionPct(c.ProduccionRealKg, c.ProduccionEstimadaKg) AS CumplimientoPct,
       CASE WHEN c.EstadoCultivo <> 'Cosechado' THEN 'Sin cosechar'
            WHEN c.ProduccionRealKg < c.ProduccionEstimadaKg * 0.85 THEN 'Bajo rendimiento'
            ELSE 'Rendimiento aceptable' END AS AlertaRendimiento
FROM dbo.Cultivo c
INNER JOIN dbo.Lote l ON l.IdLote = c.IdLote
INNER JOIN dbo.Finca f ON f.IdFinca = l.IdFinca;
GO

CREATE OR ALTER VIEW dbo.vw_Prod_CultivosActivos
AS
SELECT c.CodigoCultivo, c.NombreCultivo, f.NombreFinca, l.CodigoLote,
       c.FechaSiembra, c.FechaCosechaEstimada, c.EstadoCultivo,
       c.ProduccionEstimadaKg,
       DATEDIFF(DAY, CAST(GETDATE() AS DATE), c.FechaCosechaEstimada) AS DiasParaCosecha
FROM dbo.Cultivo c
INNER JOIN dbo.Lote l ON l.IdLote = c.IdLote
INNER JOIN dbo.Finca f ON f.IdFinca = l.IdFinca
WHERE c.EstadoCultivo IN ('Sembrado','En crecimiento');
GO
-- Vista 3: KPI de produccion por finca (lotes, cultivos, kg cosechados y costos)
CREATE OR ALTER VIEW dbo.vw_Prod_KPI_Finca
AS
SELECT f.CodigoFinca, f.NombreFinca,
       COUNT(DISTINCT l.IdLote) AS TotalLotes,
       COUNT(DISTINCT c.IdCultivo) AS TotalCultivos,
       COUNT(DISTINCT CASE WHEN c.EstadoCultivo IN ('Sembrado','En crecimiento')
                            THEN c.IdCultivo END) AS CultivosActivos,
       SUM(CASE WHEN c.EstadoCultivo = 'Cosechado' THEN c.ProduccionRealKg ELSE 0 END) AS KgCosechados,
       SUM(CASE WHEN c.EstadoCultivo = 'Cosechado' THEN c.CostoProduccion ELSE 0 END) AS CostoCosechas
FROM dbo.Finca f
LEFT JOIN dbo.Lote l ON l.IdFinca = f.IdFinca
LEFT JOIN dbo.Cultivo c ON c.IdLote = l.IdLote
GROUP BY f.CodigoFinca, f.NombreFinca;
GO

CREATE OR ALTER VIEW dbo.vw_Prod_KPI_Cultivo
AS
SELECT c.NombreCultivo,
       COUNT(*) AS NumeroCosechas,
       SUM(c.ProduccionEstimadaKg) AS KgEstimados,
       SUM(c.ProduccionRealKg) AS KgReales,
       dbo.fn_CumplimientoProduccionPct(SUM(c.ProduccionRealKg), SUM(c.ProduccionEstimadaKg)) AS CumplimientoPct,
       dbo.fn_CostoPorKg(SUM(c.CostoProduccion), SUM(c.ProduccionRealKg)) AS CostoPorKg,
       dbo.fn_RendimientoKgHa(SUM(c.ProduccionRealKg), SUM(l.AreaHectareas)) AS RendimientoKgHa
FROM dbo.Cultivo c
INNER JOIN dbo.Lote l ON l.IdLote = c.IdLote
WHERE c.EstadoCultivo = 'Cosechado'
GROUP BY c.NombreCultivo;
GO
