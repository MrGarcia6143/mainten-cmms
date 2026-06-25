-- ============================================================
--  MAINTEN CMMS — Datos de prueba
--  10 Órdenes de Trabajo + 15 Registros de Mantenimiento
--
--  Requiere seed_demo.sql ejecutado previamente (activos
--  BOM-0001, ELE-0001, HVAC-0001, ASC-0001, GEN-0001).
--
--  NOTA sobre tecnico_id: registros_mantenimiento.tecnico_id
--  es NOT NULL. Si no hay perfiles en la empresa, el segundo
--  bloque fallará. En ese caso, ejecutar primero con el rol
--  service_role de Supabase, o reemplazar (SELECT id FROM tec)
--  por el UUID de un perfil válido.
-- ============================================================


-- ─────────────────────────────────────────────────────────────
-- 1. ÓRDENES DE TRABAJO (10)
--    Numeración OT-TEST-XXXX para evitar conflictos con OTs
--    generadas automáticamente (OT-0001, OT-0002...).
-- ─────────────────────────────────────────────────────────────
WITH
  e   AS (SELECT id FROM empresas LIMIT 1),
  act AS (
    SELECT id, sede_id, codigo
    FROM   activos
    WHERE  empresa_id = (SELECT id FROM e)
  )
INSERT INTO ordenes_trabajo (
  id, empresa_id, sede_id, activo_id,
  numero, tipo, prioridad, estado,
  titulo, descripcion,
  fecha_programada, fecha_vencimiento,
  fecha_completada, completada_con_retraso, dias_retraso,
  periodo_anio, periodo_mes
)
SELECT
  gen_random_uuid(),
  (SELECT id FROM e),
  act.sede_id,
  act.id,
  v.numero,
  v.tipo::tipo_ot,
  v.prioridad::prioridad_ot,
  v.estado::estado_ot,
  v.titulo,
  v.descripcion,
  v.f_prog::date,
  v.f_venc::date,
  -- fecha_completada: 8 días después del inicio programado para OTs Completadas
  CASE WHEN v.estado = 'Completada'
       THEN (v.f_prog::date + interval '8 days')::timestamptz
       ELSE NULL END,
  -- completada_con_retraso: la completamos el día 8, ¿supera el vencimiento?
  CASE WHEN v.estado = 'Completada'
            AND (v.f_prog::date + 8) > v.f_venc::date
       THEN true ELSE false END,
  -- dias_retraso
  CASE
    WHEN v.estado = 'Vencida'
         THEN CURRENT_DATE - v.f_venc::date
    WHEN v.estado = 'Completada'
         AND (v.f_prog::date + 8) > v.f_venc::date
         THEN (v.f_prog::date + 8) - v.f_venc::date
    ELSE NULL
  END,
  EXTRACT(YEAR  FROM v.f_prog::date)::int,
  EXTRACT(MONTH FROM v.f_prog::date)::int
FROM (VALUES
  -- cod_activo | numero | tipo | prioridad | estado | titulo | descripcion | f_prog | f_venc
  (
    'BOM-0001', 'OT-TEST-0001', 'Preventiva', 'Alta', 'Pendiente',
    'Mantención mensual — Bomba Agua Potable B-001',
    'Revisión de presiones, caudales, lubricación de rodamientos y estado del sello mecánico.',
    '2026-06-20', '2026-07-20'
  ),
  (
    'ELE-0001', 'OT-TEST-0002', 'Preventiva', 'Alta', 'En curso',
    'Revisión termográfica — Tablero Eléctrico TE-01',
    'Inspección con cámara termográfica, ajuste de conexiones y verificación de protecciones térmicas.',
    '2026-06-01', '2026-06-30'
  ),
  (
    'HVAC-0001', 'OT-TEST-0003', 'Preventiva', 'Media', 'Completada',
    'Mantención trimestral — Aire Acondicionado AC-01',
    'Limpieza de filtros de retorno, revisión de compresor y verificación de carga de refrigerante R-410A.',
    '2026-05-01', '2026-05-28'
  ),
  (
    'ASC-0001', 'OT-TEST-0004', 'Correctiva', 'Alta', 'Completada',
    'Corrección de desnivelación en paradas — Ascensor A-01',
    'Ajuste de encoder de posición y calibración del sistema de nivelación. Prueba de 20 viajes tras la corrección.',
    '2026-04-15', '2026-04-22'
  ),
  (
    'GEN-0001', 'OT-TEST-0005', 'Preventiva', 'Alta', 'Vencida',
    'Prueba de carga — Grupo Electrógeno GE-01',
    'Prueba de arranque automático y operación bajo carga al 100 % durante 30 minutos. Registrar voltajes y temperaturas.',
    '2026-05-15', '2026-06-14'
  ),
  (
    'BOM-0001', 'OT-TEST-0006', 'Predictiva', 'Media', 'Completada',
    'Análisis de vibraciones — Bomba B-001',
    'Medición de vibraciones con analizador portátil en rodamientos de succión y descarga. Comparar con línea base.',
    '2026-03-01', '2026-03-31'
  ),
  (
    'ELE-0001', 'OT-TEST-0007', 'Preventiva', 'Media', 'Pendiente',
    'Mantención mensual — Tablero Eléctrico TE-01',
    'Limpieza interior, verificación de protecciones térmicas y magnéticas, ajuste de bornes de salida.',
    '2026-07-01', '2026-07-31'
  ),
  (
    'HVAC-0001', 'OT-TEST-0008', 'Correctiva', 'Alta', 'Cancelada',
    'Reparación de fuga de refrigerante — Aire Acondicionado AC-01',
    'OT cancelada por falta de disponibilidad del técnico especialista certificado RSEC. Reprogramar.',
    '2026-06-10', '2026-06-17'
  ),
  (
    'ASC-0001', 'OT-TEST-0009', 'Preventiva', 'Alta', 'Vencida',
    'Mantención semestral — Ascensor A-01',
    'Revisión completa de cables de tracción, contrapesos, motor de tracción y sistema de seguridad.',
    '2026-05-01', '2026-05-31'
  ),
  (
    'GEN-0001', 'OT-TEST-0010', 'Emergencia', 'Alta', 'En curso',
    'Atención urgente: falla en arranque — Grupo Electrógeno GE-01',
    'El generador no arrancó durante la prueba semanal programada. Revisar batería, motor de arranque y sistema de control.',
    '2026-06-22', '2026-06-29'
  )
) AS v(cod_activo, numero, tipo, prioridad, estado, titulo, descripcion, f_prog, f_venc)
JOIN act ON act.codigo = v.cod_activo;


-- ─────────────────────────────────────────────────────────────
-- 2. REGISTROS DE MANTENIMIENTO (15)
--    Distribuidos entre los 5 activos demo.
--    Sin orden_trabajo_id (registros manuales/históricos).
-- ─────────────────────────────────────────────────────────────
WITH
  e   AS (SELECT id FROM empresas LIMIT 1),
  act AS (
    SELECT id, sede_id, codigo
    FROM   activos
    WHERE  empresa_id = (SELECT id FROM e)
  ),
  tec AS (
    SELECT id
    FROM   perfiles
    WHERE  empresa_id = (SELECT id FROM e)
    LIMIT  1
  )
INSERT INTO registros_mantenimiento (
  id, empresa_id, sede_id, activo_id, tecnico_id,
  tipo, fecha_realizado, duracion_hrs, costo_clp,
  descripcion_trabajo, realizado_con_retraso, dias_retraso
)
SELECT
  gen_random_uuid(),
  (SELECT id FROM e),
  act.sede_id,
  act.id,
  (SELECT id FROM tec),
  v.tipo::tipo_mantenimiento,
  v.fecha::date,
  v.hrs::numeric,
  v.costo::numeric,
  v.descripcion,
  v.retraso::boolean,
  v.dias_ret::int
FROM (VALUES
  -- ── BOM-0001 (4 registros) ──────────────────────────────
  (
    'BOM-0001', 'Preventivo', '2026-01-15', '2.5', '45000',
    'Revisión mensual: verificación de presiones, caudales y lubricación de rodamientos. Estado general bueno. Sin novedades.',
    'false', NULL
  ),
  (
    'BOM-0001', 'Preventivo', '2026-02-14', '2.0', '45000',
    'Revisión mensual: limpieza de filtros de succión, verificación de sello mecánico y prensaestopas. Sin fugas. Sin novedades.',
    'false', NULL
  ),
  (
    'BOM-0001', 'Correctivo', '2026-03-22', '4.5', '185000',
    'Reemplazo de sello mecánico tipo cartucho por fuga detectada en carcasa. Se verificó alineación de eje y ajustó prensaestopa. Sistema operativo tras reparación.',
    'false', NULL
  ),
  (
    'BOM-0001', 'Preventivo', '2026-04-15', '2.5', '45000',
    'Revisión mensual post-reparación: presiones y caudales normales, sin fugas visibles. Sello mecánico nuevo en buen estado.',
    'false', NULL
  ),

  -- ── ELE-0001 (3 registros) ──────────────────────────────
  (
    'ELE-0001', 'Preventivo', '2026-01-20', '1.5', '30000',
    'Revisión termográfica: se detectaron 3 bornes con temperatura elevada en barra de salida; se ajustaron conexiones. Temperatura de operación normal al cierre.',
    'false', NULL
  ),
  (
    'ELE-0001', 'Preventivo', '2026-02-18', '1.5', '30000',
    'Revisión mensual: limpieza de compartimiento interior, verificación de protecciones térmicas y magnéticas. Sin novedades.',
    'false', NULL
  ),
  (
    'ELE-0001', 'Correctivo', '2026-03-05', '3.0', '120000',
    'Reemplazo de interruptor termomagnético 3x63A en circuito de fuerza por disparo intermitente bajo carga normal. Se verificó coordinación de protecciones tras el cambio.',
    'true', '2'
  ),

  -- ── HVAC-0001 (3 registros) ─────────────────────────────
  (
    'HVAC-0001', 'Preventivo', '2026-01-10', '3.0', '95000',
    'Mantención trimestral: limpieza de filtros de retorno, revisión de compresor, medición de presiones alta/baja de refrigerante R-410A. Valores dentro de rango normal.',
    'false', NULL
  ),
  (
    'HVAC-0001', 'Revisión', '2026-02-28', '1.0', '20000',
    'Revisión de rutina: verificación visual de unidad exterior e interior, limpieza superficial de aletas de condensador. Sin anomalías detectadas.',
    'false', NULL
  ),
  (
    'HVAC-0001', 'Preventivo', '2026-05-08', '3.5', '95000',
    'Mantención trimestral: recarga de refrigerante R-410A (0.5 kg), limpieza de evaporador, verificación de drenajes y prueba de funcionamiento en frío.',
    'false', NULL
  ),

  -- ── ASC-0001 (3 registros) ──────────────────────────────
  (
    'ASC-0001', 'Preventivo', '2026-01-08', '2.0', '75000',
    'Mantención trimestral: revisión de frenos, puertas automáticas y nivelación de cabina. Lubricación de guías, cables de tracción y poleas de desvío.',
    'false', NULL
  ),
  (
    'ASC-0001', 'Predictivo', '2026-03-20', '2.5', '85000',
    'Análisis de vibraciones y medición de desgaste en cables de tracción. Cable N°2 presenta desgaste incipiente en zona de acanaladura. Se recomienda programar reemplazo en próxima mantención semestral.',
    'false', NULL
  ),
  (
    'ASC-0001', 'Correctivo', '2026-04-18', '5.0', '320000',
    'Corrección de desnivelación en pisos 3 y 7: ajuste de encoder de posición y calibración del sistema de nivelación electrónica. Se realizaron 20 viajes de prueba tras la corrección.',
    'true', '3'
  ),

  -- ── GEN-0001 (2 registros) ──────────────────────────────
  (
    'GEN-0001', 'Preventivo', '2026-02-12', '4.0', '110000',
    'Mantención anual: cambio de aceite de motor (15W-40, 12 L), filtros de aceite y aire, revisión de correas de transmisión y batería de arranque (12V/100Ah). Motor en buen estado.',
    'false', NULL
  ),
  (
    'GEN-0001', 'Preventivo', '2026-04-10', '3.0', '75000',
    'Prueba de carga al 75 % durante 1 hora: temperaturas de motor, presión de aceite y voltajes de generación dentro de rango normal. Sin novedades.',
    'false', NULL
  )

) AS v(cod_activo, tipo, fecha, hrs, costo, descripcion, retraso, dias_ret)
JOIN act ON act.codigo = v.cod_activo;
