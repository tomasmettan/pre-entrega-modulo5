
-- 1. CTE: ventas_mensuales
WITH ventas_mensuales AS (
    SELECT
        DATE_TRUNC('month', v.fecha)::DATE AS mes, -- Redondeo fecha
        ca.id_categoria, -- Muestro id de categoria
        ca.nombre AS categoria, -- Nombre de categoria
        SUM(v.cantidad * v.precio_unitario) AS monto -- Calcula el importe total vendido multiplicando
    FROM categorias ca
    INNER JOIN productos p
        ON ca.id_categoria = p.id_categoria
    INNER JOIN ventas v
        ON p.id_producto = v.id_producto -- Join de tablas productos y ventas
    WHERE v.estado <> 'Cancelada' -- Se excluyen las ventas canceladas.
    GROUP BY
        DATE_TRUNC('month', v.fecha),
        ca.id_categoria,
        ca.nombre), -- Agrupa las ventas por mes y categoria.

-- 2. CTE: metricas_ventana
metricas_ventana AS (
    SELECT
        mes,
        id_categoria,
        categoria,
        monto,
        RANK() OVER (
            PARTITION BY mes
            ORDER BY monto DESC
        ) AS ranking, -- RANK(): determina la posicion de cada categoria
						-- segun sus ventas dentro de cada mes.
        SUM(monto) OVER (
            PARTITION BY id_categoria
            ORDER BY mes
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS acumulado -- SUM() OVER(): calcula el acumulado de ventas
						-- de cada categoria a lo largo de los meses.
    FROM ventas_mensuales
)



-- 3. CONSULTA FINAL ENTREGABLE
SELECT
    TO_CHAR(mes, 'YYYY-MM') AS anio_mes,
    categoria,
    monto AS venta_total,
    ranking,
    acumulado,  --Reporte con año y mes, categoria, monto de venta, ranking y el acumulado

-- Se utiliza CASE WHEN para comparar las ventas
-- mensuales contra el promedio historico de ventas
-- de la misma categoria.
    CASE
        WHEN monto > (
            SELECT AVG(vm.monto)
            FROM ventas_mensuales vm
            WHERE vm.id_categoria = metricas_ventana.id_categoria
        )
        THEN 'Exitoso' -- Si el monto mensual supera el promedio:'Exitoso'

        ELSE 'Bajo el promedio'  -- En caso contrario:'Bajo el promedio'
    END AS comparativa
FROM metricas_ventana
ORDER BY mes, ranking; -- Ordenada por mes y ranking
