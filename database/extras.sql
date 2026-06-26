-- ============================================================
--  MAINTEN CMMS — SQL Extra
--  Consultas adicionales a la base inicial del proyecto.
--  Ejecutar en orden de arriba hacia abajo.
-- ============================================================


-- ════════════════════════════════════════════════════════════
--  1. STORAGE — Bucket para fotos y archivos de revisiones
-- ════════════════════════════════════════════════════════════

INSERT INTO storage.buckets (id, name, public)
VALUES ('revisiones', 'revisiones', false)
ON CONFLICT (id) DO UPDATE SET public = false;

CREATE POLICY "revisiones_upload" ON storage.objects
FOR INSERT TO authenticated
WITH CHECK (bucket_id = 'revisiones');

CREATE POLICY "revisiones_select" ON storage.objects
FOR SELECT TO authenticated
USING (bucket_id = 'revisiones');


-- ════════════════════════════════════════════════════════════
--  2. TABLA planes — Nuevas columnas
-- ════════════════════════════════════════════════════════════

-- sede_id pasa a ser nullable: el campo canónico es ahora sede_ids
ALTER TABLE planes ALTER COLUMN sede_id DROP NOT NULL;

-- Multi-sede: permite asignar el plan a varios centros
ALTER TABLE planes ADD COLUMN IF NOT EXISTS sede_ids uuid[] NOT NULL DEFAULT '{}';

-- Tracking de creador: para controlar quién puede eliminar el plan
ALTER TABLE planes ADD COLUMN IF NOT EXISTS creado_por uuid REFERENCES perfiles(id) ON DELETE SET NULL;

-- Fix boolean: evita que es_permanente quede como NULL
ALTER TABLE planes ALTER COLUMN es_permanente SET DEFAULT false;
UPDATE planes SET es_permanente = false WHERE es_permanente IS NULL;

-- Migración: copiar sede_id existente al nuevo array sede_ids
UPDATE planes
SET sede_ids = ARRAY[sede_id]
WHERE sede_id IS NOT NULL
  AND (sede_ids IS NULL OR sede_ids = '{}');


-- ════════════════════════════════════════════════════════════
--  3. TABLA ordenes_trabajo — Vínculo con planes
-- ════════════════════════════════════════════════════════════

-- Permite saber qué OTs fueron generadas por un plan
ALTER TABLE ordenes_trabajo
ADD COLUMN IF NOT EXISTS plan_id uuid REFERENCES planes(id) ON DELETE SET NULL;


-- ════════════════════════════════════════════════════════════
--  4. PERMISOS — Función RPC generar_codigo
-- ════════════════════════════════════════════════════════════

GRANT EXECUTE ON FUNCTION generar_codigo TO authenticated;

-- Si la línea anterior no es suficiente, usar la firma explícita:
-- GRANT EXECUTE ON FUNCTION public.generar_codigo(uuid, text) TO authenticated;
-- GRANT EXECUTE ON FUNCTION public.generar_codigo(uuid, text) TO anon;


-- ════════════════════════════════════════════════════════════
--  5. RLS — Política UPDATE para tabla planes
-- ════════════════════════════════════════════════════════════

-- Eliminar políticas previas que puedan estar bloqueando campos
DROP POLICY IF EXISTS "planes_update" ON planes;
DROP POLICY IF EXISTS "update_planes" ON planes;
DROP POLICY IF EXISTS "planes_update_policy" ON planes;

-- Política: supervisor puede actualizar planes de su empresa, pero
-- solo admin puede cambiar es_permanente (spec: "Solo Admin puede hacerlo")
CREATE POLICY "planes_update_policy" ON planes
FOR UPDATE
TO authenticated
USING (
  empresa_id IN (
    SELECT empresa_id FROM perfiles WHERE id = auth.uid()
  )
)
WITH CHECK (
  empresa_id IN (
    SELECT empresa_id FROM perfiles WHERE id = auth.uid()
  )
  AND (
    -- Bloquear cambio de es_permanente a no-admins
    es_permanente = (SELECT es_permanente FROM planes WHERE id = planes.id)
    OR (SELECT rol FROM perfiles WHERE id = auth.uid()) = 'admin'
  )
);


-- ════════════════════════════════════════════════════════════
--  6. DIAGNÓSTICO — Solo lectura, no modifican datos
-- ════════════════════════════════════════════════════════════

-- Ver firma exacta de la función generar_codigo
-- SELECT pg_get_function_identity_arguments(oid), proname
-- FROM pg_proc
-- WHERE proname = 'generar_codigo';

-- Ver políticas RLS activas en una tabla
-- SELECT policyname, cmd, roles, qual, with_check
-- FROM pg_policies
-- WHERE tablename = 'planes'
-- ORDER BY cmd;

-- Verificar si RLS está activo en las tablas principales
-- SELECT tablename, rowsecurity
-- FROM pg_tables
-- WHERE tablename IN ('planes', 'ordenes_trabajo', 'registros_mantenimiento');

-- Buscar triggers que puedan interferir con updates
-- SELECT trigger_name, event_manipulation, action_statement
-- FROM information_schema.triggers
-- WHERE event_object_table = 'planes';

-- Verificar estado actual de los planes
-- SELECT id, nombre, es_permanente, sede_id, sede_ids, creado_por
-- FROM planes
-- ORDER BY created_at DESC
-- LIMIT 10;


-- ════════════════════════════════════════════════════════════
--  7. CAMPO debe_cambiar_password en perfiles  (fix B-02)
-- ════════════════════════════════════════════════════════════

ALTER TABLE perfiles
  ADD COLUMN IF NOT EXISTS debe_cambiar_password boolean NOT NULL DEFAULT false;


-- ════════════════════════════════════════════════════════════
--  8. NOTIFICACIONES — Triggers automáticos + política DELETE
-- ════════════════════════════════════════════════════════════

-- DELETE: cada usuario puede borrar sus propias notificaciones
CREATE POLICY notif_delete ON notificaciones FOR DELETE USING (
  usuario_id = auth.uid()
);

-- ── Trigger: notificar al técnico cuando se le asigna una OT ──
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


-- ════════════════════════════════════════════════════════════
--  9. AUDIT LOG — Tabla + trigger genérico  (fix D-07)
--     Registra quién cambió qué campo y cuándo en las tablas
--     críticas. Solo admins pueden consultar los registros.
-- ════════════════════════════════════════════════════════════

CREATE TABLE IF NOT EXISTS auditoria_cambios (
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

-- Función trigger genérica — SECURITY DEFINER para saltarse RLS al insertar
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

-- registros_mantenimiento: solo INSERT (los registros son inmutables por diseño)
CREATE TRIGGER trg_audit_registros_mantenimiento
  AFTER INSERT ON registros_mantenimiento
  FOR EACH ROW EXECUTE FUNCTION fn_audit_trigger();

-- Índices para consultas frecuentes del panel de auditoría
CREATE INDEX IF NOT EXISTS idx_audit_empresa_created ON auditoria_cambios(empresa_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_tabla           ON auditoria_cambios(tabla);
CREATE INDEX IF NOT EXISTS idx_audit_usuario         ON auditoria_cambios(usuario_id);
CREATE INDEX IF NOT EXISTS idx_audit_registro        ON auditoria_cambios(registro_id);

-- RLS: solo admins de la misma empresa pueden leer
ALTER TABLE auditoria_cambios ENABLE ROW LEVEL SECURITY;

CREATE POLICY "audit_select_admin" ON auditoria_cambios
  FOR SELECT TO authenticated
  USING (empresa_id = mi_empresa_id() AND mi_rol() = 'admin');


-- ════════════════════════════════════════════════════════════
--  10. TIPOS DE ACTIVO — Columna de especialidad (categoría)
--      Agrupa tipos en: Eléctrica, Sanitaria, Redes de Incendio,
--      Transporte Vertical, Climatización, Infraestructura.
--      El dashboard usa este campo para los gráficos por especialidad.
-- ════════════════════════════════════════════════════════════

ALTER TABLE tipos_activo
  ADD COLUMN IF NOT EXISTS categoria text;

-- Asignación de categorías basada en activos_test.sql
UPDATE tipos_activo SET categoria = 'Transporte Vertical'
  WHERE nombre IN ('Ascensor');

UPDATE tipos_activo SET categoria = 'Sanitario'
  WHERE nombre IN ('Bomba', 'Cisterna', 'Grupo de Presión', 'Caldera');

UPDATE tipos_activo SET categoria = 'Eléctrico'
  WHERE nombre IN ('Tablero Eléctrico', 'Generador', 'UPS', 'Transformador', 'Luminaria Emergencia');

UPDATE tipos_activo SET categoria = 'Climatización'
  WHERE nombre IN ('Aire Acondicionado', 'Compresor');

UPDATE tipos_activo SET categoria = 'Redes de Incendio'
  WHERE nombre IN ('Motobomba CI', 'Extintor');

UPDATE tipos_activo SET categoria = 'Infraestructura'
  WHERE nombre IN ('Portón Automático', 'Puerta Cortafuego', 'Sistema de Seguridad', 'Planta de Tratamiento', 'Sistema de Riego');


-- ════════════════════════════════════════════════════════════
--  11. TABLA empresas — Plan de suscripción
--      Starter (default): 8 usuarios, 150 activos, sin auto-planes
--      Professional: 25 usuarios, 500 activos, auto-planes, KPIs, PDF
--      Corporate: ilimitado, ranking multi-sede, reporting ejecutivo
-- ════════════════════════════════════════════════════════════

ALTER TABLE empresas
  ADD COLUMN IF NOT EXISTS plan text NOT NULL DEFAULT 'starter'
  CONSTRAINT empresas_plan_check CHECK (plan IN ('starter', 'professional', 'corporate'));


-- ════════════════════════════════════════════════════════════
--  12. RLS — Políticas faltantes en tabla empresas
--      La tabla tenía RLS habilitado pero sin policies,
--      lo que bloqueaba todo acceso a usuarios autenticados.
-- ════════════════════════════════════════════════════════════

-- Cada usuario puede leer solo su propia empresa
CREATE POLICY empresas_select ON empresas
  FOR SELECT TO authenticated
  USING (id = mi_empresa_id());

-- Solo admins pueden actualizar datos de su empresa (nombre, rut, logo)
CREATE POLICY empresas_update ON empresas
  FOR UPDATE TO authenticated
  USING (id = mi_empresa_id() AND mi_rol() = 'admin')
  WITH CHECK (id = mi_empresa_id() AND mi_rol() = 'admin');
