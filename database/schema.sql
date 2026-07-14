-- ============================================================
--  MANTIA CMMS — Esquema completo de base de datos
--  Motor: PostgreSQL (Supabase)
--  Ejecutar completo, de una sola vez, en el SQL Editor de un
--  proyecto Supabase nuevo. No requiere ningún otro archivo SQL
--  aparte de este (ver seed_demo.sql para datos de ejemplo).
-- ============================================================


-- ────────────────────────────────────────────────────────────
-- 0. EXTENSIONES
-- ────────────────────────────────────────────────────────────
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pg_cron";       -- para OTs automáticas diarias


-- ────────────────────────────────────────────────────────────
-- 1. EMPRESAS
--    Multi-tenant preparado: cada fila es una empresa cliente.
--    Si hoy solo hay una, igual todas las tablas la referencian.
-- ────────────────────────────────────────────────────────────
CREATE TABLE empresas (
  id          uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  nombre      text NOT NULL,
  rut         text,                          -- RUT empresa (Chile)
  logo_url    text,
  plan        text NOT NULL DEFAULT 'starter'
              CONSTRAINT empresas_plan_check CHECK (plan IN ('starter', 'professional', 'corporate')),
              -- starter: 8 usuarios, 150 activos, sin auto-planes
              -- professional: 25 usuarios, 500 activos, auto-planes, KPIs, PDF
              -- corporate: ilimitado, ranking multi-sede, reporting ejecutivo
  activa      boolean NOT NULL DEFAULT true,
  created_at  timestamptz NOT NULL DEFAULT now()
);


-- ────────────────────────────────────────────────────────────
-- 2. SEDES (Centros de trabajo)
--    Una empresa tiene N sedes.
-- ────────────────────────────────────────────────────────────
CREATE TABLE sedes (
  id          uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  empresa_id  uuid NOT NULL REFERENCES empresas(id) ON DELETE CASCADE,
  nombre      text NOT NULL,
  direccion   text,
  ciudad      text,
  activa      boolean NOT NULL DEFAULT true,
  created_at  timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_sedes_empresa ON sedes(empresa_id);


-- ────────────────────────────────────────────────────────────
-- 3. PERFILES DE USUARIO
--    Extiende auth.users de Supabase.
--    Un usuario pertenece a UNA empresa y UNA sede (o NULL = todas, para Admin global).
-- ────────────────────────────────────────────────────────────
CREATE TYPE rol_usuario AS ENUM ('admin', 'supervisor', 'tecnico');

CREATE TABLE perfiles (
  id                     uuid PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  empresa_id             uuid NOT NULL REFERENCES empresas(id) ON DELETE CASCADE,
  sede_id                uuid REFERENCES sedes(id) ON DELETE SET NULL,  -- NULL = acceso a todas las sedes (admin global)
  nombre                 text NOT NULL,
  apellido               text,
  rol                    rol_usuario NOT NULL DEFAULT 'tecnico',
  telefono               text,
  avatar_url             text,
  activo                 boolean NOT NULL DEFAULT true,
  debe_cambiar_password  boolean NOT NULL DEFAULT false,  -- true tras invitación, hasta el primer cambio de clave
  created_at             timestamptz NOT NULL DEFAULT now(),
  updated_at             timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_perfiles_empresa ON perfiles(empresa_id);
CREATE INDEX idx_perfiles_sede    ON perfiles(sede_id);


-- ────────────────────────────────────────────────────────────
-- 4. TIPOS DE ACTIVO
--    Catálogo maestro: Bomba, Motor, HVAC, Eléctrico, etc.
--    A nivel empresa (cada empresa puede tener sus propios tipos).
--    categoria agrupa los tipos en 6 especialidades técnicas;
--    el dashboard usa este campo para los gráficos por especialidad.
-- ────────────────────────────────────────────────────────────
CREATE TABLE tipos_activo (
  id          uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  empresa_id  uuid NOT NULL REFERENCES empresas(id) ON DELETE CASCADE,
  nombre      text NOT NULL,
  icono       text,                          -- nombre de icono (ej: "wrench", "zap")
  categoria   text CONSTRAINT tipos_activo_categoria_check CHECK (categoria IS NULL OR categoria IN (
                'Climatización', 'Eléctrico', 'Redes de Incendio',
                'Sanitario', 'Transporte Vertical', 'Infraestructura'
              )),
  created_at  timestamptz NOT NULL DEFAULT now(),
  UNIQUE (empresa_id, nombre)
);

CREATE INDEX idx_tipos_activo_empresa ON tipos_activo(empresa_id);


-- ────────────────────────────────────────────────────────────
-- 5. FRECUENCIAS
--    Catálogo fijo con días equivalentes para cálculos.
--    dias_intervalo = días entre mantenciones consecutivas.
--    mantenciones_año = cuántas se esperan en un año completo.
-- ────────────────────────────────────────────────────────────
CREATE TABLE frecuencias (
  id                  serial PRIMARY KEY,
  nombre              text NOT NULL UNIQUE,  -- 'Mensual', 'Trimestral', etc.
  dias_intervalo      int  NOT NULL,          -- días entre mantenciones
  mantenciones_anio   int  NOT NULL           -- esperadas en 365 días
);

INSERT INTO frecuencias (nombre, dias_intervalo, mantenciones_anio) VALUES
  ('Diaria',         1,   365),
  ('Semanal',        7,    52),
  ('Quincenal',     15,    24),
  ('Mensual',       30,    12),
  ('Bimensual',     60,     6),
  ('Trimestral',    90,     4),
  ('Cuatrimestral', 120,    3),
  ('Semestral',     180,    2),
  ('Anual',         365,    1);


-- ────────────────────────────────────────────────────────────
-- 6. ACTIVOS
--    El corazón del sistema. Un activo pertenece a una sede.
--    especialidad comparte las mismas 6 categorías que
--    tipos_activo.categoria; proveedor es el nombre del
--    contratista externo a cargo del activo (texto libre).
-- ────────────────────────────────────────────────────────────
CREATE TYPE criticidad_activo AS ENUM ('Alta', 'Media', 'Baja');
CREATE TYPE estado_activo     AS ENUM ('Activo', 'Inactivo', 'En reparación', 'Dado de baja');

CREATE TABLE activos (
  id                  uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  empresa_id          uuid NOT NULL REFERENCES empresas(id) ON DELETE CASCADE,
  sede_id             uuid NOT NULL REFERENCES sedes(id)    ON DELETE CASCADE,
  tipo_activo_id      uuid REFERENCES tipos_activo(id)      ON DELETE SET NULL,
  frecuencia_id       int  NOT NULL REFERENCES frecuencias(id),

  -- Identificación
  codigo              text NOT NULL,           -- Ingresado manualmente por el usuario. Ej: "BOM-0001". Único por empresa.
  nombre              text NOT NULL,
  area                text,                    -- ej: "Sala de Bombas", "Piso 2"
  marca               text,
  modelo              text,
  numero_serie        text,
  anio_fabricacion    int,
  proveedor           text,                    -- contratista externo a cargo (texto libre)
  especialidad        text CONSTRAINT activos_especialidad_check CHECK (especialidad IS NULL OR especialidad IN (
                        'Climatización', 'Eléctrico', 'Redes de Incendio',
                        'Sanitario', 'Transporte Vertical', 'Infraestructura'
                      )),

  -- Estado
  criticidad          criticidad_activo NOT NULL DEFAULT 'Media',
  estado              estado_activo     NOT NULL DEFAULT 'Activo',

  -- QR
  qr_url              text,                    -- URL que codifica el QR

  -- Tracking
  activo_en_plan      boolean NOT NULL DEFAULT true,  -- false = excluido del cálculo de cumplimiento
  created_at          timestamptz NOT NULL DEFAULT now(),
  updated_at          timestamptz NOT NULL DEFAULT now(),

  UNIQUE (empresa_id, codigo)                  -- código único por empresa
);

CREATE INDEX idx_activos_empresa   ON activos(empresa_id);
CREATE INDEX idx_activos_sede      ON activos(sede_id);
CREATE INDEX idx_activos_frecuencia ON activos(frecuencia_id);
CREATE INDEX idx_activos_estado    ON activos(estado);


-- ────────────────────────────────────────────────────────────
-- 7. PLANES DE MANTENIMIENTO
--    Define QUÉ hacer y CADA CUÁNTO. Al crearse genera OTs automáticas.
--    sede_ids es el campo canónico de cobertura (multi-sede);
--    sede_id se mantiene solo por compatibilidad con datos antiguos.
-- ────────────────────────────────────────────────────────────
CREATE TABLE planes (
  id                  uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  empresa_id          uuid NOT NULL REFERENCES empresas(id)   ON DELETE CASCADE,
  sede_id             uuid REFERENCES sedes(id)               ON DELETE SET NULL,  -- NULL cuando el plan cubre múltiples sedes
  sede_ids            uuid[] NOT NULL DEFAULT '{}',           -- campo canónico: sedes cubiertas por el plan
  tipo_activo_id      uuid REFERENCES tipos_activo(id)        ON DELETE SET NULL,
  frecuencia_id       int  NOT NULL REFERENCES frecuencias(id),
  responsable_id      uuid REFERENCES perfiles(id)            ON DELETE SET NULL,
  creado_por          uuid REFERENCES perfiles(id)            ON DELETE SET NULL,  -- controla quién puede eliminar el plan

  nombre              text NOT NULL,
  descripcion         text,
  tiempo_estimado_hrs numeric(6,2),            -- horas estimadas de trabajo
  activo              boolean NOT NULL DEFAULT true,
  es_permanente       boolean NOT NULL DEFAULT false,  -- admin puede marcar planes permanentes
  checklist           jsonb   NOT NULL DEFAULT '[]',   -- [{id, texto, requerido}]

  -- Control de ciclos automáticos
  proxima_ejecucion   date,                    -- cuándo generar la próxima OT
  ultima_ejecucion    date,

  created_at          timestamptz NOT NULL DEFAULT now(),
  updated_at          timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_planes_empresa  ON planes(empresa_id);
CREATE INDEX idx_planes_sede     ON planes(sede_id);
CREATE INDEX idx_planes_proxima  ON planes(proxima_ejecucion) WHERE activo = true;


-- ────────────────────────────────────────────────────────────
-- 8. ÓRDENES DE TRABAJO
--    Instancia ejecutable de un plan (o manual).
--    activo_id es el activo principal; activo_ids cubre OTs
--    que abarcan varios activos a la vez (activo_id queda
--    como el primero de activo_ids por compatibilidad).
-- ────────────────────────────────────────────────────────────
CREATE TYPE estado_ot AS ENUM ('Pendiente', 'En curso', 'Completada', 'Vencida', 'Cancelada');
CREATE TYPE tipo_ot   AS ENUM ('Preventiva', 'Correctiva', 'Predictiva', 'Emergencia');
CREATE TYPE prioridad_ot AS ENUM ('Alta', 'Media', 'Baja');

CREATE TABLE ordenes_trabajo (
  id                  uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  empresa_id          uuid NOT NULL REFERENCES empresas(id)     ON DELETE CASCADE,
  sede_id             uuid NOT NULL REFERENCES sedes(id)        ON DELETE CASCADE,
  activo_id           uuid NOT NULL REFERENCES activos(id)      ON DELETE CASCADE,
  activo_ids          uuid[] NOT NULL DEFAULT '{}',             -- todos los activos cubiertos por la OT
  plan_id             uuid REFERENCES planes(id)                ON DELETE SET NULL,  -- NULL = OT manual
  tecnico_id          uuid REFERENCES perfiles(id)              ON DELETE SET NULL,
  creado_por          uuid REFERENCES perfiles(id)              ON DELETE SET NULL,

  -- Identificación
  numero              text NOT NULL,           -- ej: "OT-2026-0042"
  tipo                tipo_ot     NOT NULL DEFAULT 'Preventiva',
  prioridad           prioridad_ot NOT NULL DEFAULT 'Media',
  estado              estado_ot   NOT NULL DEFAULT 'Pendiente',

  -- Descripción
  titulo              text NOT NULL,
  descripcion         text,
  checklist_snapshot  jsonb DEFAULT '[]',      -- copia del checklist del plan al momento de crear

  -- Fechas
  fecha_programada    date NOT NULL,
  fecha_vencimiento   date NOT NULL,
  fecha_inicio        timestamptz,             -- cuando el técnico empieza
  fecha_completada    timestamptz,             -- cuando se marca como completada

  -- Control de retraso (CLAVE para reportes)
  completada_con_retraso boolean NOT NULL DEFAULT false,
  dias_retraso           int,                  -- NULL si a tiempo, >0 si tardía

  -- Periodo al que pertenece (para cálculo de cumplimiento)
  periodo_anio        int  NOT NULL DEFAULT EXTRACT(YEAR FROM CURRENT_DATE)::int,
  periodo_mes         int  NOT NULL DEFAULT EXTRACT(MONTH FROM CURRENT_DATE)::int,

  created_at          timestamptz NOT NULL DEFAULT now(),
  updated_at          timestamptz NOT NULL DEFAULT now(),

  UNIQUE (empresa_id, numero)
);

CREATE INDEX idx_ot_empresa    ON ordenes_trabajo(empresa_id);
CREATE INDEX idx_ot_sede       ON ordenes_trabajo(sede_id);
CREATE INDEX idx_ot_activo     ON ordenes_trabajo(activo_id);
CREATE INDEX idx_ot_tecnico    ON ordenes_trabajo(tecnico_id);
CREATE INDEX idx_ot_estado     ON ordenes_trabajo(estado);
CREATE INDEX idx_ot_vencimiento ON ordenes_trabajo(fecha_vencimiento);
CREATE INDEX idx_ot_periodo    ON ordenes_trabajo(periodo_anio, periodo_mes);


-- ────────────────────────────────────────────────────────────
-- 9. INFORMES GRUPO
--    Agrupa registros de mantenimiento cuando un mismo informe
--    de proveedor cubre múltiples activos del mismo tipo.
--    Flujo: crear 1 informe_grupo → N registros_mantenimiento.
-- ────────────────────────────────────────────────────────────
CREATE TABLE informes_grupo (
  id                  uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  empresa_id          uuid NOT NULL REFERENCES empresas(id)        ON DELETE CASCADE,
  sede_id             uuid NOT NULL REFERENCES sedes(id)           ON DELETE CASCADE,
  tipo_activo_id      uuid REFERENCES tipos_activo(id)             ON DELETE SET NULL,
  creado_por          uuid REFERENCES perfiles(id)                 ON DELETE SET NULL,

  titulo              text NOT NULL,           -- ej: "Revisión semestral bombas — Proveedor X"
  proveedor           text,                    -- nombre del proveedor externo (opcional)
  fecha_informe       date NOT NULL,
  descripcion_general text,                    -- descripción común a todos los activos del informe
  adjunto_url         text,                    -- URL al PDF del informe en Storage

  created_at          timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_informes_grupo_empresa ON informes_grupo(empresa_id);
CREATE INDEX idx_informes_grupo_sede    ON informes_grupo(sede_id);


-- ────────────────────────────────────────────────────────────
-- 10. REGISTROS DE MANTENIMIENTO
--    El técnico registra lo que hizo al completar una OT.
--    Si viene de un informe multi-activo, informe_grupo_id
--    apunta al grupo padre; activo_id identifica cada activo.
-- ────────────────────────────────────────────────────────────
CREATE TYPE tipo_mantenimiento AS ENUM ('Preventivo', 'Correctivo', 'Predictivo', 'Emergencia', 'Revisión');

CREATE TABLE registros_mantenimiento (
  id                  uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  empresa_id          uuid NOT NULL REFERENCES empresas(id)        ON DELETE CASCADE,
  sede_id             uuid NOT NULL REFERENCES sedes(id)           ON DELETE CASCADE,
  activo_id           uuid NOT NULL REFERENCES activos(id)         ON DELETE CASCADE,
  orden_trabajo_id    uuid UNIQUE REFERENCES ordenes_trabajo(id)   ON DELETE SET NULL,
  informe_grupo_id    uuid REFERENCES informes_grupo(id)           ON DELETE SET NULL,
  tecnico_id          uuid NOT NULL REFERENCES perfiles(id)        ON DELETE RESTRICT,

  tipo                tipo_mantenimiento NOT NULL DEFAULT 'Preventivo',
  fecha_realizado     date NOT NULL,
  duracion_hrs        numeric(6,2),            -- horas reales trabajadas
  costo_clp           numeric(14,0),           -- costo en pesos chilenos

  -- Descripción del trabajo
  descripcion_trabajo text NOT NULL,           -- mínimo 5 caracteres
  descripcion_fallo   text,                    -- solo correctivos

  -- Checklist completado
  checklist_completado jsonb DEFAULT '[]',     -- [{id, texto, completado, observacion}]

  -- Control de retraso (se copia desde la OT)
  realizado_con_retraso boolean NOT NULL DEFAULT false,
  dias_retraso           int,

  -- Adjuntos (URLs a Supabase Storage)
  adjuntos            jsonb DEFAULT '[]',      -- [{nombre, url, tipo}]

  created_at          timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_rm_empresa  ON registros_mantenimiento(empresa_id);
CREATE INDEX idx_rm_sede     ON registros_mantenimiento(sede_id);
CREATE INDEX idx_rm_activo   ON registros_mantenimiento(activo_id);
CREATE INDEX idx_rm_tecnico  ON registros_mantenimiento(tecnico_id);
CREATE INDEX idx_rm_fecha    ON registros_mantenimiento(fecha_realizado);
CREATE INDEX idx_rm_tipo          ON registros_mantenimiento(tipo);
CREATE INDEX idx_rm_informe_grupo ON registros_mantenimiento(informe_grupo_id);


-- ────────────────────────────────────────────────────────────
-- 11. CONTADOR DE CÓDIGOS
--     Para generar códigos correlativos por tipo.
--     Ej: BOM-0001, ELE-0002, HVAC-0003
-- ────────────────────────────────────────────────────────────
CREATE TABLE contadores_codigo (
  id          uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  empresa_id  uuid NOT NULL REFERENCES empresas(id) ON DELETE CASCADE,
  prefijo     text NOT NULL,                   -- 'BOM', 'ELE', 'OT', etc.
  ultimo_num  int  NOT NULL DEFAULT 0,
  UNIQUE (empresa_id, prefijo)
);

CREATE INDEX idx_contadores_empresa ON contadores_codigo(empresa_id);


-- ────────────────────────────────────────────────────────────
-- 12. NOTIFICACIONES
--     Alertas en app para cada usuario.
-- ────────────────────────────────────────────────────────────
CREATE TYPE tipo_notificacion AS ENUM (
  'ot_asignada', 'ot_vencida', 'mantenimiento_proximo',
  'plan_creado', 'activo_critico', 'sistema'
);

CREATE TABLE notificaciones (
  id          uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  empresa_id  uuid NOT NULL REFERENCES empresas(id)  ON DELETE CASCADE,
  usuario_id  uuid NOT NULL REFERENCES perfiles(id)  ON DELETE CASCADE,
  tipo        tipo_notificacion NOT NULL,
  titulo      text NOT NULL,
  mensaje     text,
  leida       boolean NOT NULL DEFAULT false,
  url_destino text,                            -- ruta interna a la que lleva el clic
  created_at  timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_notif_usuario  ON notificaciones(usuario_id);
CREATE INDEX idx_notif_leida    ON notificaciones(leida) WHERE leida = false;


-- ────────────────────────────────────────────────────────────
-- 13. DOCUMENTOS DEL ACTIVO
--     Archivos adjuntos a la hoja de vida.
-- ────────────────────────────────────────────────────────────
CREATE TABLE documentos_activo (
  id          uuid PRIMARY KEY DEFAULT uuid_generate_v4(),
  activo_id   uuid NOT NULL REFERENCES activos(id) ON DELETE CASCADE,
  empresa_id  uuid NOT NULL REFERENCES empresas(id) ON DELETE CASCADE,
  nombre      text NOT NULL,
  descripcion text,
  url         text NOT NULL,
  tipo_mime   text,
  tamano_kb   int,
  subido_por  uuid REFERENCES perfiles(id) ON DELETE SET NULL,
  created_at  timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX idx_docs_activo ON documentos_activo(activo_id);


-- ────────────────────────────────────────────────────────────
-- 14. AUDITORÍA DE CAMBIOS
--     Registra quién cambió qué campo y cuándo en las tablas
--     críticas. Solo admins pueden consultar los registros.
-- ────────────────────────────────────────────────────────────
CREATE TABLE auditoria_cambios (
  id                  uuid        DEFAULT gen_random_uuid() PRIMARY KEY,
  tabla               text        NOT NULL,
  operacion           text        NOT NULL CHECK (operacion IN ('INSERT','UPDATE','DELETE')),
  registro_id         uuid,
  usuario_id          uuid,
  empresa_id          uuid,
  datos_antes         jsonb,
  datos_despues       jsonb,
  campos_modificados  text[],
  created_at          timestamptz DEFAULT now()
);

CREATE INDEX idx_audit_empresa_created ON auditoria_cambios(empresa_id, created_at DESC);
CREATE INDEX idx_audit_tabla           ON auditoria_cambios(tabla);
CREATE INDEX idx_audit_usuario         ON auditoria_cambios(usuario_id);
CREATE INDEX idx_audit_registro        ON auditoria_cambios(registro_id);


-- NOTA: repuestos_utilizados excluido del MVP — se incorporará en versión futura.


-- ════════════════════════════════════════════════════════════
--  VISTAS CALCULADAS
-- ════════════════════════════════════════════════════════════

-- ────────────────────────────────────────────────────────────
-- V1. CUMPLIMIENTO POR SEDE Y AÑO
--
--  Lógica:
--  - Para cada activo con activo_en_plan = true y estado = 'Activo'
--  - Se calculan las mantenciones ESPERADAS desde el 1 de enero
--    hasta HOY según su frecuencia
--  - Se cuentan las mantenciones REALIZADAS en ese período (incluyendo tardías)
--  - % = SUM(realizadas) / SUM(esperadas) * 100
--
--  Fórmula esperadas hasta hoy:
--    FLOOR( dias_transcurridos_anio / dias_intervalo )
--    donde dias_transcurridos = DATE(now()) - DATE(año-01-01) + 1
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE VIEW v_cumplimiento_sede AS
WITH anio_actual AS (
  SELECT EXTRACT(YEAR FROM CURRENT_DATE)::int AS anio,
         DATE_TRUNC('year', CURRENT_DATE)::date AS inicio_anio
),
activos_activos AS (
  SELECT
    a.id              AS activo_id,
    a.empresa_id,
    a.sede_id,
    a.nombre          AS activo_nombre,
    a.criticidad,
    f.dias_intervalo,
    -- Mantenciones esperadas desde que el activo existe dentro del año (no desde el 1 de enero siempre)
    -- Si el activo se creó antes del año actual, se usa el 1 de enero como inicio.
    -- Si se creó durante el año, se usa su fecha de creación.
    GREATEST(1, FLOOR(
      GREATEST(0, CURRENT_DATE - GREATEST(aa.inicio_anio, a.created_at::date))::numeric
      / f.dias_intervalo
    ))::int AS esperadas_ytd
  FROM activos a
  JOIN frecuencias f     ON f.id = a.frecuencia_id
  CROSS JOIN anio_actual aa
  WHERE a.activo_en_plan = true
    AND a.estado         = 'Activo'
),
realizadas AS (
  SELECT
    rm.activo_id,
    aa.anio,
    COUNT(*) AS total_realizadas
  FROM registros_mantenimiento rm
  CROSS JOIN anio_actual aa
  WHERE EXTRACT(YEAR FROM rm.fecha_realizado) = aa.anio
    AND rm.tipo = 'Preventivo'
  GROUP BY rm.activo_id, aa.anio
)
SELECT
  ac.empresa_id,
  ac.sede_id,
  s.nombre                                    AS sede_nombre,
  COUNT(DISTINCT ac.activo_id)                AS total_activos,
  SUM(ac.esperadas_ytd)                       AS total_esperadas,
  SUM(COALESCE(r.total_realizadas, 0))        AS total_realizadas,
  CASE
    WHEN SUM(ac.esperadas_ytd) = 0 THEN 100
    ELSE ROUND(
      SUM(COALESCE(r.total_realizadas, 0))::numeric
      / SUM(ac.esperadas_ytd) * 100, 1
    )
  END                                         AS pct_cumplimiento,
  -- Activos atrasados: tienen al menos 1 mantención esperada no realizada
  COUNT(DISTINCT CASE
    WHEN COALESCE(r.total_realizadas, 0) < ac.esperadas_ytd THEN ac.activo_id
  END)                                        AS activos_atrasados,
  -- Activos al día
  COUNT(DISTINCT CASE
    WHEN COALESCE(r.total_realizadas, 0) >= ac.esperadas_ytd THEN ac.activo_id
  END)                                        AS activos_al_dia
FROM activos_activos ac
LEFT JOIN realizadas r   ON r.activo_id = ac.activo_id
JOIN sedes s             ON s.id = ac.sede_id
GROUP BY ac.empresa_id, ac.sede_id, s.nombre;


-- ────────────────────────────────────────────────────────────
-- V2. ESTADO DE ACTIVOS (para dashboard y hoja de vida)
--     Último mantenimiento, próximo vencimiento, días de atraso.
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE VIEW v_estado_activos AS
WITH ultimo_mant AS (
  SELECT DISTINCT ON (activo_id)
    activo_id,
    fecha_realizado   AS ultimo_mantenimiento,
    tecnico_id        AS ultimo_tecnico_id,
    tipo              AS ultimo_tipo
  FROM registros_mantenimiento
  ORDER BY activo_id, fecha_realizado DESC
)
SELECT
  a.id,
  a.empresa_id,
  a.sede_id,
  a.codigo,
  a.nombre,
  a.area,
  a.marca,
  a.modelo,
  a.criticidad,
  a.estado,
  a.frecuencia_id,
  f.nombre              AS frecuencia_nombre,
  f.dias_intervalo,
  ta.nombre             AS tipo_activo_nombre,
  um.ultimo_mantenimiento,
  um.ultimo_tecnico_id,
  um.ultimo_tipo,
  -- Próxima mantención esperada
  CASE
    WHEN um.ultimo_mantenimiento IS NULL THEN
      DATE_TRUNC('year', CURRENT_DATE)::date  -- si nunca se hizo, era desde el 1 de enero
    ELSE
      um.ultimo_mantenimiento + f.dias_intervalo
  END                   AS proxima_mantencion,
  -- Días de atraso (negativo = días restantes, positivo = días vencido)
  CASE
    WHEN um.ultimo_mantenimiento IS NULL THEN
      (CURRENT_DATE - DATE_TRUNC('year', CURRENT_DATE)::date)
    ELSE
      (CURRENT_DATE - (um.ultimo_mantenimiento + f.dias_intervalo))
  END                   AS dias_diferencia,
  -- ¿Está atrasado?
  CASE
    WHEN um.ultimo_mantenimiento IS NULL AND
         CURRENT_DATE > DATE_TRUNC('year', CURRENT_DATE)::date + f.dias_intervalo
    THEN true
    WHEN um.ultimo_mantenimiento IS NOT NULL AND
         CURRENT_DATE > um.ultimo_mantenimiento + f.dias_intervalo
    THEN true
    ELSE false
  END                   AS esta_atrasado
FROM activos a
JOIN frecuencias f           ON f.id  = a.frecuencia_id
LEFT JOIN tipos_activo ta    ON ta.id = a.tipo_activo_id
LEFT JOIN ultimo_mant um     ON um.activo_id = a.id;


-- ────────────────────────────────────────────────────────────
-- V3. MTTR POR SEDE (Mean Time To Repair)
--     Solo mantenimientos correctivos con duración registrada.
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE VIEW v_mttr_sede AS
SELECT
  rm.empresa_id,
  rm.sede_id,
  s.nombre                    AS sede_nombre,
  COUNT(*)                    AS total_correctivos,
  ROUND(AVG(rm.duracion_hrs), 2) AS mttr_horas
FROM registros_mantenimiento rm
JOIN sedes s ON s.id = rm.sede_id
WHERE rm.tipo = 'Correctivo'
  AND rm.duracion_hrs IS NOT NULL
GROUP BY rm.empresa_id, rm.sede_id, s.nombre;


-- ────────────────────────────────────────────────────────────
-- V4. RANKING DE SEDES (para dashboard Admin)
--     Une cumplimiento + MTTR + operatividad.
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE VIEW v_ranking_sedes AS
SELECT
  cs.empresa_id,
  cs.sede_id,
  cs.sede_nombre,
  cs.total_activos,                                      -- activos con activo_en_plan = true
  cs.total_esperadas,
  cs.total_realizadas,
  cs.pct_cumplimiento,
  cs.activos_atrasados,
  cs.activos_al_dia,
  COUNT(a.id)               AS total_activos_sede,       -- todos los activos de la sede
  -- Operatividad: activos en estado 'Activo' / total activos de la sede
  ROUND(
    COUNT(CASE WHEN a.estado = 'Activo' THEN 1 END)::numeric
    / NULLIF(COUNT(a.id), 0) * 100, 1
  )                           AS pct_operatividad,
  mt.mttr_horas,
  -- Rank ordenado por cumplimiento
  RANK() OVER (
    PARTITION BY cs.empresa_id
    ORDER BY cs.pct_cumplimiento DESC
  )                           AS ranking
FROM v_cumplimiento_sede cs
LEFT JOIN activos a    ON a.sede_id = cs.sede_id
LEFT JOIN v_mttr_sede mt ON mt.sede_id = cs.sede_id
GROUP BY
  cs.empresa_id, cs.sede_id, cs.sede_nombre,
  cs.total_activos, cs.total_esperadas, cs.total_realizadas,
  cs.pct_cumplimiento, cs.activos_atrasados, cs.activos_al_dia,
  mt.mttr_horas;


-- ════════════════════════════════════════════════════════════
--  FUNCIONES Y TRIGGERS
-- ════════════════════════════════════════════════════════════

-- ────────────────────────────────────────────────────────────
-- F1. Generar código correlativo
--     Uso: SELECT generar_codigo('empresa-uuid', 'BOM');
--     → 'BOM-0001', 'BOM-0002', etc.
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION generar_codigo(p_empresa_id uuid, p_prefijo text)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_num int;
BEGIN
  INSERT INTO contadores_codigo (empresa_id, prefijo, ultimo_num)
  VALUES (p_empresa_id, p_prefijo, 1)
  ON CONFLICT (empresa_id, prefijo)
  DO UPDATE SET ultimo_num = contadores_codigo.ultimo_num + 1
  RETURNING ultimo_num INTO v_num;

  RETURN p_prefijo || '-' || LPAD(v_num::text, 4, '0');
END;
$$;

GRANT EXECUTE ON FUNCTION generar_codigo TO authenticated;


-- ────────────────────────────────────────────────────────────
-- F2. Generar OTs automáticas desde planes
--     Se ejecuta diariamente a las 06:00 UTC vía pg_cron.
--     Crea una OT para cada plan activo cuya proxima_ejecucion = hoy.
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION generar_ots_automaticas()
RETURNS void
LANGUAGE plpgsql
AS $$
DECLARE
  v_plan     planes%ROWTYPE;
  v_activo   activos%ROWTYPE;
  v_sede_id  uuid;
  v_sedes    uuid[];
  v_numero   text;
  v_ot_count int;
BEGIN
  FOR v_plan IN
    SELECT * FROM planes
    WHERE activo = true
      AND proxima_ejecucion <= CURRENT_DATE
  LOOP
    v_ot_count := 0;

    -- Usar sede_ids si está poblado; si no, caer a sede_id (compatibilidad)
    v_sedes := CASE
      WHEN array_length(v_plan.sede_ids, 1) > 0 THEN v_plan.sede_ids
      WHEN v_plan.sede_id IS NOT NULL            THEN ARRAY[v_plan.sede_id]
      ELSE '{}'::uuid[]
    END;

    FOREACH v_sede_id IN ARRAY v_sedes LOOP

      -- Una OT por cada activo del tipo asignado al plan en esa sede.
      -- Si tipo_activo_id es NULL en el plan, aplica a todos los activos de la sede.
      FOR v_activo IN
        SELECT a.*
        FROM activos a
        WHERE a.sede_id        = v_sede_id
          AND (v_plan.tipo_activo_id IS NULL OR a.tipo_activo_id = v_plan.tipo_activo_id)
          AND a.activo_en_plan = true
          AND a.estado         = 'Activo'
      LOOP
        v_numero := generar_codigo(v_plan.empresa_id, 'OT');

        INSERT INTO ordenes_trabajo (
          empresa_id, sede_id, activo_id, activo_ids,
          plan_id, tecnico_id, creado_por,
          numero, tipo, prioridad, estado,
          titulo, descripcion, checklist_snapshot,
          fecha_programada, fecha_vencimiento,
          periodo_anio, periodo_mes
        )
        SELECT
          v_plan.empresa_id,
          v_sede_id,
          v_activo.id,
          ARRAY[v_activo.id],
          v_plan.id,
          v_plan.responsable_id,
          v_plan.responsable_id,
          v_numero,
          'Preventiva'::tipo_ot,
          CASE v_activo.criticidad
            WHEN 'Alta' THEN 'Alta'::prioridad_ot
            WHEN 'Baja' THEN 'Baja'::prioridad_ot
            ELSE        'Media'::prioridad_ot
          END,
          'Pendiente'::estado_ot,
          'Mantención ' || v_plan.nombre || ' — ' || v_activo.nombre,
          v_plan.descripcion,
          v_plan.checklist,
          v_plan.proxima_ejecucion,
          v_plan.proxima_ejecucion + f.dias_intervalo,
          EXTRACT(YEAR  FROM v_plan.proxima_ejecucion)::int,
          EXTRACT(MONTH FROM v_plan.proxima_ejecucion)::int
        FROM frecuencias f
        WHERE f.id = v_plan.frecuencia_id;

        v_ot_count := v_ot_count + 1;

      END LOOP;
    END LOOP;

    -- Notificar al responsable del plan si se generaron OTs
    IF v_plan.responsable_id IS NOT NULL AND v_ot_count > 0 THEN
      INSERT INTO notificaciones (empresa_id, usuario_id, tipo, titulo, mensaje, url_destino)
      VALUES (
        v_plan.empresa_id,
        v_plan.responsable_id,
        'plan_creado',
        'Órdenes generadas: ' || v_plan.nombre,
        v_ot_count || ' orden(es) de trabajo creada(s) para el período',
        'ordenes.html'
      );
    END IF;

    -- Avanzar próxima ejecución (una sola vez por plan)
    UPDATE planes
    SET
      ultima_ejecucion  = proxima_ejecucion,
      proxima_ejecucion = proxima_ejecucion + (
        SELECT dias_intervalo FROM frecuencias WHERE id = v_plan.frecuencia_id
      ),
      updated_at = now()
    WHERE id = v_plan.id;

  END LOOP;
END;
$$;


-- ────────────────────────────────────────────────────────────
-- F3. Al completar una OT → marcar si fue con retraso
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION marcar_retraso_ot()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  IF NEW.estado = 'Completada' AND OLD.estado <> 'Completada' THEN
    NEW.fecha_completada := now();
    IF CURRENT_DATE > NEW.fecha_vencimiento THEN
      NEW.completada_con_retraso := true;
      NEW.dias_retraso           := CURRENT_DATE - NEW.fecha_vencimiento;
    ELSE
      NEW.completada_con_retraso := false;
      NEW.dias_retraso           := 0;
    END IF;
  END IF;
  -- Si pasa a Vencida automáticamente
  IF NEW.estado = 'Vencida' AND OLD.estado NOT IN ('Completada', 'Cancelada') THEN
    NEW.dias_retraso := CURRENT_DATE - NEW.fecha_vencimiento;
  END IF;
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_marcar_retraso_ot
  BEFORE UPDATE ON ordenes_trabajo
  FOR EACH ROW EXECUTE FUNCTION marcar_retraso_ot();


-- ────────────────────────────────────────────────────────────
-- F4. Al insertar un registro de mantenimiento →
--     actualiza el updated_at del activo y copia datos de retraso
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION post_registro_mantenimiento()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  -- Actualizar updated_at del activo
  UPDATE activos SET updated_at = now() WHERE id = NEW.activo_id;

  -- Si viene de una OT, calcular retraso en base a la fecha de vencimiento real
  IF NEW.orden_trabajo_id IS NOT NULL THEN
    SELECT
      (CURRENT_DATE > ot.fecha_vencimiento),
      GREATEST(0, CURRENT_DATE - ot.fecha_vencimiento)
    INTO NEW.realizado_con_retraso, NEW.dias_retraso
    FROM ordenes_trabajo ot
    WHERE ot.id = NEW.orden_trabajo_id;
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_post_registro_mant
  BEFORE INSERT ON registros_mantenimiento
  FOR EACH ROW EXECUTE FUNCTION post_registro_mantenimiento();


-- ────────────────────────────────────────────────────────────
-- F5. Actualizar OTs vencidas (se llama también desde el frontend)
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION actualizar_ots_vencidas()
RETURNS int
LANGUAGE plpgsql
AS $$
DECLARE
  v_count int := 0;
  v_ot    ordenes_trabajo%ROWTYPE;
BEGIN
  FOR v_ot IN
    UPDATE ordenes_trabajo
    SET estado     = 'Vencida',
        updated_at = now()
    WHERE estado         IN ('Pendiente', 'En curso')
      AND fecha_vencimiento < CURRENT_DATE
    RETURNING *
  LOOP
    v_count := v_count + 1;

    -- Notificar al técnico asignado (si existe)
    IF v_ot.tecnico_id IS NOT NULL THEN
      INSERT INTO notificaciones (empresa_id, usuario_id, tipo, titulo, mensaje, url_destino)
      VALUES (
        v_ot.empresa_id,
        v_ot.tecnico_id,
        'ot_vencida',
        'OT vencida: ' || v_ot.numero,
        v_ot.titulo,
        'ordenes.html'
      );
    END IF;
  END LOOP;

  RETURN v_count;
END;
$$;


-- ────────────────────────────────────────────────────────────
-- F6. Trigger updated_at genérico
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION set_updated_at()
RETURNS trigger LANGUAGE plpgsql AS $$
BEGIN NEW.updated_at := now(); RETURN NEW; END; $$;

CREATE TRIGGER trg_activos_updated_at
  BEFORE UPDATE ON activos
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER trg_planes_updated_at
  BEFORE UPDATE ON planes
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();

CREATE TRIGGER trg_perfiles_updated_at
  BEFORE UPDATE ON perfiles
  FOR EACH ROW EXECUTE FUNCTION set_updated_at();


-- ────────────────────────────────────────────────────────────
-- F7. Notificar al técnico cuando se le asigna una OT
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION notif_ot_asignada()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
BEGIN
  -- Solo si cambió el técnico asignado y la OT no está cancelada ni completada
  IF NEW.tecnico_id IS NOT NULL
    AND (TG_OP = 'INSERT' OR OLD.tecnico_id IS DISTINCT FROM NEW.tecnico_id)
    AND NEW.estado NOT IN ('Cancelada', 'Completada')
  THEN
    INSERT INTO notificaciones (empresa_id, usuario_id, tipo, titulo, mensaje, url_destino)
    VALUES (
      NEW.empresa_id,
      NEW.tecnico_id,
      'ot_asignada',
      'OT asignada: ' || NEW.numero,
      NEW.titulo,
      'ordenes.html'
    );
  END IF;
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_notif_ot_asignada
  AFTER INSERT OR UPDATE OF tecnico_id ON ordenes_trabajo
  FOR EACH ROW EXECUTE FUNCTION notif_ot_asignada();


-- ────────────────────────────────────────────────────────────
-- F8. Auditoría genérica — SECURITY DEFINER para saltarse RLS al insertar
-- ────────────────────────────────────────────────────────────
CREATE OR REPLACE FUNCTION fn_audit_trigger()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_antes   jsonb;
  v_despues jsonb;
  v_campos  text[];
BEGIN
  v_antes   := CASE TG_OP WHEN 'INSERT' THEN NULL ELSE to_jsonb(OLD) END;
  v_despues := CASE TG_OP WHEN 'DELETE' THEN NULL ELSE to_jsonb(NEW) END;

  IF TG_OP = 'UPDATE' THEN
    SELECT array_agg(j.key ORDER BY j.key)
    INTO v_campos
    FROM jsonb_each(v_antes) j
    WHERE v_antes->j.key IS DISTINCT FROM v_despues->j.key;
  END IF;

  INSERT INTO auditoria_cambios (
    tabla, operacion, registro_id, usuario_id, empresa_id,
    datos_antes, datos_despues, campos_modificados
  ) VALUES (
    TG_TABLE_NAME,
    TG_OP,
    COALESCE(v_despues->>'id', v_antes->>'id')::uuid,
    auth.uid(),
    COALESCE(v_despues->>'empresa_id', v_antes->>'empresa_id')::uuid,
    v_antes,
    v_despues,
    v_campos
  );

  RETURN COALESCE(NEW, OLD);
END;
$$;

-- Triggers en tablas críticas
CREATE TRIGGER trg_audit_ordenes_trabajo
  AFTER INSERT OR UPDATE OR DELETE ON ordenes_trabajo
  FOR EACH ROW EXECUTE FUNCTION fn_audit_trigger();

CREATE TRIGGER trg_audit_activos
  AFTER INSERT OR UPDATE OR DELETE ON activos
  FOR EACH ROW EXECUTE FUNCTION fn_audit_trigger();

CREATE TRIGGER trg_audit_planes
  AFTER INSERT OR UPDATE OR DELETE ON planes
  FOR EACH ROW EXECUTE FUNCTION fn_audit_trigger();

-- perfiles: solo UPDATE (rol, activo, sede) — INSERT lo maneja la Edge Function
CREATE TRIGGER trg_audit_perfiles
  AFTER UPDATE ON perfiles
  FOR EACH ROW EXECUTE FUNCTION fn_audit_trigger();

-- registros_mantenimiento: solo INSERT/DELETE (son inmutables; no se editan campos históricos salvo corrección manual)
CREATE TRIGGER trg_audit_registros_mantenimiento
  AFTER INSERT OR DELETE ON registros_mantenimiento
  FOR EACH ROW EXECUTE FUNCTION fn_audit_trigger();


-- ════════════════════════════════════════════════════════════
--  PROGRAMACIÓN DIARIA con pg_cron
-- ════════════════════════════════════════════════════════════
-- Ejecutar cada día a las 06:00 UTC (03:00 Santiago)
SELECT cron.schedule(
  'generar-ots-diarias',
  '0 6 * * *',
  $$ SELECT generar_ots_automaticas(); $$
);

SELECT cron.schedule(
  'actualizar-ots-vencidas',
  '0 6 * * *',
  $$ SELECT actualizar_ots_vencidas(); $$
);


-- ════════════════════════════════════════════════════════════
--  ROW LEVEL SECURITY (RLS)
--
--  Helpers: mi_empresa_id(), mi_sede_id(), mi_rol() — leen el
--  perfil del usuario autenticado (auth.uid()) una sola vez.
--
--  Reglas generales:
--  - ADMIN ve y administra todo dentro de su empresa.
--  - SUPERVISOR ve/administra solo su sede.
--  - TÉCNICO ve solo sus propias OTs + activos de su sede.
-- ════════════════════════════════════════════════════════════

CREATE OR REPLACE FUNCTION mi_empresa_id()
RETURNS uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT empresa_id FROM perfiles WHERE id = auth.uid()
$$;

CREATE OR REPLACE FUNCTION mi_sede_id()
RETURNS uuid LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT sede_id FROM perfiles WHERE id = auth.uid()
$$;

CREATE OR REPLACE FUNCTION mi_rol()
RETURNS rol_usuario LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT rol FROM perfiles WHERE id = auth.uid()
$$;

-- ── EMPRESAS ──────────────────────────────────────────────────
ALTER TABLE empresas ENABLE ROW LEVEL SECURITY;

CREATE POLICY empresas_select ON empresas FOR SELECT USING (
  id = mi_empresa_id()
);

CREATE POLICY empresas_update ON empresas FOR UPDATE
USING (id = mi_empresa_id() AND mi_rol() = 'admin')
WITH CHECK (id = mi_empresa_id() AND mi_rol() = 'admin');

-- ── SEDES ─────────────────────────────────────────────────────
ALTER TABLE sedes ENABLE ROW LEVEL SECURITY;

CREATE POLICY sedes_select ON sedes FOR SELECT USING (
  empresa_id = mi_empresa_id()
);

CREATE POLICY sedes_insert ON sedes FOR INSERT WITH CHECK (
  empresa_id = mi_empresa_id() AND mi_rol() = 'admin'
);

CREATE POLICY sedes_update ON sedes FOR UPDATE
USING (empresa_id = mi_empresa_id() AND mi_rol() = 'admin')
WITH CHECK (empresa_id = mi_empresa_id() AND mi_rol() = 'admin');

-- ── PERFILES ──────────────────────────────────────────────────
ALTER TABLE perfiles ENABLE ROW LEVEL SECURITY;

CREATE POLICY perfiles_select ON perfiles FOR SELECT USING (
  empresa_id = mi_empresa_id()
);

CREATE POLICY perfiles_insert ON perfiles FOR INSERT WITH CHECK (
  mi_rol() = 'admin'
);

CREATE POLICY perfiles_update ON perfiles FOR UPDATE
USING (id = auth.uid() OR mi_rol() = 'admin')
WITH CHECK (
  -- Solo admin puede cambiar el rol de cualquier perfil
  (rol = (SELECT rol FROM perfiles WHERE id = auth.uid()) OR mi_rol() = 'admin')
  AND (id = auth.uid() OR mi_rol() = 'admin')
);

-- ── TIPOS DE ACTIVO ───────────────────────────────────────────
ALTER TABLE tipos_activo ENABLE ROW LEVEL SECURITY;

CREATE POLICY tipos_select ON tipos_activo FOR SELECT USING (
  empresa_id = mi_empresa_id()
);

CREATE POLICY tipos_insert ON tipos_activo FOR INSERT WITH CHECK (
  empresa_id = mi_empresa_id() AND mi_rol() = 'admin'
);

-- ── ACTIVOS ───────────────────────────────────────────────────
ALTER TABLE activos ENABLE ROW LEVEL SECURITY;

CREATE POLICY activos_select ON activos FOR SELECT USING (
  empresa_id = mi_empresa_id()
  AND (
    mi_rol() = 'admin'
    OR sede_id = mi_sede_id()
  )
);

CREATE POLICY activos_insert ON activos FOR INSERT WITH CHECK (
  empresa_id = mi_empresa_id()
  AND (
    mi_rol() IN ('admin', 'supervisor')
    AND (mi_rol() = 'admin' OR sede_id = mi_sede_id())
  )
);

CREATE POLICY activos_update ON activos FOR UPDATE
USING (
  empresa_id = mi_empresa_id()
  AND (mi_rol() = 'admin' OR sede_id = mi_sede_id())
)
WITH CHECK (
  empresa_id = mi_empresa_id()
  AND (mi_rol() = 'admin' OR sede_id = mi_sede_id())
);

CREATE POLICY activos_delete ON activos FOR DELETE USING (
  empresa_id = mi_empresa_id() AND mi_rol() = 'admin'
);

-- ── PLANES ────────────────────────────────────────────────────
ALTER TABLE planes ENABLE ROW LEVEL SECURITY;

CREATE POLICY planes_select ON planes FOR SELECT USING (
  empresa_id = mi_empresa_id()
  AND (
    mi_rol() = 'admin'
    OR mi_sede_id() = ANY(sede_ids)
    OR (array_length(sede_ids, 1) IS NULL AND sede_id = mi_sede_id())  -- fallback planes sin sede_ids
  )
);

CREATE POLICY planes_insert ON planes FOR INSERT WITH CHECK (
  empresa_id = mi_empresa_id()
  AND mi_rol() IN ('admin', 'supervisor')
);

-- Supervisor puede actualizar planes de su empresa, pero solo
-- admin puede cambiar es_permanente (spec: "Solo Admin puede hacerlo")
CREATE POLICY planes_update ON planes FOR UPDATE
USING (
  empresa_id = mi_empresa_id()
)
WITH CHECK (
  empresa_id = mi_empresa_id()
  AND (
    es_permanente = (SELECT es_permanente FROM planes WHERE id = planes.id)
    OR mi_rol() = 'admin'
  )
);

-- Admin borra cualquier plan; supervisor solo los que él mismo creó
CREATE POLICY planes_delete ON planes FOR DELETE USING (
  empresa_id = mi_empresa_id()
  AND (
    mi_rol() = 'admin'
    OR (mi_rol() = 'supervisor' AND creado_por = auth.uid())
  )
);

-- ── ÓRDENES DE TRABAJO ────────────────────────────────────────
ALTER TABLE ordenes_trabajo ENABLE ROW LEVEL SECURITY;

CREATE POLICY ot_select ON ordenes_trabajo FOR SELECT USING (
  empresa_id = mi_empresa_id()
  AND (
    mi_rol() = 'admin'
    OR sede_id = mi_sede_id()
    OR tecnico_id = auth.uid()
  )
);

CREATE POLICY ot_insert ON ordenes_trabajo FOR INSERT WITH CHECK (
  empresa_id = mi_empresa_id()
  AND mi_rol() IN ('admin', 'supervisor')
);

CREATE POLICY ot_update ON ordenes_trabajo FOR UPDATE USING (
  empresa_id = mi_empresa_id()
  AND (
    mi_rol() = 'admin'
    OR (mi_rol() = 'supervisor' AND sede_id = mi_sede_id())
    OR tecnico_id = auth.uid()
  )
);

-- ── INFORMES GRUPO ────────────────────────────────────────────
ALTER TABLE informes_grupo ENABLE ROW LEVEL SECURITY;

CREATE POLICY informes_grupo_select ON informes_grupo FOR SELECT USING (
  empresa_id = mi_empresa_id()
  AND (mi_rol() IN ('admin', 'supervisor') OR sede_id = mi_sede_id())
);

CREATE POLICY informes_grupo_insert ON informes_grupo FOR INSERT WITH CHECK (
  empresa_id = mi_empresa_id()
);

-- ── REGISTROS DE MANTENIMIENTO ────────────────────────────────
ALTER TABLE registros_mantenimiento ENABLE ROW LEVEL SECURITY;

CREATE POLICY rm_select ON registros_mantenimiento FOR SELECT USING (
  empresa_id = mi_empresa_id()
  AND (
    mi_rol() IN ('admin', 'supervisor')
    OR sede_id = mi_sede_id()
  )
);

CREATE POLICY rm_insert ON registros_mantenimiento FOR INSERT WITH CHECK (
  empresa_id = mi_empresa_id()
  AND (
    mi_rol() IN ('admin', 'supervisor')
    OR tecnico_id = auth.uid()
  )
);

CREATE POLICY rm_update ON registros_mantenimiento FOR UPDATE USING (
  empresa_id = mi_empresa_id()
  AND (
    mi_rol() IN ('admin', 'supervisor')
    OR tecnico_id = auth.uid()
  )
);

CREATE POLICY rm_delete ON registros_mantenimiento FOR DELETE USING (
  empresa_id = mi_empresa_id()
  AND (
    mi_rol() IN ('admin', 'supervisor')
    OR tecnico_id = auth.uid()
  )
);

-- ── CONTADORES DE CÓDIGO (solo admin y service role) ──────────
ALTER TABLE contadores_codigo ENABLE ROW LEVEL SECURITY;

CREATE POLICY contadores_all ON contadores_codigo FOR ALL USING (
  empresa_id = mi_empresa_id() AND mi_rol() = 'admin'
);

-- ── NOTIFICACIONES (cada usuario solo ve las suyas) ───────────
ALTER TABLE notificaciones ENABLE ROW LEVEL SECURITY;

CREATE POLICY notif_select ON notificaciones FOR SELECT USING (
  usuario_id = auth.uid()
);

CREATE POLICY notif_update ON notificaciones FOR UPDATE USING (
  usuario_id = auth.uid()
);

CREATE POLICY notif_delete ON notificaciones FOR DELETE USING (
  usuario_id = auth.uid()
);

-- ── DOCUMENTOS DEL ACTIVO ──────────────────────────────────────
ALTER TABLE documentos_activo ENABLE ROW LEVEL SECURITY;

CREATE POLICY docs_select ON documentos_activo FOR SELECT USING (
  empresa_id = mi_empresa_id()
);

CREATE POLICY docs_insert ON documentos_activo FOR INSERT WITH CHECK (
  empresa_id = mi_empresa_id()
  AND mi_rol() IN ('admin', 'supervisor')
);

-- ── AUDITORÍA DE CAMBIOS (solo lectura, solo admin) ───────────
ALTER TABLE auditoria_cambios ENABLE ROW LEVEL SECURITY;

CREATE POLICY audit_select_admin ON auditoria_cambios FOR SELECT USING (
  empresa_id = mi_empresa_id() AND mi_rol() = 'admin'
);


-- ════════════════════════════════════════════════════════════
--  STORAGE — Buckets y políticas
-- ════════════════════════════════════════════════════════════

-- "revisiones": fotos/adjuntos de mantenimientos (privado)
INSERT INTO storage.buckets (id, name, public)
VALUES ('revisiones', 'revisiones', false)
ON CONFLICT (id) DO UPDATE SET public = false;

CREATE POLICY revisiones_upload ON storage.objects
FOR INSERT TO authenticated
WITH CHECK (bucket_id = 'revisiones');

CREATE POLICY revisiones_select ON storage.objects
FOR SELECT TO authenticated
USING (bucket_id = 'revisiones');

-- "logos": logo de empresa (público, se sirve con getPublicUrl)
INSERT INTO storage.buckets (id, name, public)
VALUES ('logos', 'logos', true)
ON CONFLICT (id) DO UPDATE SET public = true;

CREATE POLICY logos_upload ON storage.objects
FOR INSERT TO authenticated
WITH CHECK (bucket_id = 'logos' AND mi_rol() = 'admin');

CREATE POLICY logos_update ON storage.objects
FOR UPDATE TO authenticated
USING (bucket_id = 'logos' AND mi_rol() = 'admin');
