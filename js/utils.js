// ============================================================
//  MAINTEN CMMS — Utilidades
//  Formateo CLP, fechas Chile, toasts, modales, helpers
// ============================================================

window.MAINTEN = window.MAINTEN || {};

// ════════════════════════════════════════════
//  FORMATEO DE MONEDA (CLP)
// ════════════════════════════════════════════

/**
 * Formatea un número como pesos chilenos.
 * formatCLP(150000) → "$150.000"
 * formatCLP(1500000) → "$1.500.000"
 */
function formatCLP(value) {
  if (value == null || isNaN(value)) return '$0';
  const num = Math.round(Number(value));
  return '$' + num.toLocaleString('es-CL');
}

/**
 * Parsea un string CLP a número.
 * parseCLP("$1.500.000") → 1500000
 */
function parseCLP(str) {
  if (!str) return 0;
  return parseInt(String(str).replace(/[$.]/g, '').trim(), 10) || 0;
}


// ════════════════════════════════════════════
//  FORMATEO DE FECHAS (Chile: DD/MM/YYYY)
// ════════════════════════════════════════════

const TIMEZONE = 'America/Santiago';

/**
 * Formatea una fecha como DD/MM/YYYY
 * @param {string|Date} date
 */
function formatDate(date) {
  if (!date) return '—';
  const d = new Date(date);
  if (isNaN(d.getTime())) return '—';
  return d.toLocaleDateString('es-CL', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
    timeZone: TIMEZONE
  });
}

/**
 * Formatea fecha larga: "viernes, 13 de junio de 2026"
 */
function formatDateLong(date) {
  if (!date) return '—';
  const d = new Date(date);
  if (isNaN(d.getTime())) return '—';
  return d.toLocaleDateString('es-CL', {
    weekday: 'long',
    day: 'numeric',
    month: 'long',
    year: 'numeric',
    timeZone: TIMEZONE
  });
}

/**
 * Formatea fecha corta para listas: "13 Jun"
 */
function formatDateShort(date) {
  if (!date) return '—';
  const d = new Date(date);
  if (isNaN(d.getTime())) return '—';
  return d.toLocaleDateString('es-CL', {
    day: 'numeric',
    month: 'short',
    timeZone: TIMEZONE
  });
}

/**
 * Formatea fecha + hora: "13/06/2026 14:30"
 */
function formatDateTime(date) {
  if (!date) return '—';
  const d = new Date(date);
  if (isNaN(d.getTime())) return '—';
  return d.toLocaleDateString('es-CL', {
    day: '2-digit',
    month: '2-digit',
    year: 'numeric',
    timeZone: TIMEZONE
  }) + ' ' + d.toLocaleTimeString('es-CL', {
    hour: '2-digit',
    minute: '2-digit',
    timeZone: TIMEZONE
  });
}

/**
 * Retorna una fecha en formato YYYY-MM-DD para inputs y queries.
 */
function toISODate(date) {
  if (!date) return '';
  const d = new Date(date);
  if (isNaN(d.getTime())) return '';
  return d.toISOString().split('T')[0];
}

/**
 * Fecha de hoy en formato YYYY-MM-DD
 */
function today() {
  return new Date().toLocaleDateString('en-CA', { timeZone: TIMEZONE });
}

/**
 * Diferencia en días entre dos fechas.
 */
function daysBetween(dateA, dateB) {
  const a = new Date(dateA);
  const b = new Date(dateB);
  const diff = Math.floor((b - a) / (1000 * 60 * 60 * 24));
  return diff;
}

/**
 * Texto relativo: "Hace 3 días", "En 5 días", "Hoy"
 */
function relativeDays(date) {
  if (!date) return '—';
  const diff = daysBetween(today(), date);
  if (diff === 0) return 'Hoy';
  if (diff === 1) return 'Mañana';
  if (diff === -1) return 'Ayer';
  if (diff > 0) return `En ${diff} días`;
  return `Hace ${Math.abs(diff)} días`;
}


// ════════════════════════════════════════════
//  FORMATEO DE NÚMEROS
// ════════════════════════════════════════════

/**
 * Formatea horas: 2.5 → "2,5 hrs"
 */
function formatHours(hrs) {
  if (hrs == null || isNaN(hrs)) return '—';
  return Number(hrs).toLocaleString('es-CL', { minimumFractionDigits: 1, maximumFractionDigits: 1 }) + ' hrs';
}

/**
 * Formatea un porcentaje: 87.5 → "87,5%"
 */
function formatPercent(value, decimals = 1) {
  if (value == null || isNaN(value)) return '—';
  return Number(value).toLocaleString('es-CL', {
    minimumFractionDigits: decimals,
    maximumFractionDigits: decimals
  }) + '%';
}

/**
 * Retorna la clase de color semáforo según el porcentaje.
 * ≥90 verde, 70-89 ámbar, <70 rojo
 */
function semaphoreClass(pct) {
  if (pct >= 90) return 'success';
  if (pct >= 70) return 'warning';
  return 'danger';
}

/**
 * Retorna el color hex del semáforo.
 */
function semaphoreColor(pct) {
  if (pct >= 90) return '#22c55e';
  if (pct >= 70) return '#f59e0b';
  return '#ef4444';
}


// ════════════════════════════════════════════
//  TOAST NOTIFICATIONS
// ════════════════════════════════════════════

// Crear contenedor de toasts si no existe
function ensureToastContainer() {
  let container = document.getElementById('toastContainer');
  if (!container) {
    container = document.createElement('div');
    container.id = 'toastContainer';
    container.className = 'toast-container';
    document.body.appendChild(container);
  }
  return container;
}

const TOAST_ICONS = {
  success: '<svg viewBox="0 0 24 24"><polyline points="20 6 9 17 4 12"/></svg>',
  error:   '<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="10"/><line x1="15" y1="9" x2="9" y2="15"/><line x1="9" y1="9" x2="15" y2="15"/></svg>',
  warning: '<svg viewBox="0 0 24 24"><path d="M10.29 3.86L1.82 18a2 2 0 0 0 1.71 3h16.94a2 2 0 0 0 1.71-3L13.71 3.86a2 2 0 0 0-3.42 0z"/><line x1="12" y1="9" x2="12" y2="13"/><line x1="12" y1="17" x2="12.01" y2="17"/></svg>',
  info:    '<svg viewBox="0 0 24 24"><circle cx="12" cy="12" r="10"/><line x1="12" y1="16" x2="12" y2="12"/><line x1="12" y1="8" x2="12.01" y2="8"/></svg>',
};

/**
 * Muestra un toast.
 * @param {string} message
 * @param {string} type - 'success' | 'error' | 'warning' | 'info'
 * @param {number} duration - milisegundos (default 4000)
 */
function showToast(message, type = 'info', duration = 4000) {
  const container = ensureToastContainer();

  const toast = document.createElement('div');
  toast.className = `toast ${type}`;
  toast.innerHTML = `
    <span class="toast-icon">${TOAST_ICONS[type] || TOAST_ICONS.info}</span>
    <span class="toast-message">${escapeHtml(message)}</span>
    <button class="toast-close" onclick="this.closest('.toast').remove()">
      <svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2">
        <line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/>
      </svg>
    </button>
  `;

  container.appendChild(toast);

  // Auto-remove
  setTimeout(() => {
    toast.classList.add('removing');
    setTimeout(() => toast.remove(), 250);
  }, duration);
}


// ════════════════════════════════════════════
//  MODALS
// ════════════════════════════════════════════

/**
 * Abre un modal por ID.
 */
function openModal(id) {
  const overlay = document.getElementById(id);
  if (overlay) {
    overlay.classList.add('active');
    document.body.style.overflow = 'hidden';
  }
}

/**
 * Cierra un modal por ID.
 */
function closeModal(id) {
  const overlay = document.getElementById(id);
  if (overlay) {
    overlay.classList.remove('active');
    document.body.style.overflow = '';
  }
}

/**
 * Cierra modal si se hace clic en el overlay (fondo).
 */
function setupModalClose(id) {
  const overlay = document.getElementById(id);
  if (overlay) {
    overlay.addEventListener('click', (e) => {
      if (e.target === overlay) closeModal(id);
    });
  }
}

/**
 * Diálogo de confirmación simple (reemplaza confirm nativo).
 * @returns {Promise<boolean>}
 */
function confirmDialog(message, title = 'Confirmar') {
  // Evitar múltiples dialogs simultáneos
  if (document.querySelector('[id^="confirmDialog_"]')) {
    return Promise.resolve(false);
  }
  return new Promise((resolve) => {
    const id = 'confirmDialog_' + Date.now();
    const html = `
      <div class="modal-overlay active" id="${id}">
        <div class="modal" style="max-width:400px;">
          <div class="modal-header">
            <h3 class="modal-title">${escapeHtml(title)}</h3>
          </div>
          <div class="modal-body">
            <p style="color:var(--text-2); font-size:14px;">${escapeHtml(message)}</p>
          </div>
          <div class="modal-footer">
            <button class="btn btn-outline" data-action="cancel">Cancelar</button>
            <button class="btn btn-danger" data-action="confirm">Confirmar</button>
          </div>
        </div>
      </div>
    `;
    document.body.insertAdjacentHTML('beforeend', html);
    document.body.style.overflow = 'hidden';

    const overlay = document.getElementById(id);
    overlay.addEventListener('click', (e) => {
      const action = e.target.dataset.action;
      if (action === 'confirm') {
        cleanup();
        resolve(true);
      } else if (action === 'cancel' || e.target === overlay) {
        cleanup();
        resolve(false);
      }
    });

    function cleanup() {
      overlay.remove();
      document.body.style.overflow = '';
    }
  });
}


// ════════════════════════════════════════════
//  BADGES HELPERS
// ════════════════════════════════════════════

function badgeEstadoActivo(estado) {
  const map = {
    'Activo':        'badge-activo',
    'Inactivo':      'badge-inactivo',
    'En reparación': 'badge-reparacion',
    'Dado de baja':  'badge-baja'
  };
  return `<span class="badge ${map[estado] || 'badge-inactivo'}">${escapeHtml(estado)}</span>`;
}

function badgeCriticidad(criticidad) {
  const map = {
    'Alta':  'badge-alta',
    'Media': 'badge-media',
    'Baja':  'badge-baja-c'
  };
  return `<span class="badge ${map[criticidad] || 'badge-media'}">${escapeHtml(criticidad)}</span>`;
}

function badgeEstadoOT(estado) {
  const map = {
    'Pendiente':  'badge-pendiente',
    'En curso':   'badge-en-curso',
    'Completada': 'badge-completada',
    'Vencida':    'badge-vencida',
    'Cancelada':  'badge-cancelada'
  };
  return `<span class="badge ${map[estado] || 'badge-pendiente'}">${escapeHtml(estado)}</span>`;
}

function badgePrioridad(prioridad) {
  const map = {
    'Alta':  'badge-prioridad-alta',
    'Media': 'badge-prioridad-media',
    'Baja':  'badge-prioridad-baja'
  };
  return `<span class="badge ${map[prioridad] || 'badge-prioridad-media'}">${escapeHtml(prioridad)}</span>`;
}

function badgeTipoMantenimiento(tipo) {
  const map = {
    'Preventivo':  'badge-preventivo',
    'Correctivo':  'badge-correctivo',
    'Preventiva':  'badge-preventivo',
    'Correctiva':  'badge-correctivo',
    'Predictivo':  'badge-predictivo',
    'Predictiva':  'badge-predictivo',
    'Emergencia':  'badge-emergencia',
    'Revisión':    'badge-revision',
  };
  return `<span class="badge ${map[tipo] || 'badge-info'}">${escapeHtml(tipo)}</span>`;
}


// ════════════════════════════════════════════
//  HELPERS GENERALES
// ════════════════════════════════════════════

/**
 * Escapa HTML para prevenir XSS.
 */
function escapeHtml(str) {
  if (str == null) return '';
  const div = document.createElement('div');
  div.textContent = String(str);
  return div.innerHTML;
}

/**
 * Debounce: limita la frecuencia de ejecución.
 */
function debounce(fn, ms = 300) {
  let timer;
  return (...args) => {
    clearTimeout(timer);
    timer = setTimeout(() => fn.apply(this, args), ms);
  };
}

/**
 * Genera un UUID v4 criptográficamente seguro.
 */
function uuid() {
  return crypto.randomUUID();
}

/**
 * Carga las sedes de la empresa para llenar dropdowns.
 * Admin: todas. Otros: solo la suya.
 */
async function loadSedes() {
  const sb = await window.MAINTEN.getSupabase();
  const profile = window.MAINTEN.getCurrentProfile();

  let query = sb.from('sedes').select('id, nombre, ciudad').eq('activa', true);

  if (profile.rol !== 'admin') {
    query = query.eq('id', profile.sede_id);
  }

  const { data, error } = await query.order('nombre');
  if (error) {
    console.error('Error cargando sedes:', error);
    return [];
  }
  return data || [];
}

/**
 * Carga los tipos de activo de la empresa.
 */
async function loadTiposActivo() {
  const sb = await window.MAINTEN.getSupabase();
  const { data, error } = await sb
    .from('tipos_activo')
    .select('id, nombre, icono')
    .order('nombre');

  if (error) {
    console.error('Error cargando tipos de activo:', error);
    return [];
  }
  return data || [];
}

/**
 * Carga las frecuencias.
 */
async function loadFrecuencias() {
  const sb = await window.MAINTEN.getSupabase();
  const { data, error } = await sb
    .from('frecuencias')
    .select('id, nombre, dias_intervalo, mantenciones_anio')
    .order('id');

  if (error) {
    console.error('Error cargando frecuencias:', error);
    return [];
  }
  return data || [];
}

/**
 * Carga técnicos y supervisores para dropdowns de asignación.
 * Admin: todos de la empresa. Supervisor: solo los de su sede.
 */
async function loadTecnicos() {
  const sb = await window.MAINTEN.getSupabase();
  const profile = window.MAINTEN.getCurrentProfile();

  let query = sb
    .from('perfiles')
    .select('id, nombre, apellido, rol, sede_id')
    .eq('activo', true)
    .in('rol', ['tecnico', 'supervisor']);

  if (profile.rol !== 'admin' && profile.sede_id) {
    query = query.eq('sede_id', profile.sede_id);
  }

  const { data, error } = await query.order('nombre');
  if (error) {
    console.error('Error cargando técnicos:', error);
    return [];
  }
  return data || [];
}

/**
 * Llena un <select> con opciones.
 * @param {HTMLSelectElement} select
 * @param {Array} items - [{value, label}]
 * @param {string} placeholder
 */
function populateSelect(select, items, placeholder = 'Seleccionar...') {
  select.innerHTML = `<option value="">${placeholder}</option>`;
  items.forEach(item => {
    const opt = document.createElement('option');
    opt.value = item.value;
    opt.textContent = item.label;
    select.appendChild(opt);
  });
}

/**
 * Descarga un CSV con BOM UTF-8 (para que Excel lo lea con tildes).
 */
function downloadCSV(rows, filename) {
  const BOM = '\uFEFF';
  const csv = BOM + rows.map(row =>
    row.map(cell => {
      const str = String(cell == null ? '' : cell);
      return str.includes(',') || str.includes('"') || str.includes('\n')
        ? '"' + str.replace(/"/g, '""') + '"'
        : str;
    }).join(',')
  ).join('\n');

  const blob = new Blob([csv], { type: 'text/csv;charset=utf-8;' });
  triggerDownload(blob, filename);
}

/**
 * Trigger de descarga de un blob.
 */
function triggerDownload(blob, filename) {
  const url = URL.createObjectURL(blob);
  const a = document.createElement('a');
  a.href = url;
  a.download = filename;
  document.body.appendChild(a);
  a.click();
  a.remove();
  URL.revokeObjectURL(url);
}


// ════════════════════════════════════════════
//  INICIALIZACIÓN ESTÁNDAR DE PÁGINA
// ════════════════════════════════════════════

/**
 * Bootstrap estándar para una página protegida.
 * Uso:
 *   MAINTEN.initPage({ navId: 'activos', roles: ['admin','supervisor'] })
 *     .then(({ profile }) => { ... });
 */
async function initPage(opts = {}) {
  const {
    navId = '',
    roles = ['admin', 'supervisor', 'tecnico']
  } = opts;

  // 1. Inicializar Supabase
  await window.MAINTEN.getSupabase();

  // 2. Verificar auth y perfil
  const { session, profile } = await window.MAINTEN.initAuth({
    rolesPermitidos: roles
  });

  if (!profile) return { session: null, profile: null };

  // 3. Renderizar sidebar
  window.MAINTEN.renderSidebar(navId);

  return { session, profile };
}


// ════════════════════════════════════════════
//  MANEJO DE RED — Wrapper Supabase + Errores
// ════════════════════════════════════════════

/**
 * Ejecuta queryFn() con timeout y detección de red caída.
 * Siempre retorna { data, error } como Supabase nativo.
 * @param {Function} queryFn - función que retorna una Promise de Supabase
 * @param {number} timeoutMs - milisegundos antes de rechazar (default 8000)
 */
async function supabaseQuery(queryFn, timeoutMs = 8000) {
  if (!navigator.onLine) {
    const err = new Error('Sin conexión a internet. Verifica tu red e intenta nuevamente.');
    err.isNetworkError = true;
    return { data: null, error: err };
  }

  let timeoutId;
  const timeoutPromise = new Promise((_, reject) => {
    timeoutId = setTimeout(() => {
      const err = new Error('La solicitud tardó demasiado. Verifica tu conexión a internet.');
      err.isNetworkError = true;
      err.isTimeout = true;
      reject(err);
    }, timeoutMs);
  });

  try {
    const result = await Promise.race([queryFn(), timeoutPromise]);
    clearTimeout(timeoutId);
    // Si el resultado nativo de Supabase trae error de red, marcarlo
    if (result && result.error) {
      const msg = result.error.message || '';
      if (msg.includes('Failed to fetch') || msg.includes('NetworkError') || msg.includes('fetch')) {
        result.error.isNetworkError = true;
      }
    }
    return result;
  } catch (err) {
    clearTimeout(timeoutId);
    if (!err.isNetworkError) {
      err.isNetworkError = !navigator.onLine || err.message?.includes('Failed to fetch') || err.message?.includes('NetworkError');
    }
    return { data: null, error: err };
  }
}

/**
 * Muestra un estado de error de red amigable dentro de un contenedor.
 * Detecta si el contenedor es <tbody> y adapta el HTML.
 * @param {HTMLElement} container - elemento donde mostrar el error
 */
function showNetworkError(container) {
  if (!container) return;

  const errorHtml = `
    <div class="network-error-state" style="
      display:flex; flex-direction:column; align-items:center; justify-content:center;
      padding:48px 24px; gap:16px; text-align:center;
    ">
      <div style="
        width:56px; height:56px; border-radius:50%;
        background:var(--danger-bg); display:flex; align-items:center; justify-content:center;
      ">
        <svg width="28" height="28" viewBox="0 0 24 24" fill="none"
          stroke="var(--danger)" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">
          <line x1="1" y1="1" x2="23" y2="23"/>
          <path d="M16.72 11.06A10.94 10.94 0 0 1 19 12.55"/>
          <path d="M5 12.55a10.94 10.94 0 0 1 5.17-2.39"/>
          <path d="M10.71 5.05A16 16 0 0 1 22.56 9"/>
          <path d="M1.42 9a15.91 15.91 0 0 1 4.7-2.88"/>
          <path d="M8.53 16.11a6 6 0 0 1 6.95 0"/>
          <line x1="12" y1="20" x2="12.01" y2="20"/>
        </svg>
      </div>
      <div>
        <p style="font-size:15px; font-weight:600; color:var(--text-1); margin:0 0 6px;">
          No se pudo conectar al servidor
        </p>
        <p style="font-size:13px; color:var(--text-2); margin:0;">
          Verifica tu conexión a internet e intenta nuevamente.
        </p>
      </div>
      <button class="btn btn-primary btn-sm" onclick="location.reload()">
        Reintentar
      </button>
    </div>`;

  if (container.tagName === 'TBODY') {
    // Detectar colspan del primer <th> padre si existe
    const table = container.closest('table');
    const colCount = table ? table.querySelectorAll('thead th').length || 10 : 10;
    container.innerHTML = `<tr><td colspan="${colCount}" style="padding:0;">${errorHtml}</td></tr>`;
  } else {
    container.innerHTML = errorHtml;
  }
}

/**
 * Guarda un timer que, si el spinner sigue visible tras timeoutMs,
 * oculta el spinner y muestra el error de red en containerId.
 * @param {string} spinnerId  - ID del elemento que contiene el spinner
 * @param {string} containerId - ID del elemento donde mostrar el error
 * @param {number} timeoutMs
 * @returns {number} timer ID (para cancelar con clearTimeout si carga a tiempo)
 */
function watchLoadingTimeout(spinnerId, containerId, timeoutMs = 10000) {
  return setTimeout(() => {
    const spinner = document.getElementById(spinnerId);
    if (spinner && spinner.querySelector('.loading-overlay, .spinner')) {
      const container = document.getElementById(containerId);
      if (container) showNetworkError(container);
    }
  }, timeoutMs);
}


// ── Exponer todas las utilidades ──
Object.assign(window.MAINTEN, {
  // Moneda
  formatCLP, parseCLP,
  // Fechas
  formatDate, formatDateLong, formatDateShort, formatDateTime, toISODate, today, daysBetween, relativeDays,
  // Números
  formatHours, formatPercent, semaphoreClass, semaphoreColor,
  // Toasts
  showToast,
  // Modals
  openModal, closeModal, setupModalClose, confirmDialog,
  // Badges
  badgeEstadoActivo, badgeCriticidad, badgeEstadoOT, badgePrioridad, badgeTipoMantenimiento,
  // Helpers
  escapeHtml, debounce, uuid,
  loadSedes, loadTiposActivo, loadFrecuencias, loadTecnicos,
  populateSelect, downloadCSV, triggerDownload,
  // Init
  initPage,
  // Red
  supabaseQuery, showNetworkError, watchLoadingTimeout,
});
