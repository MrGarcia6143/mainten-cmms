// ============================================================
//  MAINTEN CMMS — Auth Helpers
//  Sesión, perfil, roles y protección de rutas
// ============================================================

window.MAINTEN = window.MAINTEN || {};

// ── Cache del perfil del usuario logueado ──
let _currentProfile = null;

/**
 * Inicializa auth: verifica sesión y carga perfil.
 * Llamar al inicio de cada página protegida.
 * @param {Object} opts
 * @param {string[]} opts.rolesPermitidos - roles que pueden ver esta página
 * @param {string} opts.redirectTo - ruta si no tiene permiso (default: login.html)
 * @returns {Object} { session, profile }
 */
async function initAuth(opts = {}) {
  const {
    rolesPermitidos = ['admin', 'supervisor', 'tecnico'],
    redirectTo = 'login.html'
  } = opts;

  const sb = await window.MAINTEN.getSupabase();
  const { data: { session }, error } = await sb.auth.getSession();

  if (!session || error) {
    // Guardar la URL actual para redirect post-login
    const currentPage = window.location.pathname + window.location.hash;
    if (currentPage !== '/login.html' && currentPage !== 'login.html') {
      sessionStorage.setItem('mainten_redirect', currentPage);
    }
    window.location.href = redirectTo;
    return { session: null, profile: null };
  }

  // Cargar perfil desde perfiles
  const profile = await loadProfile(sb, session.user.id);

  if (!profile) {
    console.error('No se encontró perfil para el usuario:', session.user.id);
    await sb.auth.signOut();
    window.location.href = redirectTo;
    return { session: null, profile: null };
  }

  // Verificar rol
  if (!rolesPermitidos.includes(profile.rol)) {
    window.location.href = getDefaultRoute(profile.rol);
    return { session, profile };
  }

  // ── Chequeo de primer login ──
  // No aplica si ya estamos en la página de configuración
  const paginaActual = window.location.pathname.split('/').pop().split('?')[0];
  if (paginaActual !== 'cambiar-password.html') {
    // Forzar cambio de contraseña si el admin lo requirió
    if (profile.debe_cambiar_password) {
      window.location.href = 'cambiar-password.html';
      return { session, profile };
    }
    // Supervisor/técnico sin sede asignada → deben elegir sede
    if (!profile.sede_id && profile.rol !== 'admin') {
      window.location.href = 'cambiar-password.html';
      return { session, profile };
    }
  }

  _currentProfile = profile;
  return { session, profile };
}

/**
 * Carga el perfil del usuario desde la tabla perfiles,
 * incluyendo datos de la sede y empresa.
 */
async function loadProfile(sb, userId) {
  const { data, error } = await sb
    .from('perfiles')
    .select(`
      *,
      empresa:empresas ( id, nombre, rut, logo_url, plan ),
      sede:sedes ( id, nombre, ciudad )
    `)
    .eq('id', userId)
    .eq('activo', true)
    .single();

  if (error || !data) return null;
  return data;
}

/**
 * Retorna el perfil cacheado del usuario actual.
 */
function getCurrentProfile() {
  return _currentProfile;
}

/**
 * Retorna la ruta por defecto según el rol.
 */
function getDefaultRoute(rol) {
  switch (rol) {
    case 'admin':      return 'dashboard.html';
    case 'supervisor': return 'dashboard.html';
    case 'tecnico':    return 'ordenes.html';
    default:           return 'login.html';
  }
}

/**
 * Login con email y password.
 * @returns {Object} { data, error }
 */
async function login(email, password) {
  const sb = await window.MAINTEN.getSupabase();
  const { data, error } = await sb.auth.signInWithPassword({ email, password });

  if (error) return { data: null, error };

  // Cargar perfil
  const profile = await loadProfile(sb, data.user.id);
  if (!profile) {
    await sb.auth.signOut();
    return { data: null, error: { message: 'Usuario sin perfil asociado o desactivado.' } };
  }

  _currentProfile = profile;
  return { data: { session: data.session, profile }, error: null };
}

/**
 * Cierra sesión y redirige al login.
 */
async function logout() {
  try {
    const sb = await window.MAINTEN.getSupabase();
    await sb.auth.signOut();
  } catch (e) {
    console.error('Error al cerrar sesión:', e);
  }
  _currentProfile = null;
  sessionStorage.removeItem('mainten_redirect');
  window.location.href = 'login.html';
}

/**
 * Verifica si el usuario actual tiene un rol específico.
 */
function hasRole(rol) {
  return _currentProfile?.rol === rol;
}

/**
 * Verifica si el usuario es admin.
 */
function isAdmin() {
  return hasRole('admin');
}

/**
 * Verifica si el usuario es supervisor.
 */
function isSupervisor() {
  return hasRole('supervisor');
}

/**
 * Verifica si el usuario es técnico.
 */
function isTecnico() {
  return hasRole('tecnico');
}

/**
 * Retorna la empresa_id del usuario actual.
 */
function getEmpresaId() {
  return _currentProfile?.empresa_id;
}

/**
 * Retorna la sede_id del usuario actual (null si admin global).
 */
function getSedeId() {
  return _currentProfile?.sede_id;
}

/**
 * Escucha cambios en la sesión de auth.
 */
async function onAuthStateChange(callback) {
  const sb = await window.MAINTEN.getSupabase();
  sb.auth.onAuthStateChange((event, session) => {
    callback(event, session);
  });
}

// ── Exponer ──
window.MAINTEN.initAuth = initAuth;
window.MAINTEN.login = login;
window.MAINTEN.logout = logout;
window.MAINTEN.getCurrentProfile = getCurrentProfile;
window.MAINTEN.getDefaultRoute = getDefaultRoute;
window.MAINTEN.hasRole = hasRole;
window.MAINTEN.isAdmin = isAdmin;
window.MAINTEN.isSupervisor = isSupervisor;
window.MAINTEN.isTecnico = isTecnico;
window.MAINTEN.getEmpresaId = getEmpresaId;
window.MAINTEN.getSedeId = getSedeId;
window.MAINTEN.onAuthStateChange = onAuthStateChange;
