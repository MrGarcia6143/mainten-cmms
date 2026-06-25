-- ============================================================
--  MAINTEN CMMS — Migración v1.1: Flujo de invitación
--  Ejecutar en Supabase → SQL Editor
-- ============================================================

-- 1. Agregar columna de control de primer login
ALTER TABLE perfiles
  ADD COLUMN IF NOT EXISTS debe_cambiar_password boolean NOT NULL DEFAULT false;

-- Los usuarios existentes (demo) no son forzados a cambiar contraseña.
-- Los nuevos usuarios creados via Edge Function invite-user
-- recibirán debe_cambiar_password = true explícitamente.


-- 2. Permitir que un usuario actualice su propio sede_id y debe_cambiar_password
--    La política existente ya cubre esto (id = auth.uid()),
--    pero si tu RLS es más restrictiva, agrega esta política:
--
-- DROP POLICY IF EXISTS perfiles_self_update ON perfiles;
-- CREATE POLICY perfiles_self_update ON perfiles FOR UPDATE
--   USING (id = auth.uid())
--   WITH CHECK (id = auth.uid());
