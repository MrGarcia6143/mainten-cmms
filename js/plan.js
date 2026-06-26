// ============================================================
//  MAINTEN CMMS — Permisos por Plan de Suscripción
//  Starter | Professional | Corporate
// ============================================================

window.MAINTEN = window.MAINTEN || {};

const _PLAN_CONFIG = {
  starter: {
    maxUsuarios:         8,
    maxActivos:          150,
    canAutoPlanes:       false,
    canDashboardKPI:     false,
    canAuditReports:     false,
    canPDFExport:        false,
    canMultiSedeRanking: false,
    canTraceabilidad:    false,
  },
  professional: {
    maxUsuarios:         25,
    maxActivos:          500,
    canAutoPlanes:       true,
    canDashboardKPI:     true,
    canAuditReports:     true,
    canPDFExport:        true,
    canMultiSedeRanking: false,
    canTraceabilidad:    true,
  },
  corporate: {
    maxUsuarios:         Infinity,
    maxActivos:          Infinity,
    canAutoPlanes:       true,
    canDashboardKPI:     true,
    canAuditReports:     true,
    canPDFExport:        true,
    canMultiSedeRanking: true,
    canTraceabilidad:    true,
  },
};

const _PLAN_UPGRADE = {
  canAutoPlanes:       'Professional',
  canDashboardKPI:     'Professional',
  canAuditReports:     'Professional',
  canPDFExport:        'Professional',
  canMultiSedeRanking: 'Corporate',
  canTraceabilidad:    'Professional',
};

function getPlan() {
  const profile = window.MAINTEN.getCurrentProfile();
  const raw = (profile?.empresa?.plan || 'starter').toLowerCase();
  return _PLAN_CONFIG[raw] ? raw : 'starter';
}

function getPlanName() {
  const p = getPlan();
  return p.charAt(0).toUpperCase() + p.slice(1);
}

function getPlanLimits() {
  return _PLAN_CONFIG[getPlan()];
}

function canDo(feature) {
  return getPlanLimits()[feature] === true;
}

function getMaxActivos() {
  return getPlanLimits().maxActivos;
}

function getMaxUsuarios() {
  return getPlanLimits().maxUsuarios;
}

function planLockMsg(feature) {
  const required = _PLAN_UPGRADE[feature] || 'Professional';
  return `Disponible en plan ${required}. Contacta a tu administrador para actualizar.`;
}

function planLockedCard(feature, title) {
  return `
    <div style="display:flex;flex-direction:column;align-items:center;justify-content:center;
                gap:10px;padding:32px 20px;text-align:center;color:var(--text-3);">
      <svg width="28" height="28" viewBox="0 0 24 24" fill="none" stroke="currentColor"
           stroke-width="1.5" stroke-linecap="round" stroke-linejoin="round">
        <rect x="3" y="11" width="18" height="11" rx="2" ry="2"/>
        <path d="M7 11V7a5 5 0 0 1 10 0v4"/>
      </svg>
      <div style="font-size:13px;font-weight:600;color:var(--text-2);">${title}</div>
      <div style="font-size:12px;">${planLockMsg(feature)}</div>
    </div>`;
}

window.MAINTEN.getPlan          = getPlan;
window.MAINTEN.getPlanName      = getPlanName;
window.MAINTEN.getPlanLimits    = getPlanLimits;
window.MAINTEN.canDo            = canDo;
window.MAINTEN.getMaxActivos    = getMaxActivos;
window.MAINTEN.getMaxUsuarios   = getMaxUsuarios;
window.MAINTEN.planLockMsg      = planLockMsg;
window.MAINTEN.planLockedCard   = planLockedCard;
