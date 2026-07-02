// ============================================================
//  MANTIA CMMS — Navegación (Sidebar) + Notificaciones
//  Renderiza sidebar + mobile header + bottom nav + active state
// ============================================================

window.MAINTEN = window.MAINTEN || {};

// ── Isotipo de marca (gradiente azul-cian, "M" geométrica) ──
function brandMark(size = 32) {
  const uid = 'mg' + Math.random().toString(36).slice(2, 7);
  return `<svg width="${size}" height="${size}" viewBox="0 0 64 64" aria-hidden="true">
    <defs>
      <linearGradient id="${uid}" x1="0" y1="0" x2="1" y2="1">
        <stop offset="0" stop-color="#1e40af"/>
        <stop offset="1" stop-color="#06b6d4"/>
      </linearGradient>
    </defs>
    <rect width="64" height="64" rx="15" fill="url(#${uid})"/>
    <path d="M15 45 V 20 L 32 37 L 49 20 V 45" fill="none" stroke="#ffffff"
      stroke-width="5.5" stroke-linecap="round" stroke-linejoin="round"/>
    <circle cx="32" cy="45" r="3.2" fill="#7dd3fc"/>
  </svg>`;
}
window.MAINTEN.brandMark = brandMark;

// ── SVG icon paths (inline, sin dependencias) ──
const NAV_ICONS = {
  dashboard:      '<path d="M3 9l9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2z"/><polyline points="9 22 9 12 15 12 15 22"/>',
  admin:          '<rect x="3" y="3" width="7" height="7" rx="1"/><rect x="14" y="3" width="7" height="7" rx="1"/><rect x="14" y="14" width="7" height="7" rx="1"/><rect x="3" y="14" width="7" height="7" rx="1"/>',
  activos:        '<rect x="2" y="7" width="20" height="14" rx="2" ry="2"/><path d="M16 7V5a2 2 0 0 0-2-2h-4a2 2 0 0 0-2 2v2"/><line x1="12" y1="12" x2="12" y2="12.01"/>',
  inventario:     '<path d="M16 4h2a2 2 0 0 1 2 2v14a2 2 0 0 1-2 2H6a2 2 0 0 1-2-2V6a2 2 0 0 1 2-2h2"/><rect x="8" y="2" width="8" height="4" rx="1" ry="1"/>',
  ordenes:        '<path d="M14 2H6a2 2 0 0 0-2 2v16a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V8z"/><polyline points="14 2 14 8 20 8"/><line x1="16" y1="13" x2="8" y2="13"/><line x1="16" y1="17" x2="8" y2="17"/><polyline points="10 9 9 9 8 9"/>',
  planes:         '<rect x="3" y="4" width="18" height="18" rx="2" ry="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/>',
  mantenimientos: '<path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.77-3.77a6 6 0 0 1-7.94 7.94l-6.91 6.91a2.12 2.12 0 0 1-3-3l6.91-6.91a6 6 0 0 1 7.94-7.94l-3.76 3.76z"/>',
  reportes:       '<path d="M21.21 15.89A10 10 0 1 1 8 2.83"/><path d="M22 12A10 10 0 0 0 12 2v10z"/>',
  usuarios:       '<path d="M17 21v-2a4 4 0 0 0-4-4H5a4 4 0 0 0-4 4v2"/><circle cx="9" cy="7" r="4"/><path d="M23 21v-2a4 4 0 0 0-3-3.87"/><path d="M16 3.13a4 4 0 0 1 0 7.75"/>',
  config:         '<circle cx="12" cy="12" r="3"/><path d="M19.4 15a1.65 1.65 0 0 0 .33 1.82l.06.06a2 2 0 0 1 0 2.83 2 2 0 0 1-2.83 0l-.06-.06a1.65 1.65 0 0 0-1.82-.33 1.65 1.65 0 0 0-1 1.51V21a2 2 0 0 1-2 2 2 2 0 0 1-2-2v-.09A1.65 1.65 0 0 0 9 19.4a1.65 1.65 0 0 0-1.82.33l-.06.06a2 2 0 0 1-2.83 0 2 2 0 0 1 0-2.83l.06-.06A1.65 1.65 0 0 0 4.68 15a1.65 1.65 0 0 0-1.51-1H3a2 2 0 0 1-2-2 2 2 0 0 1 2-2h.09A1.65 1.65 0 0 0 4.6 9a1.65 1.65 0 0 0-.33-1.82l-.06-.06a2 2 0 0 1 0-2.83 2 2 0 0 1 2.83 0l.06.06A1.65 1.65 0 0 0 9 4.68a1.65 1.65 0 0 0 1-1.51V3a2 2 0 0 1 2-2 2 2 0 0 1 2 2v.09a1.65 1.65 0 0 0 1 1.51 1.65 1.65 0 0 0 1.82-.33l.06-.06a2 2 0 0 1 2.83 0 2 2 0 0 1 0 2.83l-.06.06A1.65 1.65 0 0 0 19.4 9a1.65 1.65 0 0 0 1.51 1H21a2 2 0 0 1 2 2 2 2 0 0 1-2 2h-.09a1.65 1.65 0 0 0-1.51 1z"/>',
  logout:         '<path d="M9 21H5a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h4"/><polyline points="16 17 21 12 16 7"/><line x1="21" y1="12" x2="9" y2="12"/>',
  wrench:         '<path d="M14.7 6.3a1 1 0 0 0 0 1.4l1.6 1.6a1 1 0 0 0 1.4 0l3.77-3.77a6 6 0 0 1-7.94 7.94l-6.91 6.91a2.12 2.12 0 0 1-3-3l6.91-6.91a6 6 0 0 1 7.94-7.94l-3.76 3.76z"/>',
  menu:           '<line x1="3" y1="12" x2="21" y2="12"/><line x1="3" y1="6" x2="21" y2="6"/><line x1="3" y1="18" x2="21" y2="18"/>',
  x:              '<line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/>',
  bell:           '<path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/>',
  help:           '<circle cx="12" cy="12" r="10"/><path d="M9.09 9a3 3 0 0 1 5.83 1c0 2-3 3-3 3"/><line x1="12" y1="17" x2="12.01" y2="17"/>',
  alert_tri:      '<path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z"/><line x1="12" y1="9" x2="12" y2="13"/><line x1="12" y1="17" x2="12.01" y2="17"/>',
  info_circle:    '<circle cx="12" cy="12" r="10"/><line x1="12" y1="8" x2="12" y2="12"/><line x1="12" y1="16" x2="12.01" y2="16"/>',
};

// Tipo de notificación → icono y clase CSS
const NOTIF_TYPE_MAP = {
  ot_asignada:           { icon: 'ordenes',     cls: '' },
  ot_vencida:            { icon: 'alert_tri',   cls: 'vencida' },
  mantenimiento_proximo: { icon: 'wrench',       cls: '' },
  plan_creado:           { icon: 'planes',       cls: '' },
  activo_critico:        { icon: 'alert_tri',   cls: 'vencida' },
  sistema:               { icon: 'info_circle', cls: '' },
};

function svgIcon(name, size = 18) {
  const paths = NAV_ICONS[name] || NAV_ICONS['info_circle'] || '';
  return `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${paths}</svg>`;
}

// ── Catálogo de items ──
const NAV_ITEMS_DICT = {
  dashboard:      { id: 'dashboard',     label: 'Dashboard',          icon: 'dashboard',  href: 'dashboard.html' },
  admin_global:   { id: 'admin_global',  label: 'Admin Global',       icon: 'admin',      href: 'dashboard.html', special: true },
  activos:        { id: 'activos',       label: 'Activos',            icon: 'activos',    href: 'activos.html' },
  mantenimientos: { id: 'mantenimientos',label: 'Registros',          icon: 'inventario', href: 'mantenimientos.html' },
  planes:         { id: 'planes',        label: 'Planes',             icon: 'planes',     href: 'planes.html' },
  ordenes:        { id: 'ordenes',       label: 'Órdenes de Trabajo', icon: 'ordenes',    href: 'ordenes.html', badge: true },
  reportes:       { id: 'reportes',      label: 'Reportes',           icon: 'reportes',   href: 'reportes.html' },
  usuarios:       { id: 'usuarios',      label: 'Usuarios',           icon: 'usuarios',   href: 'usuarios.html' },
  config:         { id: 'config',        label: 'Configuración',      icon: 'config',     href: 'configuracion.html' },
};

// ── Secciones por rol ──
function getNavSections(rol) {
  const isAdmin        = rol === 'admin';
  const isSuperOrAbove = ['admin', 'supervisor'].includes(rol);

  const sections = [];

  const principalItems = [NAV_ITEMS_DICT.dashboard];
  sections.push({ label: 'PRINCIPAL', items: principalItems });

  const gestionItems = [NAV_ITEMS_DICT.activos, NAV_ITEMS_DICT.mantenimientos];
  gestionItems.push(NAV_ITEMS_DICT.ordenes);
  sections.push({ label: 'GESTIÓN', items: gestionItems });

  if (isSuperOrAbove) {
    sections.push({ label: 'ANÁLISIS', items: [NAV_ITEMS_DICT.reportes] });
  }

  if (isAdmin) {
    sections.push({ label: 'SISTEMA', items: [NAV_ITEMS_DICT.usuarios, NAV_ITEMS_DICT.config] });
  }

  return sections;
}

/**
 * Renderiza la sidebar completa.
 * @param {string} activeId - id del nav item activo
 */
function renderSidebar(activeId) {
  const profile = window.MAINTEN.getCurrentProfile();
  if (!profile) return;

  const sections = getNavSections(profile.rol);
  const initials = getInitials(profile.nombre, profile.apellido);
  const rolLabel = {
    admin:      'Administrador',
    supervisor: 'Supervisor',
    tecnico:    'Técnico'
  }[profile.rol] || profile.rol;

  const navHTML = sections.map(section => `
    <div class="nav-group">
      <div class="nav-group-label">${section.label}</div>
      ${section.items.map(item => `
        <a href="${item.href}"
           class="nav-item${item.id === activeId ? ' active' : ''}${item.special ? ' nav-item-special' : ''}"
           data-nav="${item.id}">
          ${svgIcon(item.icon)}
          <span>${item.label}</span>
          ${item.badge ? `<span class="nav-badge" id="navBadge_${item.id}" style="display:none;"></span>` : ''}
        </a>
      `).join('')}
    </div>
  `).join('');

  const sidebarHTML = `
    <aside class="sidebar" id="sidebar">
      <div class="sidebar-logo">
        <div class="sidebar-logo-icon">
          ${brandMark(32)}
        </div>
        <div class="sidebar-logo-text">
          <span class="brand">MANTIA</span>
          <span class="tagline">Gestión de Mantenimiento</span>
        </div>
      </div>

      <nav class="sidebar-nav">
        ${navHTML}
      </nav>

      <div class="sidebar-footer">
        <div class="sidebar-user">
          <div class="sidebar-avatar">${initials}</div>
          <div class="sidebar-user-info">
            <div class="sidebar-user-name">${profile.nombre} ${profile.apellido || ''}</div>
            <div class="sidebar-user-role">${rolLabel}${profile.sede ? ' · ' + profile.sede.nombre : ''}</div>
          </div>
        </div>
        <div class="sidebar-footer-actions">
          <button class="sidebar-icon-btn" data-theme-toggle onclick="MAINTEN.toggleTheme()" title="Cambiar tema"></button>
          <button class="sidebar-icon-btn" onclick="MAINTEN.openHelp()" title="Ayuda y atajos" aria-label="Ayuda y atajos">
            ${svgIcon('help')}
          </button>
          <button class="sidebar-icon-btn" id="btnNotif" onclick="MAINTEN.toggleNotifPanel()" title="Notificaciones" aria-label="Notificaciones">
            ${svgIcon('bell')}
            <span class="notif-badge" id="notifBadge" style="display:none;"></span>
          </button>
          <button class="sidebar-icon-btn sidebar-logout" onclick="MAINTEN.logout()" title="Cerrar sesión" aria-label="Cerrar sesión">
            ${svgIcon('logout')}
          </button>
        </div>
      </div>
    </aside>
  `;

  const mobileHTML = `
    <div class="mobile-header" id="mobileHeader" style="display:none;">
      <button class="mobile-menu-btn" onclick="MAINTEN.toggleSidebar()" aria-label="Abrir menú">
        ${svgIcon('menu', 22)}
      </button>
      <span style="display:flex; align-items:center; gap:8px; font-weight:700; font-size:15px; letter-spacing:0.5px;">
        ${brandMark(24)} MANTIA
      </span>
      <button class="mobile-menu-btn" style="margin-left:auto; position:relative;" onclick="MAINTEN.toggleNotifPanel()" aria-label="Notificaciones">
        ${svgIcon('bell', 20)}
        <span class="notif-badge" id="notifBadgeMobile" style="display:none;"></span>
      </button>
    </div>
    <div class="mobile-backdrop" id="mobileBackdrop" onclick="MAINTEN.closeSidebar()"></div>
  `;

  // ── Bottom nav (móvil): accesos principales + menú ──
  const bottomIds = ['dashboard', 'activos', 'ordenes', 'mantenimientos'];
  const bottomLabels = { dashboard: 'Inicio', activos: 'Activos', ordenes: 'Órdenes', mantenimientos: 'Registros' };
  const bottomNavHTML = `
    <nav class="bottom-nav" id="bottomNav" aria-label="Navegación principal">
      ${bottomIds.map(id => {
        const item = NAV_ITEMS_DICT[id];
        return `
        <a href="${item.href}" class="bottom-nav-item${id === activeId ? ' active' : ''}" aria-label="${item.label}">
          ${svgIcon(item.icon, 21)}
          <span>${bottomLabels[id] || item.label}</span>
          ${item.badge ? `<span class="bottom-nav-badge" id="navBadgeBottom_${id}" style="display:none;"></span>` : ''}
        </a>`;
      }).join('')}
      <button class="bottom-nav-item" onclick="MAINTEN.toggleSidebar()" aria-label="Más opciones">
        ${svgIcon('menu', 21)}
        <span>Menú</span>
      </button>
    </nav>
  `;

  // Panel de notificaciones (se inserta en body, fuera del layout)
  const notifHTML = `
    <div class="notif-panel" id="notifPanel">
      <div class="notif-panel-header">
        <span class="notif-panel-title">Notificaciones</span>
        <div class="notif-panel-header-actions">
          <button class="notif-text-btn" onclick="MAINTEN.marcarTodasLeidas()" title="Marcar todas como leídas">Leer todo</button>
          <button class="notif-text-btn notif-text-btn-danger" onclick="MAINTEN.eliminarTodasNotif()" title="Eliminar todas">Borrar todo</button>
          <button class="notif-close-btn" onclick="MAINTEN.closeNotifPanel()" title="Cerrar">
            <svg viewBox="0 0 24 24"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>
          </button>
        </div>
      </div>
      <div class="notif-list" id="notifList">
        <div class="notif-empty">
          <svg viewBox="0 0 24 24"><path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg>
          Sin notificaciones
        </div>
      </div>
    </div>
    <div class="notif-backdrop" id="notifBackdrop" onclick="MAINTEN.closeNotifPanel()"></div>
  `;

  const appLayout = document.querySelector('.app-layout');
  if (appLayout) {
    appLayout.insertAdjacentHTML('afterbegin', sidebarHTML + mobileHTML);
    document.body.insertAdjacentHTML('beforeend', notifHTML + bottomNavHTML);

    // Skip link (accesibilidad teclado / lector de pantalla)
    const mainContent = document.querySelector('.main-content');
    if (mainContent) {
      mainContent.tabIndex = -1;
      const skip = document.createElement('a');
      skip.href = '#';
      skip.className = 'skip-link';
      skip.textContent = 'Saltar al contenido principal';
      skip.addEventListener('click', (e) => { e.preventDefault(); mainContent.focus(); });
      document.body.insertAdjacentElement('afterbegin', skip);
    }
  }

  _injectNotifStyles();
  if (window.MAINTEN.refreshThemeButtons) window.MAINTEN.refreshThemeButtons();
  loadNavBadges();
  handleResize();
  window.addEventListener('resize', handleResize);
}

// ── Inyectar estilos del panel (una sola vez) ──
function _injectNotifStyles() {
  if (document.getElementById('mainten-notif-styles')) return;
  const style = document.createElement('style');
  style.id = 'mainten-notif-styles';
  style.textContent = `
    .sidebar-footer-actions {
      display: flex;
      gap: 4px;
      background: rgba(255,255,255,0.05);
      border: 1px solid rgba(255,255,255,0.07);
      border-radius: 10px;
      padding: 4px;
    }
    .sidebar-icon-btn {
      flex: 1;
      height: 32px;
      border: none; background: none;
      color: rgba(255,255,255,0.55); cursor: pointer;
      border-radius: 7px;
      display: flex; align-items: center; justify-content: center;
      transition: color var(--transition), background var(--transition);
      position: relative;
      min-width: 0;
    }
    .sidebar-icon-btn:hover { color: #fff; background: rgba(255,255,255,0.1); }
    .sidebar-icon-btn.sidebar-logout:hover { color: #fca5a5; background: rgba(239,68,68,0.15); }
    .sidebar-icon-btn svg { width: 17px; height: 17px; }

    /* Badge de notificaciones no leídas */
    .notif-badge {
      position: absolute; top: 2px; right: 2px;
      min-width: 16px; height: 16px;
      background: var(--danger, #dc2626); color: #fff;
      border-radius: 8px; font-size: 10px; font-weight: 700;
      display: flex; align-items: center; justify-content: center;
      padding: 0 3px; pointer-events: none; line-height: 1;
    }

    /* Panel lateral de notificaciones — aparece desde la derecha */
    .notif-panel {
      position: fixed; right: 0; top: 0; bottom: 0; width: 340px;
      background: var(--surface); border-left: 1px solid var(--border);
      box-shadow: -4px 0 24px rgba(0,0,0,0.12);
      z-index: 300; display: flex; flex-direction: column;
      transform: translateX(100%);
      transition: transform 0.22s cubic-bezier(0.4,0,0.2,1);
    }
    .notif-panel.open { transform: translateX(0); }

    .notif-backdrop {
      display: none; position: fixed; inset: 0; z-index: 295;
      background: rgba(0,0,0,0.25);
    }
    .notif-backdrop.active { display: block; }

    /* Cabecera del panel */
    .notif-panel-header {
      display: flex; align-items: center; justify-content: space-between;
      padding: 16px 14px 12px; border-bottom: 1px solid var(--border); flex-shrink: 0;
    }
    .notif-panel-title { font-size: 14px; font-weight: 700; color: var(--text-1); }
    .notif-panel-header-actions { display: flex; align-items: center; gap: 4px; }

    .notif-text-btn {
      background: none; border: none; font-size: 11px; color: var(--text-2);
      cursor: pointer; padding: 4px 6px; border-radius: var(--radius-sm);
      font-family: inherit; transition: color var(--transition), background var(--transition);
    }
    .notif-text-btn:hover { color: var(--primary); background: rgba(30,58,95,0.06); }
    .notif-text-btn-danger:hover { color: var(--danger, #dc2626); background: var(--danger-bg, #fef2f2); }

    .notif-close-btn {
      width: 28px; height: 28px; border: none; background: none;
      color: var(--text-3); cursor: pointer; border-radius: var(--radius-sm);
      display: flex; align-items: center; justify-content: center;
      transition: color var(--transition), background var(--transition);
    }
    .notif-close-btn:hover { color: var(--text-1); background: var(--surface-hover); }
    .notif-close-btn svg {
      width: 16px; height: 16px; stroke: currentColor; fill: none;
      stroke-width: 2; stroke-linecap: round; stroke-linejoin: round;
    }

    /* Lista de notificaciones */
    .notif-list { flex: 1; overflow-y: auto; }

    .notif-empty {
      display: flex; flex-direction: column; align-items: center; justify-content: center;
      gap: 12px; padding: 48px 20px;
      color: var(--text-3); font-size: 13px; text-align: center;
    }
    .notif-empty svg {
      width: 36px; height: 36px; stroke: var(--border); fill: none;
      stroke-width: 1.5; stroke-linecap: round; stroke-linejoin: round;
    }

    /* Ítem individual */
    .notif-item {
      display: flex; align-items: flex-start; gap: 10px;
      padding: 11px 14px; border-bottom: 1px solid var(--border-light);
      transition: background var(--transition); position: relative;
    }
    .notif-item:hover { background: var(--surface-hover); }
    .notif-item.no-leida { background: rgba(30,58,95,0.03); }
    .notif-item.no-leida::before {
      content: ''; position: absolute; left: 4px; top: 50%; transform: translateY(-50%);
      width: 5px; height: 5px; border-radius: 50%; background: var(--primary);
    }

    .notif-item-icon {
      width: 30px; height: 30px; border-radius: 50%;
      background: var(--surface-hover);
      display: flex; align-items: center; justify-content: center;
      flex-shrink: 0; margin-top: 1px;
    }
    .notif-item-icon svg {
      width: 14px; height: 14px; stroke: var(--primary-light, #3b82f6);
      fill: none; stroke-width: 2; stroke-linecap: round; stroke-linejoin: round;
    }
    .notif-item.vencida .notif-item-icon svg { stroke: var(--danger, #dc2626); }

    .notif-item-body { flex: 1; cursor: pointer; min-width: 0; }
    .notif-item-title {
      font-size: 13px; font-weight: 600; color: var(--text-1);
      line-height: 1.3; margin-bottom: 2px;
      white-space: nowrap; overflow: hidden; text-overflow: ellipsis;
    }
    .notif-item.leida .notif-item-title { font-weight: 400; color: var(--text-2); }
    .notif-item-msg {
      font-size: 12px; color: var(--text-2); margin-bottom: 2px;
      white-space: nowrap; overflow: hidden; text-overflow: ellipsis;
    }
    .notif-item-time { font-size: 11px; color: var(--text-3); }

    .notif-item-delete {
      width: 24px; height: 24px; border: none; background: none;
      color: var(--text-3); cursor: pointer; border-radius: var(--radius-sm);
      display: flex; align-items: center; justify-content: center;
      flex-shrink: 0; opacity: 0;
      transition: opacity var(--transition), color var(--transition), background var(--transition);
    }
    .notif-item:hover .notif-item-delete { opacity: 1; }
    .notif-item-delete:hover { color: var(--danger, #dc2626); background: var(--danger-bg, #fef2f2); }
    .notif-item-delete svg {
      width: 13px; height: 13px; stroke: currentColor; fill: none;
      stroke-width: 2.5; stroke-linecap: round; stroke-linejoin: round;
    }

    @media (max-width: 768px) {
      .notif-panel { width: 100vw; }
    }
  `;
  document.head.appendChild(style);
}

// ── Badges: órdenes abiertas + notificaciones no leídas ──
async function loadNavBadges() {
  try {
    const sb      = window.MAINTEN.supabase();
    const profile = window.MAINTEN.getCurrentProfile();
    if (!profile) return;

    // Badge de órdenes de trabajo
    let query = sb
      .from('ordenes_trabajo')
      .select('id', { count: 'exact', head: true })
      .in('estado', ['Pendiente', 'En curso', 'Vencida']);

    if (profile.rol === 'tecnico') {
      query = query.eq('tecnico_id', profile.id);
    } else if (profile.rol === 'supervisor' && profile.sede_id) {
      query = query.eq('sede_id', profile.sede_id);
    }

    const { count: otCount } = await query;
    const badgeOt = document.getElementById('navBadge_ordenes');
    if (badgeOt && otCount > 0) {
      badgeOt.textContent = otCount;
      badgeOt.style.display = '';
    }
    const badgeOtBottom = document.getElementById('navBadgeBottom_ordenes');
    if (badgeOtBottom && otCount > 0) {
      badgeOtBottom.textContent = otCount > 99 ? '99+' : otCount;
      badgeOtBottom.style.display = '';
    }

    // Badge de notificaciones no leídas
    const { count: notifCount } = await sb
      .from('notificaciones')
      .select('id', { count: 'exact', head: true })
      .eq('usuario_id', profile.id)
      .eq('leida', false);

    [document.getElementById('notifBadge'), document.getElementById('notifBadgeMobile')].forEach(badgeNotif => {
      if (!badgeNotif) return;
      if (notifCount > 0) {
        badgeNotif.textContent = notifCount > 99 ? '99+' : notifCount;
        badgeNotif.style.display = '';
      } else {
        badgeNotif.style.display = 'none';
      }
    });
  } catch (e) {
    // error de red — badges no se muestran
  }
}


// ════════════════════════════════════════════════════════════
//  PANEL DE NOTIFICACIONES
// ════════════════════════════════════════════════════════════

let _notifOpen = false;

function toggleNotifPanel() {
  if (_notifOpen) closeNotifPanel();
  else            openNotifPanel();
}

async function openNotifPanel() {
  _notifOpen = true;
  const panel    = document.getElementById('notifPanel');
  const backdrop = document.getElementById('notifBackdrop');
  if (panel)    panel.classList.add('open');
  if (backdrop) backdrop.classList.add('active');
  await loadNotifications();
}

function closeNotifPanel() {
  _notifOpen = false;
  const panel    = document.getElementById('notifPanel');
  const backdrop = document.getElementById('notifBackdrop');
  if (panel)    panel.classList.remove('open');
  if (backdrop) backdrop.classList.remove('active');
}

async function loadNotifications() {
  const list = document.getElementById('notifList');
  if (!list) return;

  const emptyHTML = `
    <div class="notif-empty">
      <svg viewBox="0 0 24 24"><path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg>
      Sin notificaciones
    </div>`;

  try {
    const sb      = window.MAINTEN.supabase();
    const profile = window.MAINTEN.getCurrentProfile();
    if (!profile) return;

    list.innerHTML = '<div class="notif-empty"><div class="spinner"></div></div>';

    const { data, error } = await sb
      .from('notificaciones')
      .select('*')
      .eq('usuario_id', profile.id)
      .order('created_at', { ascending: false })
      .limit(50);

    if (error) throw error;

    if (!data || data.length === 0) {
      list.innerHTML = emptyHTML;
      return;
    }

    const esc = window.MAINTEN.escapeHtml;
    list.innerHTML = data.map(n => {
      const typeInfo = NOTIF_TYPE_MAP[n.tipo] || { icon: 'info_circle', cls: '' };
      return `
        <div class="notif-item ${n.leida ? 'leida' : 'no-leida'} ${typeInfo.cls}" data-id="${n.id}">
          <div class="notif-item-icon">
            ${svgIcon(typeInfo.icon, 14)}
          </div>
          <div class="notif-item-body" onclick="MAINTEN.marcarLeida('${n.id}')">
            <div class="notif-item-title">${esc(n.titulo)}</div>
            ${n.mensaje ? `<div class="notif-item-msg">${esc(n.mensaje)}</div>` : ''}
            <div class="notif-item-time">${_tiempoRelativo(n.created_at)}</div>
          </div>
          <button class="notif-item-delete" onclick="MAINTEN.eliminarNotif('${n.id}')" title="Eliminar">
            <svg viewBox="0 0 24 24"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>
          </button>
        </div>`;
    }).join('');

  } catch (e) {
    list.innerHTML = '<div class="notif-empty">Error al cargar notificaciones.</div>';
  }
}

async function marcarLeida(id) {
  try {
    const sb = window.MAINTEN.supabase();
    await sb.from('notificaciones').update({ leida: true }).eq('id', id);
    const item = document.querySelector(`.notif-item[data-id="${id}"]`);
    if (item) { item.classList.remove('no-leida'); item.classList.add('leida'); }
    loadNavBadges();
  } catch (e) { /* silencioso */ }
}

async function marcarTodasLeidas() {
  try {
    const sb      = window.MAINTEN.supabase();
    const profile = window.MAINTEN.getCurrentProfile();
    if (!profile) return;
    await sb.from('notificaciones')
      .update({ leida: true })
      .eq('usuario_id', profile.id)
      .eq('leida', false);
    await loadNotifications();
    loadNavBadges();
  } catch (e) { /* silencioso */ }
}

async function eliminarNotif(id) {
  try {
    const sb = window.MAINTEN.supabase();
    await sb.from('notificaciones').delete().eq('id', id);
    const item = document.querySelector(`.notif-item[data-id="${id}"]`);
    if (item) item.remove();
    const list = document.getElementById('notifList');
    if (list && !list.querySelector('.notif-item')) {
      list.innerHTML = `
        <div class="notif-empty">
          <svg viewBox="0 0 24 24"><path d="M18 8A6 6 0 0 0 6 8c0 7-3 9-3 9h18s-3-2-3-9"/><path d="M13.73 21a2 2 0 0 1-3.46 0"/></svg>
          Sin notificaciones
        </div>`;
    }
    loadNavBadges();
  } catch (e) { /* silencioso */ }
}

async function eliminarTodasNotif() {
  try {
    const sb      = window.MAINTEN.supabase();
    const profile = window.MAINTEN.getCurrentProfile();
    if (!profile) return;
    await sb.from('notificaciones').delete().eq('usuario_id', profile.id);
    await loadNotifications();
    loadNavBadges();
  } catch (e) { /* silencioso */ }
}

function _tiempoRelativo(isoString) {
  if (!isoString) return '';
  const diff = Date.now() - new Date(isoString).getTime();
  const mins = Math.floor(diff / 60000);
  if (mins < 1)   return 'Ahora';
  if (mins < 60)  return `Hace ${mins} min`;
  const hrs = Math.floor(mins / 60);
  if (hrs < 24)   return `Hace ${hrs} h`;
  const days = Math.floor(hrs / 24);
  if (days === 1) return 'Ayer';
  if (days < 7)   return `Hace ${days} días`;
  return new Date(isoString).toLocaleDateString('es-CL', { day: '2-digit', month: 'short' });
}


// ════════════════════════════════════════════════════════════
//  SIDEBAR — Helpers de layout
// ════════════════════════════════════════════════════════════

function handleResize() {
  const mobileHeader = document.getElementById('mobileHeader');
  if (mobileHeader) {
    mobileHeader.style.display = window.innerWidth <= 768 ? 'flex' : 'none';
  }
}

function toggleSidebar() {
  const sidebar  = document.getElementById('sidebar');
  const backdrop = document.getElementById('mobileBackdrop');
  if (sidebar) {
    sidebar.classList.toggle('open');
    if (backdrop) backdrop.classList.toggle('active', sidebar.classList.contains('open'));
  }
}

function closeSidebar() {
  const sidebar  = document.getElementById('sidebar');
  const backdrop = document.getElementById('mobileBackdrop');
  if (sidebar)  sidebar.classList.remove('open');
  if (backdrop) backdrop.classList.remove('active');
}

function getInitials(nombre, apellido) {
  const n = (nombre   || '').charAt(0).toUpperCase();
  const a = (apellido || '').charAt(0).toUpperCase();
  return n + a || '??';
}

// ── Exponer en window.MAINTEN ──
window.MAINTEN.renderSidebar      = renderSidebar;
window.MAINTEN.toggleSidebar      = toggleSidebar;
window.MAINTEN.closeSidebar       = closeSidebar;
window.MAINTEN.svgIcon            = svgIcon;
window.MAINTEN.NAV_ICONS          = NAV_ICONS;
window.MAINTEN.toggleNotifPanel   = toggleNotifPanel;
window.MAINTEN.openNotifPanel     = openNotifPanel;
window.MAINTEN.closeNotifPanel    = closeNotifPanel;
window.MAINTEN.marcarLeida        = marcarLeida;
window.MAINTEN.marcarTodasLeidas  = marcarTodasLeidas;
window.MAINTEN.eliminarNotif      = eliminarNotif;
window.MAINTEN.eliminarTodasNotif = eliminarTodasNotif;
