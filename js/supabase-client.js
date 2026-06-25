// ============================================================
//  MAINTEN CMMS — Supabase Client
//  Instancia única del cliente Supabase para toda la app.
//  Las credenciales se leen de js/config.js (no editar aquí).
// ============================================================

const _cfg = window.MAINTEN_CONFIG;
if (!_cfg || !_cfg.SUPABASE_URL || !_cfg.SUPABASE_ANON) {
  throw new Error('MAINTEN: js/config.js no encontrado o incompleto. Crea ese archivo a partir de js/config.example.js');
}
const SUPABASE_URL  = _cfg.SUPABASE_URL;
const SUPABASE_ANON = _cfg.SUPABASE_ANON;

// Esperar a que la librería de Supabase esté cargada (máx 10 s)
function waitForSupabase() {
  return new Promise((resolve, reject) => {
    if (window.supabase && window.supabase.createClient) {
      resolve();
      return;
    }
    const check = setInterval(() => {
      if (window.supabase && window.supabase.createClient) {
        clearInterval(check);
        clearTimeout(timeout);
        resolve();
      }
    }, 50);
    const timeout = setTimeout(() => {
      clearInterval(check);
      reject(new Error('No se pudo cargar la librería de Supabase. Verifica tu conexión e intenta nuevamente.'));
    }, 10000);
  });
}

let _supabaseClient = null;

async function getSupabase() {
  if (_supabaseClient) return _supabaseClient;
  await waitForSupabase();
  _supabaseClient = window.supabase.createClient(SUPABASE_URL, SUPABASE_ANON);
  return _supabaseClient;
}

// Acceso sincrónico una vez inicializado
function supabase() {
  if (!_supabaseClient) {
    throw new Error('Supabase no inicializado. Usa await getSupabase() primero.');
  }
  return _supabaseClient;
}

// Exportar para uso en otros módulos
window.MAINTEN = window.MAINTEN || {};
window.MAINTEN.getSupabase = getSupabase;
window.MAINTEN.supabase = supabase;