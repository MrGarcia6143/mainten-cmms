// ============================================================
//  MAINTEN CMMS — Auth Helpers
//  Sesión, perfil, roles, protección de rutas y MFA (2FA)
// ============================================================

window.MAINTEN = window.MAINTEN || {};

let _currentProfile = null;
let _offlineSession = false;

const PROFILE_CACHE_KEY = 'mantia_profile';

// ── Caché local del perfil (habilita la sesión offline) ──
function _cacheProfile(profile) {
  try { localStorage.setItem(PROFILE_CACHE_KEY, JSON.stringify(profile)); } catch (e) { /* storage lleno */ }
}

function _getCachedProfile() {
  try {
    const raw = localStorage.getItem(PROFILE_CACHE_KEY);
    return raw ? JSON.parse(raw) : null;
  } catch (e) { return null; }
}

function _clearCachedProfile() {
  try { localStorage.removeItem(PROFILE_CACHE_KEY); } catch (e) { /* noop */ }
}

/**
 * Intenta continuar en modo offline con el perfil cacheado.
 * Retorna el resultado de sesión offline o null si no es posible.
 */
function _tryOfflineSession(rolesPermitidos) {
  const cached = _getCachedProfile();
  if (!cached) return null;
  if (!rolesPermitidos.includes(cached.rol)) return null;
  _currentProfile = cached;
  _offlineSession = true;
  console.warn('[Mantia] Sin conexión — sesión offline en modo lectura.');
  if (window.MAINTEN.showToast) {
    setTimeout(() => window.MAINTEN.showToast('Modo offline: mostrando datos guardados', 'warning', 6000), 400);
  }
  return { session: null, profile: cached, offline: true };
}

/**
 * Inicializa auth: verifica sesión, exige MFA aal2, carga perfil.
 * Si no hay conexión, continúa en modo lectura con el perfil cacheado.
 * Llamar al inicio de cada página protegida.
 */
async function initAuth(opts = {}) {
  const {
    rolesPermitidos = ['admin', 'supervisor', 'tecnico'],
    redirectTo = 'login.html'
  } = opts;

  let sb, session, error;
  try {
    sb = await window.MAINTEN.getSupabase();
    ({ data: { session }, error } = await sb.auth.getSession());
  } catch (e) {
    // Red caída o librería no disponible → intentar sesión offline
    const off = _tryOfflineSession(rolesPermitidos);
    if (off) return off;
    window.location.href = redirectTo;
    return { session: null, profile: null };
  }

  if (!session || error) {
    // Sin sesión válida: si es por falta de red (token expirado sin refresh), usar caché
    if (!navigator.onLine) {
      const off = _tryOfflineSession(rolesPermitidos);
      if (off) return off;
    }
    const currentPage = window.location.pathname + window.location.hash;
    if (currentPage !== '/login.html' && currentPage !== 'login.html') {
      sessionStorage.setItem('mainten_redirect', currentPage);
    }
    window.location.href = redirectTo;
    return { session: null, profile: null };
  }

  // ── MFA obligatorio: la sesión debe estar en aal2 ──
  try {
    const { data: aalData } = await sb.auth.mfa.getAuthenticatorAssuranceLevel();
    if (!aalData || aalData.currentLevel !== 'aal2') {
      window.location.href = redirectTo;
      return { session: null, profile: null };
    }
  } catch (e) {
    if (!navigator.onLine) {
      const off = _tryOfflineSession(rolesPermitidos);
      if (off) return off;
    }
    window.location.href = redirectTo;
    return { session: null, profile: null };
  }

  const profile = await loadProfile(sb, session.user.id);

  if (!profile) {
    // Falla de red al cargar el perfil → modo offline; falla real → logout
    if (!navigator.onLine) {
      const off = _tryOfflineSession(rolesPermitidos);
      if (off) return off;
    }
    console.error('No se encontró perfil para el usuario:', session.user.id);
    await sb.auth.signOut();
    window.location.href = redirectTo;
    return { session: null, profile: null };
  }

  if (!rolesPermitidos.includes(profile.rol)) {
    window.location.href = getDefaultRoute(profile.rol);
    return { session, profile };
  }

  const paginaActual = window.location.pathname.split('/').pop().split('?')[0];
  if (paginaActual !== 'cambiar-password.html') {
    if (profile.debe_cambiar_password) {
      window.location.href = 'cambiar-password.html';
      return { session, profile };
    }
    if (!profile.sede_id && profile.rol !== 'admin') {
      window.location.href = 'cambiar-password.html';
      return { session, profile };
    }
  }

  _currentProfile = profile;
  _offlineSession = false;
  _cacheProfile(profile);
  return { session, profile };
}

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

function getCurrentProfile() {
  return _currentProfile;
}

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
 * Retorna { data, error } en éxito total,
 * { mfaRequired, factors } si el usuario tiene 2FA enrollado,
 * { enrollmentRequired } si el usuario aún no ha configurado 2FA.
 */
async function login(email, password) {
  const sb = await window.MAINTEN.getSupabase();
  const { data, error } = await sb.auth.signInWithPassword({ email, password });
  if (error) return { data: null, error };

  const { data: aalData } = await sb.auth.mfa.getAuthenticatorAssuranceLevel();

  // Tiene 2FA enrollado pero aún no verificado en esta sesión
  if (aalData?.nextLevel === 'aal2' && aalData?.currentLevel !== 'aal2') {
    const { data: factorsData } = await sb.auth.mfa.listFactors();
    return { data: null, error: null, mfaRequired: true, factors: factorsData?.totp || [] };
  }

  // No tiene 2FA enrollado → debe inscribirse (obligatorio)
  if (aalData?.currentLevel !== 'aal2') {
    return { data: null, error: null, enrollmentRequired: true };
  }

  // Ya tiene aal2 (raro en primer login, pero posible con sesión persistida)
  const profile = await loadProfile(sb, data.user.id);
  if (!profile) {
    await sb.auth.signOut();
    return { data: null, error: { message: 'Usuario sin perfil asociado o desactivado.' } };
  }
  _currentProfile = profile;
  return { data: { session: data.session, profile }, error: null };
}

// ── MFA / 2FA ─────────────────────────────────────────────

/**
 * Inicia la inscripción de un factor TOTP.
 * Retorna { data: { id, totp: { qr_code, secret, uri } }, error }
 */
async function enrollMfa() {
  const sb = await window.MAINTEN.getSupabase();
  const { data, error } = await sb.auth.mfa.enroll({
    factorType: 'totp',
    issuer: 'Mantia CMMS'
  });
  return { data, error };
}

/**
 * Crea un challenge y verifica el código TOTP de una sola vez.
 * Funciona tanto para verificación de login como para confirmar inscripción.
 */
async function challengeAndVerifyMfa(factorId, code) {
  const sb = await window.MAINTEN.getSupabase();
  const { data: challenge, error: challengeErr } = await sb.auth.mfa.challenge({ factorId });
  if (challengeErr) return { error: challengeErr };
  const { data, error } = await sb.auth.mfa.verify({
    factorId,
    challengeId: challenge.id,
    code
  });
  return { data, error };
}

/**
 * Desinscribe un factor MFA (para forzar re-inscripción).
 */
async function unenrollMfa(factorId) {
  const sb = await window.MAINTEN.getSupabase();
  const { error } = await sb.auth.mfa.unenroll({ factorId });
  return { error };
}

/**
 * Retorna los factores TOTP verificados del usuario actual.
 */
async function getMfaFactors() {
  const sb = await window.MAINTEN.getSupabase();
  const { data, error } = await sb.auth.mfa.listFactors();
  if (error) return [];
  return data?.totp || [];
}

/**
 * Retorna el nivel de autenticación actual { currentLevel, nextLevel }.
 */
async function getMfaLevel() {
  const sb = await window.MAINTEN.getSupabase();
  const { data } = await sb.auth.mfa.getAuthenticatorAssuranceLevel();
  return data;
}

// ── Sesión ─────────────────────────────────────────────────

async function logout() {
  try {
    const sb = await window.MAINTEN.getSupabase();
    await sb.auth.signOut();
  } catch (e) {
    console.error('Error al cerrar sesión:', e);
  }
  // Limpiar datos cacheados para modo offline (privacidad en equipos compartidos)
  if (window.MAINTEN.clearOfflineCache) {
    try { await window.MAINTEN.clearOfflineCache(); } catch (e) { /* sin soporte */ }
  }
  _clearCachedProfile();
  _currentProfile = null;
  _offlineSession = false;
  sessionStorage.removeItem('mainten_redirect');
  window.location.href = 'login.html';
}

function isOfflineSession() { return _offlineSession; }

function hasRole(rol)    { return _currentProfile?.rol === rol; }
function isAdmin()       { return hasRole('admin'); }
function isSupervisor()  { return hasRole('supervisor'); }
function isTecnico()     { return hasRole('tecnico'); }
function getEmpresaId()  { return _currentProfile?.empresa_id; }
function getSedeId()     { return _currentProfile?.sede_id; }

async function onAuthStateChange(callback) {
  const sb = await window.MAINTEN.getSupabase();
  sb.auth.onAuthStateChange((event, session) => { callback(event, session); });
}

// ── Exponer ────────────────────────────────────────────────
window.MAINTEN.initAuth              = initAuth;
window.MAINTEN.isOfflineSession      = isOfflineSession;
window.MAINTEN.login                 = login;
window.MAINTEN.logout                = logout;
window.MAINTEN.getCurrentProfile     = getCurrentProfile;
window.MAINTEN.getDefaultRoute       = getDefaultRoute;
window.MAINTEN.hasRole               = hasRole;
window.MAINTEN.isAdmin               = isAdmin;
window.MAINTEN.isSupervisor          = isSupervisor;
window.MAINTEN.isTecnico             = isTecnico;
window.MAINTEN.getEmpresaId          = getEmpresaId;
window.MAINTEN.getSedeId             = getSedeId;
window.MAINTEN.onAuthStateChange     = onAuthStateChange;
window.MAINTEN.enrollMfa             = enrollMfa;
window.MAINTEN.challengeAndVerifyMfa = challengeAndVerifyMfa;
window.MAINTEN.unenrollMfa           = unenrollMfa;
window.MAINTEN.getMfaFactors         = getMfaFactors;
window.MAINTEN.getMfaLevel           = getMfaLevel;
