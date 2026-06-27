#!/bin/bash
# ============================================================
#  MAINTEN CMMS — Build script para Cloudflare Pages
#  Genera js/config.js desde variables de entorno.
#
#  Variables requeridas en Cloudflare Pages → Settings → Variables:
#    SUPABASE_URL      https://xxxx.supabase.co
#    SUPABASE_ANON_KEY clave anon/public del proyecto
# ============================================================

set -e

if [ -z "$SUPABASE_URL" ] || [ -z "$SUPABASE_ANON_KEY" ]; then
  echo "ERROR: Las variables SUPABASE_URL y SUPABASE_ANON_KEY son obligatorias."
  echo "Configúralas en Cloudflare Pages → Settings → Environment variables."
  exit 1
fi

cat > js/config.js << JSEOF
window.MAINTEN_CONFIG = {
  SUPABASE_URL:  '${SUPABASE_URL}',
  SUPABASE_ANON: '${SUPABASE_ANON_KEY}',
};
JSEOF

echo "Build completado: js/config.js generado correctamente."
