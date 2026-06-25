# MAINTEN — SQL Extra y Configuración Adicional

Consultas y configuraciones que se añadieron durante el desarrollo, adicionales a la base inicial del proyecto.

---

## 1. Storage — Bucket para fotos de revisiones

Crear desde **Supabase Dashboard → Storage → New bucket**:

| Campo | Valor |
|-------|-------|
| Name | `revisiones` |
| Public | `true` |

O via SQL:
```sql
INSERT INTO storage.buckets (id, name, public)
VALUES ('revisiones', 'revisiones', true)
ON CONFLICT (id) DO NOTHING;
```

Política de acceso al bucket:
```sql
CREATE POLICY "revisiones_upload" ON storage.objects
FOR INSERT TO authenticated
WITH CHECK (bucket_id = 'revisiones');

CREATE POLICY "revisiones_select" ON storage.objects
FOR SELECT TO authenticated
USING (bucket_id = 'revisiones');
```

---

## 2. Tabla `planes` — Nuevas columnas

### 2.1 Soporte multi-sede (`sede_ids`)
Permite asignar un plan a múltiples centros/sedes simultáneamente.
```sql
ALTER TABLE planes ADD COLUMN IF NOT EXISTS sede_ids uuid[] DEFAULT '{}';
```

### 2.2 Tracking de creador (`creado_por`)
Permite saber qué perfil creó el plan, para controlar permisos de eliminación.
```sql
ALTER TABLE planes ADD COLUMN IF NOT EXISTS creado_por uuid REFERENCES perfiles(id) ON DELETE SET NULL;
```

### 2.3 Migración de `sede_id` → `sede_ids`
Preserva los datos existentes al pasar de sede única a multi-sede.
```sql
UPDATE planes
SET sede_ids = ARRAY[sede_id]
WHERE sede_id IS NOT NULL
  AND (sede_ids IS NULL OR sede_ids = '{}');
```

### 2.4 Fix default de `es_permanente`
Asegura que el campo boolean tenga un valor por defecto y no quede NULL.
```sql
ALTER TABLE planes ALTER COLUMN es_permanente SET DEFAULT false;
UPDATE planes SET es_permanente = false WHERE es_permanente IS NULL;
```

---

## 3. Tabla `ordenes_trabajo` — Nueva columna

### 3.1 Vínculo con plan (`plan_id`)
Permite saber qué OTs fueron generadas por un plan, para mostrar el historial en el detalle del plan.
```sql
ALTER TABLE ordenes_trabajo
ADD COLUMN IF NOT EXISTS plan_id uuid REFERENCES planes(id) ON DELETE SET NULL;
```

---

## 4. Permisos de funciones RPC

### 4.1 `generar_codigo`
La función que genera códigos secuenciales para OTs no tenía permiso para usuarios autenticados.
```sql
GRANT EXECUTE ON FUNCTION generar_codigo TO authenticated;

-- Si lo anterior no funciona, especificar la firma exacta:
GRANT EXECUTE ON FUNCTION public.generar_codigo(uuid, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.generar_codigo(uuid, text) TO anon;
```

---

## 5. RLS (Row Level Security) — Tabla `planes`

### 5.1 Política de UPDATE
La política existente bloqueaba silenciosamente cambios en campos como `es_permanente`.
```sql
-- Eliminar políticas conflictivas previas
DROP POLICY IF EXISTS "planes_update" ON planes;
DROP POLICY IF EXISTS "update_planes" ON planes;
DROP POLICY IF EXISTS "planes_update_policy" ON planes;

-- Crear política correcta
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
);
```

---

## 6. Consultas de diagnóstico (solo lectura)

Útiles para depurar problemas. No modifican datos.

```sql
-- Ver firma exacta de una función RPC
SELECT pg_get_function_identity_arguments(oid), proname
FROM pg_proc
WHERE proname = 'generar_codigo';

-- Ver todas las políticas RLS de una tabla
SELECT policyname, cmd, roles, qual, with_check
FROM pg_policies
WHERE tablename = 'planes'
ORDER BY cmd;

-- Verificar si RLS está activo en una tabla
SELECT tablename, rowsecurity
FROM pg_tables
WHERE tablename IN ('planes', 'ordenes_trabajo', 'registros_mantenimiento');

-- Buscar triggers que puedan estar interfiriendo
SELECT trigger_name, event_manipulation, action_statement
FROM information_schema.triggers
WHERE event_object_table = 'planes';

-- Verificar estado actual de los planes
SELECT id, nombre, es_permanente, sede_id, sede_ids, creado_por
FROM planes
ORDER BY created_at DESC
LIMIT 10;
```

---

## Orden de ejecución recomendado

Si partes de cero (proyecto nuevo), ejecutar en este orden:

1. Crear bucket `revisiones` en Storage
2. SQL de §2.1 → §2.4 (columnas de `planes`)
3. SQL de §3.1 (columna `plan_id` en `ordenes_trabajo`)
4. SQL de §4.1 (permisos RPC)
5. SQL de §5.1 (política RLS de `planes`)
