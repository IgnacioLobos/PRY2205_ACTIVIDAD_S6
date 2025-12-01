------------------------CASO 1---------------------------------
SELECT
  p.id_profesional AS "ID",
  RTRIM(p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre) AS "PROFESIONAL",
  
  NVL( (SELECT COUNT(*) FROM asesoria a JOIN empresa e ON a.cod_empresa=e.cod_empresa
        WHERE a.id_profesional = p.id_profesional AND e.cod_sector = 3), 0) 
        AS "NRO ASESORIA BANCA",
        
  TO_CHAR(
    NVL( (SELECT ROUND(SUM(a.honorario)) 
          FROM asesoria a JOIN empresa e ON a.cod_empresa=e.cod_empresa
          WHERE a.id_profesional = p.id_profesional AND e.cod_sector = 3), 0),
    '$999G999G999' ) AS "MONTO_TOTAL_BANCA",
        
  NVL( (SELECT COUNT(*) FROM asesoria a JOIN empresa e ON a.cod_empresa=e.cod_empresa
        WHERE a.id_profesional = p.id_profesional AND e.cod_sector = 4), 0)
        AS "NRO ASESORIA RETAIL",
        
  TO_CHAR(
    NVL( (SELECT ROUND(SUM(a.honorario)) 
          FROM asesoria a JOIN empresa e ON a.cod_empresa=e.cod_empresa
          WHERE a.id_profesional = p.id_profesional AND e.cod_sector = 4), 0),
    '$999G999G999' ) AS "MONTO_TOTAL_RETAIL",
        
  ( NVL( (SELECT COUNT(*) FROM asesoria a JOIN empresa e ON a.cod_empresa=e.cod_empresa
           WHERE a.id_profesional = p.id_profesional AND e.cod_sector = 3), 0)
  + NVL( (SELECT COUNT(*) FROM asesoria a JOIN empresa e ON a.cod_empresa=e.cod_empresa
           WHERE a.id_profesional = p.id_profesional AND e.cod_sector = 4), 0)
  ) AS "TOTAL ASESORIAS",
  
  TO_CHAR(
    ROUND(
      NVL( (SELECT SUM(a.honorario) 
            FROM asesoria a JOIN empresa e ON a.cod_empresa=e.cod_empresa
            WHERE a.id_profesional = p.id_profesional 
              AND e.cod_sector IN (3,4) ), 0)
    ),
    '$999G999G999' ) AS "TOTAL HONORARIOS"
        
FROM profesional p

WHERE p.id_profesional IN (
    SELECT id_profesional
    FROM (
        SELECT a.id_profesional
        FROM asesoria a JOIN empresa e ON a.cod_empresa = e.cod_empresa
        WHERE e.cod_sector = 3
        GROUP BY a.id_profesional
    )
  
    INTERSECT
    SELECT id_profesional
    FROM (
        SELECT a.id_profesional
        FROM asesoria a JOIN empresa e ON a.cod_empresa = e.cod_empresa
        WHERE e.cod_sector = 4
        GROUP BY a.id_profesional
    )
)
ORDER BY p.id_profesional ASC;

------------------------CASO 2-----------------------

CREATE TABLE REPORTE_MES AS
SELECT
    p.id_profesional        AS ID_PROF,
    RTRIM(p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre) AS NOMBRE_COMPLETO,
    prof.nombre_profesion   AS NOMBRE_PROFESION,
    c.nom_comuna            AS NOM_COMUNA,
    COUNT(*)                AS NRO_ASESORIAS,
    ROUND(SUM(a.honorario)) AS MONTO_TOTAL_HONORARIOS,
    ROUND(AVG(a.honorario)) AS PROMEDIO_HONORARIO,
    ROUND(MIN(a.honorario)) AS HONORARIO_MINIMO,
    ROUND(MAX(a.honorario)) AS HONORARIO_MAXIMO
    
FROM profesional p
JOIN profesion prof ON p.cod_profesion = prof.cod_profesion
JOIN comuna c ON p.cod_comuna = c.cod_comuna
JOIN asesoria a ON a.id_profesional = p.id_profesional
WHERE EXTRACT(MONTH FROM a.fin_asesoria) = 4
    AND EXTRACT(YEAR  FROM a.fin_asesoria) = EXTRACT(YEAR FROM SYSDATE) - 1
GROUP BY
    p.id_profesional,
    RTRIM(p.appaterno || ' ' || p.apmaterno || ' ' || p.nombre),
    prof.nombre_profesion,
    c.nom_comuna;

-------------Aqui se ve la tabla creada arriba-------------
SELECT *
FROM REPORTE_MES
ORDER BY id_prof;

---------------------------------CASO3---------------------------------

SELECT
    ROUND(SUM(a.honorario)) AS HONORARIO,
    p.id_profesional,
    p.numrun_prof AS NUMRUN_PROF,
    p.sueldo AS SUELDO
FROM profesional p
JOIN asesoria a ON a.id_profesional = p.id_profesional
WHERE EXTRACT(MONTH FROM a.fin_asesoria) = 3
    AND EXTRACT(YEAR FROM a.fin_asesoria) = EXTRACT(YEAR FROM SYSDATE) - 1
GROUP BY p.id_profesional, p.numrun_prof, p.sueldo
ORDER BY p.id_profesional;


-- Aqui se aplican los incrementos de sueldo segun lo solicitado por el cliente.
MERGE INTO profesional p
USING (
    SELECT 
        a.id_profesional,
        ROUND(p.sueldo * CASE 
                          WHEN SUM(a.honorario) < 1000000 THEN 1.10
                          ELSE 1.15
                        END) AS nuevo_sueldo
    FROM asesoria a
    JOIN profesional p ON p.id_profesional = a.id_profesional
    WHERE EXTRACT(MONTH FROM a.fin_asesoria) = 3
        AND EXTRACT(YEAR FROM a.fin_asesoria) = EXTRACT(YEAR FROM SYSDATE) - 1
    GROUP BY a.id_profesional, p.sueldo
) t
ON (p.id_profesional = t.id_profesional)
WHEN MATCHED THEN
    UPDATE SET p.sueldo = t.nuevo_sueldo;


ROLLBACK;