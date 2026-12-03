CREATE OR ALTER FUNCTION dbo.fn_RendimientoKgHa
(
    @Kg DECIMAL(14,2), @Hectareas DECIMAL(10,2)
)
RETURNS DECIMAL(14,2)
AS
BEGIN
    RETURN CASE WHEN @Kg IS NULL OR @Hectareas IS NULL OR @Hectareas <= 0
                THEN NULL ELSE @Kg / @Hectareas END;
END;
GO
-- Funcion 2: Calcular el porcentaje de cumplimiento (produccion real vs estimada)
CREATE OR ALTER FUNCTION dbo.fn_CumplimientoProduccionPct
(
    @KgReal DECIMAL(14,2), @KgEstimado DECIMAL(14,2)
)
RETURNS DECIMAL(12,2)
AS
BEGIN
    RETURN CASE WHEN @KgReal IS NULL OR @KgEstimado IS NULL OR @KgEstimado <= 0
                THEN NULL ELSE @KgReal * 100.0 / @KgEstimado END;
END;
GO
-- Funcion 3: Calcular el costo de produccion por cada kilo cosechado
CREATE OR ALTER FUNCTION dbo.fn_CostoPorKg
(
    @Costo DECIMAL(14,2), @KgReal DECIMAL(14,2)
)
RETURNS DECIMAL(14,2)
AS
BEGIN
    RETURN CASE WHEN @Costo IS NULL OR @KgReal IS NULL OR @KgReal <= 0
                THEN NULL ELSE @Costo / @KgReal END;
END;
GO