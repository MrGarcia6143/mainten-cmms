// ============================================================
//  MANTIA CMMS — App Core
//  Tema claro/oscuro, modo offline (SW), cierre por inactividad,
//  atajos de teclado y ayuda contextual.
//  Se carga en el <head> de todas las páginas (sincrónico) para
//  aplicar el tema antes del primer render.
// ============================================================

window.MAINTEN = window.MAINTEN || {};

(function () {
  'use strict';

  // ════════════════════════════════════════════
  //  TEMA CLARO / OSCURO
  // ════════════════════════════════════════════

  const THEME_KEY = 'mantia_theme';

  const ICON_SUN  = '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><circle cx="12" cy="12" r="5"/><line x1="12" y1="1" x2="12" y2="3"/><line x1="12" y1="21" x2="12" y2="23"/><line x1="4.22" y1="4.22" x2="5.64" y2="5.64"/><line x1="18.36" y1="18.36" x2="19.78" y2="19.78"/><line x1="1" y1="12" x2="3" y2="12"/><line x1="21" y1="12" x2="23" y2="12"/><line x1="4.22" y1="19.78" x2="5.64" y2="18.36"/><line x1="18.36" y1="5.64" x2="19.78" y2="4.22"/></svg>';
  const ICON_MOON = '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"/></svg>';

  function getStoredTheme() {
    try { return localStorage.getItem(THEME_KEY); } catch (e) { return null; }
  }

  function getTheme() {
    const stored = getStoredTheme();
    if (stored === 'light' || stored === 'dark') return stored;
    return window.matchMedia && window.matchMedia('(prefers-color-scheme: dark)').matches
      ? 'dark' : 'light';
  }

  function applyTheme(theme) {
    document.documentElement.setAttribute('data-theme', theme);
    const meta = document.querySelector('meta[name="theme-color"]');
    if (meta) meta.setAttribute('content', theme === 'dark' ? '#0b1120' : '#1e40af');
    refreshThemeButtons(theme);
  }

  function refreshThemeButtons(theme) {
    const icon = theme === 'dark' ? ICON_SUN : ICON_MOON;
    document.querySelectorAll('[data-theme-toggle]').forEach(btn => {
      btn.innerHTML = icon;
      btn.setAttribute('title', theme === 'dark' ? 'Cambiar a tema claro' : 'Cambiar a tema oscuro');
      btn.setAttribute('aria-label', btn.getAttribute('title'));
    });
  }

  function toggleTheme() {
    const next = getTheme() === 'dark' ? 'light' : 'dark';
    try { localStorage.setItem(THEME_KEY, next); } catch (e) { /* modo incógnito */ }
    document.body.classList.add('theme-transition');
    applyTheme(next);
    setTimeout(() => document.body.classList.remove('theme-transition'), 300);
  }

  // Aplicar tema inmediatamente (antes del primer paint)
  applyTheme(getTheme());

  // Seguir el tema del sistema si el usuario no eligió uno manualmente
  if (window.matchMedia) {
    window.matchMedia('(prefers-color-scheme: dark)').addEventListener('change', () => {
      if (!getStoredTheme()) applyTheme(getTheme());
    });
  }

  window.MAINTEN.getTheme            = getTheme;
  window.MAINTEN.toggleTheme         = toggleTheme;
  window.MAINTEN.refreshThemeButtons = () => refreshThemeButtons(getTheme());


  // ════════════════════════════════════════════
  //  MODO OFFLINE — Service Worker + indicador
  // ════════════════════════════════════════════

  function registerServiceWorker() {
    if (!('serviceWorker' in navigator)) return;
    const isLocalFile = location.protocol === 'file:';
    if (isLocalFile) return;
    navigator.serviceWorker.register('sw.js').catch(err => {
      console.warn('[Mantia] Service Worker no registrado:', err.message);
    });
  }

  /**
   * Limpia el caché de datos offline (llamar al cerrar sesión).
   */
  async function clearOfflineCache() {
    try {
      if ('caches' in window) {
        await caches.delete('mantia-data-v1');
        await caches.delete('mantia-media-v1');
      }
      if (navigator.serviceWorker && navigator.serviceWorker.controller) {
        navigator.serviceWorker.controller.postMessage({ type: 'CLEAR_DATA' });
      }
    } catch (e) { /* sin soporte de caches */ }
  }

  window.MAINTEN.clearOfflineCache = clearOfflineCache;

  function setupConnectivityIndicator() {
    const banner = document.createElement('div');
    banner.className = 'offline-banner';
    banner.setAttribute('role', 'status');
    banner.innerHTML = `
      <svg viewBox="0 0 24 24"><line x1="1" y1="1" x2="23" y2="23"/><path d="M16.72 11.06A10.94 10.94 0 0 1 19 12.55"/><path d="M5 12.55a10.94 10.94 0 0 1 5.17-2.39"/><path d="M10.71 5.05A16 16 0 0 1 22.56 9"/><path d="M1.42 9a15.91 15.91 0 0 1 4.7-2.88"/><path d="M8.53 16.11a6 6 0 0 1 6.95 0"/><line x1="12" y1="20" x2="12.01" y2="20"/></svg>
      <span>Sin conexión — mostrando datos guardados</span>`;
    document.body.appendChild(banner);

    function update() {
      const offline = !navigator.onLine;
      banner.classList.toggle('visible', offline);
      document.body.classList.toggle('is-offline', offline);
    }

    window.addEventListener('offline', update);
    window.addEventListener('online', () => {
      update();
      if (window.MAINTEN.showToast) {
        window.MAINTEN.showToast('Conexión restablecida', 'success');
      }
    });
    update();
  }


  // ════════════════════════════════════════════
  //  CIERRE AUTOMÁTICO POR INACTIVIDAD
  // ════════════════════════════════════════════

  const INACTIVITY_LIMIT_MS = 30 * 60 * 1000;  // 30 minutos
  const WARNING_BEFORE_MS   = 2 * 60 * 1000;   // aviso 2 min antes

  let _inactivityTimer = null;
  let _warningTimer    = null;

  function resetInactivityTimers() {
    clearTimeout(_inactivityTimer);
    clearTimeout(_warningTimer);

    _warningTimer = setTimeout(() => {
      if (window.MAINTEN.getCurrentProfile && window.MAINTEN.getCurrentProfile() && window.MAINTEN.showToast) {
        window.MAINTEN.showToast('Tu sesión se cerrará en 2 minutos por inactividad', 'warning', 8000);
      }
    }, INACTIVITY_LIMIT_MS - WARNING_BEFORE_MS);

    _inactivityTimer = setTimeout(() => {
      if (window.MAINTEN.getCurrentProfile && window.MAINTEN.getCurrentProfile() && window.MAINTEN.logout) {
        window.MAINTEN.logout();
      }
    }, INACTIVITY_LIMIT_MS);
  }

  function setupInactivityWatcher() {
    ['pointerdown', 'keydown', 'scroll', 'touchstart'].forEach(evt => {
      window.addEventListener(evt, resetInactivityTimers, { passive: true });
    });
    resetInactivityTimers();
  }


  // ════════════════════════════════════════════
  //  ATAJOS DE TECLADO + AYUDA
  // ════════════════════════════════════════════

  const SHORTCUTS = [
    { keys: ['Alt', 'D'], page: 'dashboard.html',      label: 'Ir al Dashboard' },
    { keys: ['Alt', 'A'], page: 'activos.html',        label: 'Ir a Activos' },
    { keys: ['Alt', 'O'], page: 'ordenes.html',        label: 'Ir a Órdenes de Trabajo' },
    { keys: ['Alt', 'M'], page: 'mantenimientos.html', label: 'Ir a Registros' },
    { keys: ['Alt', 'R'], page: 'reportes.html',       label: 'Ir a Reportes' },
    { keys: ['Alt', 'U'], page: 'usuarios.html',       label: 'Ir a Usuarios' },
    { keys: ['Shift', '?'], page: null,                label: 'Abrir esta ayuda' },
    { keys: ['Esc'], page: null,                       label: 'Cerrar modal o panel' },
  ];

  const SHORTCUT_MAP = { d: 'dashboard.html', a: 'activos.html', o: 'ordenes.html', m: 'mantenimientos.html', r: 'reportes.html', u: 'usuarios.html' };

  function isTypingContext(el) {
    if (!el) return false;
    const tag = el.tagName;
    return tag === 'INPUT' || tag === 'TEXTAREA' || tag === 'SELECT' || el.isContentEditable;
  }

  function setupShortcuts() {
    document.addEventListener('keydown', (e) => {
      if (isTypingContext(document.activeElement)) return;

      // Shift + ? → ayuda
      if (e.key === '?') {
        e.preventDefault();
        toggleHelp();
        return;
      }
      if (e.key === 'Escape') {
        closeHelp();
        return;
      }

      // Alt + letra → navegación (solo con sesión activa)
      if (e.altKey && !e.ctrlKey && !e.metaKey) {
        const page = SHORTCUT_MAP[e.key.toLowerCase()];
        if (page && window.MAINTEN.getCurrentProfile && window.MAINTEN.getCurrentProfile()) {
          e.preventDefault();
          window.location.href = page;
        }
      }
    });
  }

  function buildHelpModal() {
    if (document.getElementById('mantiaHelpModal')) return;
    const rows = SHORTCUTS.map(s => `
      <div style="display:flex; align-items:center; justify-content:space-between; padding:8px 0; border-bottom:1px solid var(--border-light);">
        <span style="font-size:13px; color:var(--text-1);">${s.label}</span>
        <span>${s.keys.map(k => `<kbd>${k}</kbd>`).join(' + ')}</span>
      </div>`).join('');

    const html = `
      <div class="modal-overlay" id="mantiaHelpModal" role="dialog" aria-modal="true" aria-labelledby="mantiaHelpTitle">
        <div class="modal" style="max-width:460px;">
          <div class="modal-header">
            <h3 class="modal-title" id="mantiaHelpTitle">Ayuda y atajos de teclado</h3>
            <button class="modal-close" onclick="MAINTEN.closeHelp()" aria-label="Cerrar">
              <svg viewBox="0 0 24 24"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>
            </button>
          </div>
          <div class="modal-body">
            ${rows}
            <p style="font-size:12px; color:var(--text-2); margin-top:16px;">
              Mantia funciona sin conexión: los datos ya visitados quedan disponibles en modo lectura.
              Consulta los <a href="legal.html">Términos, Privacidad y Cookies</a>.
            </p>
          </div>
        </div>
      </div>`;
    document.body.insertAdjacentHTML('beforeend', html);
    document.getElementById('mantiaHelpModal').addEventListener('click', (e) => {
      if (e.target.id === 'mantiaHelpModal') closeHelp();
    });
  }

  function openHelp() {
    buildHelpModal();
    document.getElementById('mantiaHelpModal').classList.add('active');
  }

  function closeHelp() {
    const m = document.getElementById('mantiaHelpModal');
    if (m) m.classList.remove('active');
  }

  function toggleHelp() {
    const m = document.getElementById('mantiaHelpModal');
    if (m && m.classList.contains('active')) closeHelp();
    else openHelp();
  }

  window.MAINTEN.openHelp  = openHelp;
  window.MAINTEN.closeHelp = closeHelp;


  // ════════════════════════════════════════════
  //  BOOT
  // ════════════════════════════════════════════

  document.addEventListener('DOMContentLoaded', () => {
    registerServiceWorker();
    setupConnectivityIndicator();
    setupInactivityWatcher();
    setupShortcuts();
    refreshThemeButtons(getTheme());

    // Botón flotante de tema en páginas sin sidebar (login, legal)
    if (document.querySelector('.login-page, .legal-page')) {
      const fab = document.createElement('button');
      fab.className = 'theme-fab';
      fab.setAttribute('data-theme-toggle', '');
      fab.addEventListener('click', toggleTheme);
      document.body.appendChild(fab);
      refreshThemeButtons(getTheme());
    }
  });
})();
