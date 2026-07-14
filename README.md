# Mantia CMMS

Sistema de gestión de mantenimiento (CMMS) multi-tenant para empresas: activos, órdenes de trabajo, planes de mantenimiento preventivo, usuarios/roles y reportes.

![Vista del dashboard de Mantia CMMS](Plataforma_Frontend.webp)

## Stack

- **Frontend:** HTML + JavaScript vanilla (sin framework ni bundler)
- **Backend:** [Supabase](https://supabase.com) (PostgreSQL + Auth + Edge Functions + Storage)
- **Hosting:** Cloudflare Pages
- **PWA:** Service Worker con soporte offline (`sw.js`)

## Estructura del proyecto

```
├── *.html                  Páginas de la aplicación (dashboard, activos, ordenes, etc.)
├── css/                    Estilos
├── js/                     Lógica de cliente (auth, supabase-client, formbuilder, etc.)
├── database/               Esquema SQL y datos de prueba para Supabase
├── supabase/functions/     Edge Functions (Deno) para operaciones que requieren service_role
├── .github/workflows/      CI (validación de PRs) y deploy a Supabase
└── build.sh                Genera js/config.js desde variables de entorno en el build de Cloudflare Pages
```

## Requisitos

- Cuenta de [Supabase](https://supabase.com) (plan gratuito es suficiente para desarrollo)
- [Supabase CLI](https://supabase.com/docs/guides/cli) para desplegar las Edge Functions
- [Deno](https://deno.land) para validar/desarrollar las Edge Functions localmente
- Un servidor estático simple para desarrollo local (ej. `npx serve`, extensión Live Server, etc.)

## Configuración local

1. Crea un proyecto en Supabase.
2. Ejecuta en el **SQL Editor** de Supabase, en este orden:
   - `database/schema.sql` — esquema completo (tablas, vistas, funciones, triggers, RLS, storage)
   - `database/seed_demo.sql` (opcional, datos de ejemplo: empresa, sedes, activos y OTs demo)
3. Copia `js/config.example.js` como `js/config.js` y completa con las credenciales de tu proyecto (**Project Settings → API**):
   ```js
   window.MAINTEN_CONFIG = {
     SUPABASE_URL:  'https://xxxx.supabase.co',
     SUPABASE_ANON: 'tu-clave-anon-public',
   };
   ```
   Este archivo está en `.gitignore` — nunca lo subas a un repo, ni siquiera privado.
4. Despliega las Edge Functions (requieren la `service_role` key, nunca expuesta en el cliente):
   ```bash
   supabase functions deploy invite-user --project-ref <tu-project-ref>
   supabase functions deploy delete-user --project-ref <tu-project-ref>
   supabase functions deploy generate-recovery-codes --project-ref <tu-project-ref>
   supabase functions deploy verify-recovery-code --project-ref <tu-project-ref>
   ```
5. Sirve la carpeta con cualquier servidor estático y abre `login.html`.

## Despliegue (Cloudflare Pages)

`build.sh` genera `js/config.js` a partir de variables de entorno en cada build, para no commitear credenciales:

- `SUPABASE_URL`
- `SUPABASE_ANON_KEY`

Configúralas en **Cloudflare Pages → Settings → Environment variables**.

El despliegue de Edge Functions a Supabase corre automáticamente en cada push a `master` vía `.github/workflows/deploy.yml`, usando los secrets `SUPABASE_ACCESS_TOKEN` y `SUPABASE_PROJECT_REF` configurados en GitHub → Settings → Secrets → Actions.

## Seguridad

Si detectas una vulnerabilidad, repórtala de forma responsable a **manuelgarcia.6143@gmail.com** en lugar de abrir un issue público.

## Contribuir

Ver [CONTRIBUTING.md](CONTRIBUTING.md).

## Licencia

[AGPL-3.0](LICENSE). Si modificas este proyecto y lo ofreces como servicio accesible por red, la licencia te exige publicar el código fuente de tu versión modificada.
