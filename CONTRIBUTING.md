# Contribuir a Mantia CMMS

Gracias por tu interés en contribuir. Antes de abrir un PR, ten en cuenta lo siguiente.

## Reportar bugs

Abre un issue describiendo:
- Pasos para reproducir
- Comportamiento esperado vs. observado
- Navegador/entorno si es relevante al frontend

**No abras issues públicos para vulnerabilidades de seguridad** — repórtalas a manuelgarcia.6143@gmail.com (ver sección Seguridad del README).

## Proponer cambios

1. Haz fork del repo y crea una rama descriptiva (`fix/...`, `feat/...`).
2. Sigue el estilo del código existente: HTML/JS vanilla, sin introducir frameworks o bundlers sin discutirlo antes en un issue.
3. Si tu cambio afecta el esquema de base de datos, agrega el SQL correspondiente en `database/` (no lo apliques solo manualmente en tu proyecto de Supabase).
4. Si tu cambio afecta una Edge Function, valida localmente con:
   ```bash
   deno check supabase/functions/<function>/index.ts
   ```
5. Abre el PR contra `master`. El workflow `validate.yml` debe pasar (valida las Edge Functions y la sintaxis de `build.sh`).

## Alcance de los PRs

Prefiere PRs pequeños y enfocados en un solo cambio. Evita mezclar refactors con features o fixes no relacionados.

## Preguntas

Si tienes dudas sobre el diseño o la arquitectura antes de invertir tiempo en una implementación grande, abre un issue de discusión primero.
