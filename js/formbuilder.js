// ============================================================
//  MANTIA CMMS — Form Builder
//  Constructor de formularios personalizables para planes y OTs.
//
//  Tipos de campo soportados:
//    check     → casilla de verificación (checklist clásico)
//    texto     → respuesta corta
//    parrafo   → respuesta larga (textarea)
//    numero    → valor numérico (lecturas, mediciones)
//    seleccion → lista desplegable con opciones definidas
//    fecha     → selector de fecha
//
//  Modelo de datos (columna jsonb `checklist` — retrocompatible:
//  ítems sin `tipo` se tratan como 'check'):
//    { id, tipo, texto, requerido, requiere_foto, opciones: [] }
//
//  Respuesta al completar (jsonb `checklist_completado`):
//    { id, tipo, texto, requerido, completado, valor, fotos: [] }
// ============================================================

window.MAINTEN = window.MAINTEN || {};

(function () {
  'use strict';

  const esc = (s) => {
    if (s == null) return '';
    const d = document.createElement('div');
    d.textContent = String(s);
    return d.innerHTML;
  };

  const FIELD_TYPES = {
    check:     { label: 'Casilla',   icon: '<polyline points="20 6 9 17 4 12"/>' },
    texto:     { label: 'Texto',     icon: '<line x1="4" y1="7" x2="20" y2="7"/><line x1="4" y1="12" x2="14" y2="12"/>' },
    parrafo:   { label: 'Párrafo',   icon: '<line x1="4" y1="6" x2="20" y2="6"/><line x1="4" y1="11" x2="20" y2="11"/><line x1="4" y1="16" x2="12" y2="16"/>' },
    numero:    { label: 'Número',    icon: '<path d="M4 9h16M4 15h16M10 3L8 21M16 3l-2 18"/>' },
    seleccion: { label: 'Lista',     icon: '<polyline points="6 9 12 15 18 9"/>' },
    fecha:     { label: 'Fecha',     icon: '<rect x="3" y="4" width="18" height="18" rx="2"/><line x1="16" y1="2" x2="16" y2="6"/><line x1="8" y1="2" x2="8" y2="6"/><line x1="3" y1="10" x2="21" y2="10"/>' },
  };

  function typeIcon(tipo, size = 13) {
    const t = FIELD_TYPES[tipo] || FIELD_TYPES.check;
    return `<svg width="${size}" height="${size}" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round">${t.icon}</svg>`;
  }

  function normalizeItem(raw, idx) {
    if (typeof raw === 'string') {
      return { id: idx + 1, tipo: 'check', texto: raw, requerido: false, requiere_foto: false, opciones: [] };
    }
    return {
      id:            raw.id != null ? raw.id : idx + 1,
      tipo:          FIELD_TYPES[raw.tipo] ? raw.tipo : 'check',
      texto:         raw.texto || '',
      requerido:     !!raw.requerido,
      requiere_foto: !!raw.requiere_foto,
      opciones:      Array.isArray(raw.opciones) ? raw.opciones.filter(Boolean) : [],
    };
  }

  function normalizeList(list) {
    if (typeof list === 'string') { try { list = JSON.parse(list); } catch (e) { list = []; } }
    if (!Array.isArray(list)) list = [];
    return list.map(normalizeItem);
  }

  // ════════════════════════════════════════════
  //  BUILDER — edición de la definición del formulario
  // ════════════════════════════════════════════

  /**
   * Crea un builder dentro de `container`.
   * Retorna { getItems, setItems, destroy }.
   */
  function createBuilder(container, initialItems = []) {
    if (typeof container === 'string') container = document.getElementById(container);
    let items = normalizeList(initialItems);
    let uid = 0;
    items.forEach(it => { it._k = ++uid; });

    function addItem(tipo) {
      const item = { _k: ++uid, id: crypto.randomUUID ? crypto.randomUUID() : String(Date.now() + uid), tipo, texto: '', requerido: false, requiere_foto: false, opciones: tipo === 'seleccion' ? ['', ''] : [] };
      items.push(item);
      render();
      const inp = container.querySelector(`[data-fb-label="${item._k}"]`);
      if (inp) inp.focus();
    }

    function removeItem(k) {
      items = items.filter(it => it._k !== k);
      render();
    }

    function moveItem(k, dir) {
      const i = items.findIndex(it => it._k === k);
      const j = i + dir;
      if (i < 0 || j < 0 || j >= items.length) return;
      [items[i], items[j]] = [items[j], items[i]];
      render();
    }

    function addOpcion(k) {
      const it = items.find(x => x._k === k);
      if (it) { it.opciones.push(''); render(); }
    }

    function removeOpcion(k, oi) {
      const it = items.find(x => x._k === k);
      if (it) { it.opciones.splice(oi, 1); render(); }
    }

    function syncFromDOM() {
      items.forEach(it => {
        const lbl = container.querySelector(`[data-fb-label="${it._k}"]`);
        if (lbl) it.texto = lbl.value;
        const req = container.querySelector(`[data-fb-req="${it._k}"]`);
        if (req) it.requerido = req.checked;
        const foto = container.querySelector(`[data-fb-foto="${it._k}"]`);
        if (foto) it.requiere_foto = foto.checked;
        container.querySelectorAll(`[data-fb-opt="${it._k}"]`).forEach((optInp, oi) => {
          it.opciones[oi] = optInp.value;
        });
      });
    }

    function render() {
      const addBtns = Object.entries(FIELD_TYPES).map(([tipo, t]) => `
        <button type="button" class="fb-add-btn" data-fb-add="${tipo}" title="Agregar campo: ${t.label}">
          ${typeIcon(tipo)} ${t.label}
        </button>`).join('');

      const rows = items.map((it, i) => {
        const t = FIELD_TYPES[it.tipo];
        const placeholder = {
          check:     'Ej: Verificar nivel de aceite',
          texto:     'Ej: Marca y modelo del repuesto usado',
          parrafo:   'Ej: Observaciones generales del equipo',
          numero:    'Ej: Presión medida (bar)',
          seleccion: 'Ej: Estado del rodamiento',
          fecha:     'Ej: Fecha de próxima calibración',
        }[it.tipo];

        const opcionesHTML = it.tipo === 'seleccion' ? `
          <div class="fb-options">
            ${it.opciones.map((op, oi) => `
              <div class="fb-option-row">
                <span class="fb-option-dot"></span>
                <input type="text" data-fb-opt="${it._k}" value="${esc(op)}" placeholder="Opción ${oi + 1}">
                <button type="button" class="fb-icon-btn" data-fb-delopt="${it._k}:${oi}" title="Quitar opción" ${it.opciones.length <= 2 ? 'disabled' : ''}>
                  <svg viewBox="0 0 24 24" width="13" height="13" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round"><line x1="18" y1="6" x2="6" y2="18"/><line x1="6" y1="6" x2="18" y2="18"/></svg>
                </button>
              </div>`).join('')}
            <button type="button" class="fb-add-option" data-fb-addopt="${it._k}">+ Agregar opción</button>
          </div>` : '';

        return `
        <div class="fb-item">
          <div class="fb-item-head">
            <span class="fb-item-num">${i + 1}</span>
            <span class="fb-type-chip">${typeIcon(it.tipo)} ${t.label}</span>
            <input type="text" class="fb-label-input" data-fb-label="${it._k}" value="${esc(it.texto)}"
              placeholder="${placeholder}" maxlength="200">
            <div class="fb-item-actions">
              <button type="button" class="fb-icon-btn" data-fb-up="${it._k}" title="Subir" ${i === 0 ? 'disabled' : ''}>
                <svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 15 12 9 6 15"/></svg>
              </button>
              <button type="button" class="fb-icon-btn" data-fb-down="${it._k}" title="Bajar" ${i === items.length - 1 ? 'disabled' : ''}>
                <svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="6 9 12 15 18 9"/></svg>
              </button>
              <button type="button" class="fb-icon-btn fb-icon-danger" data-fb-del="${it._k}" title="Eliminar campo">
                <svg viewBox="0 0 24 24" width="14" height="14" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><polyline points="3 6 5 6 21 6"/><path d="M19 6l-1 14a2 2 0 0 1-2 2H8a2 2 0 0 1-2-2L5 6"/></svg>
              </button>
            </div>
          </div>
          ${opcionesHTML}
          <div class="fb-item-foot">
            <label class="fb-toggle">
              <input type="checkbox" data-fb-req="${it._k}" ${it.requerido ? 'checked' : ''}>
              Obligatorio
            </label>
            ${it.tipo === 'check' ? `
            <label class="fb-toggle">
              <input type="checkbox" data-fb-foto="${it._k}" ${it.requiere_foto ? 'checked' : ''}>
              <svg width="12" height="12" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2" stroke-linecap="round" stroke-linejoin="round"><rect x="3" y="3" width="18" height="18" rx="2"/><circle cx="8.5" cy="8.5" r="1.5"/><polyline points="21 15 16 10 5 21"/></svg>
              Foto de evidencia
            </label>` : ''}
          </div>
        </div>`;
      }).join('');

      container.innerHTML = `
        ${items.length ? `<div class="fb-list">${rows}</div>`
          : '<div class="fb-empty">Sin campos aún. Agrega campos al formulario con los botones de abajo.</div>'}
        <div class="fb-add-row">${addBtns}</div>`;
    }

    // Delegación de eventos (sobrevive a los re-render)
    function onClick(e) {
      const t = e.target.closest('[data-fb-add],[data-fb-del],[data-fb-up],[data-fb-down],[data-fb-addopt],[data-fb-delopt]');
      if (!t) return;
      syncFromDOM();
      if (t.dataset.fbAdd)    addItem(t.dataset.fbAdd);
      if (t.dataset.fbDel)    removeItem(Number(t.dataset.fbDel));
      if (t.dataset.fbUp)     moveItem(Number(t.dataset.fbUp), -1);
      if (t.dataset.fbDown)   moveItem(Number(t.dataset.fbDown), 1);
      if (t.dataset.fbAddopt) addOpcion(Number(t.dataset.fbAddopt));
      if (t.dataset.fbDelopt) {
        const [k, oi] = t.dataset.fbDelopt.split(':');
        removeOpcion(Number(k), Number(oi));
      }
    }
    container.addEventListener('click', onClick);

    render();

    return {
      getItems() {
        syncFromDOM();
        return items
          .filter(it => (it.texto || '').trim())
          .map(({ _k, ...it }) => ({
            ...it,
            texto: it.texto.trim(),
            opciones: it.tipo === 'seleccion' ? it.opciones.map(o => o.trim()).filter(Boolean) : undefined,
            requiere_foto: it.tipo === 'check' ? it.requiere_foto : false,
          }));
      },
      setItems(list) {
        items = normalizeList(list);
        items.forEach(it => { it._k = ++uid; });
        render();
      },
      destroy() { container.removeEventListener('click', onClick); container.innerHTML = ''; },
    };
  }

  // ════════════════════════════════════════════
  //  FILL — render de campos para completar una OT
  // ════════════════════════════════════════════

  /**
   * Renderiza los campos a completar.
   * @param {HTMLElement|string} container
   * @param {Array} rawItems - definición (checklist_snapshot)
   * @param {Object} opts - { idPrefix, extraHTML: (item, i) => html }
   */
  function renderFill(container, rawItems, opts = {}) {
    if (typeof container === 'string') container = document.getElementById(container);
    const { idPrefix = 'ff', extraHTML = null } = opts;
    const items = normalizeList(rawItems);

    container.innerHTML = items.map((it, i) => {
      const req = it.requerido ? '<span class="ff-req">*</span>' : '';
      const fid = `${idPrefix}_${i}`;
      let control = '';

      switch (it.tipo) {
        case 'texto':
          control = `<input type="text" class="form-input" id="${fid}" placeholder="Respuesta...">`;
          break;
        case 'parrafo':
          control = `<textarea class="form-textarea" id="${fid}" rows="2" placeholder="Respuesta..."></textarea>`;
          break;
        case 'numero':
          control = `<input type="number" class="form-input" id="${fid}" step="any" placeholder="0">`;
          break;
        case 'seleccion':
          control = `<select class="form-select" id="${fid}">
              <option value="">Seleccionar...</option>
              ${it.opciones.map(op => `<option value="${esc(op)}">${esc(op)}</option>`).join('')}
            </select>`;
          break;
        case 'fecha':
          control = `<input type="date" class="form-input" id="${fid}">`;
          break;
        default: // check
          return `
            <div class="ff-field ff-field-check">
              <label class="ff-check-label" for="${fid}">
                <input type="checkbox" id="${fid}">
                <span>${esc(it.texto)} ${req}
                  ${it.requiere_foto ? '<span class="ff-foto-chip">📷 foto</span>' : ''}
                </span>
              </label>
              ${extraHTML ? extraHTML(it, i) : ''}
            </div>`;
      }

      return `
        <div class="ff-field">
          <label class="ff-label" for="${fid}">
            <span class="ff-type-ico">${typeIcon(it.tipo, 12)}</span>
            ${esc(it.texto)} ${req}
          </label>
          ${control}
        </div>`;
    }).join('');
  }

  /**
   * Recolecta respuestas y valida obligatorios.
   * @returns {{respuestas: Array, faltantes: number[]}}
   */
  function collectFill(rawItems, idPrefix = 'ff') {
    const items = normalizeList(rawItems);
    const faltantes = [];

    const respuestas = items.map((it, i) => {
      const el = document.getElementById(`${idPrefix}_${i}`);
      const base = {
        id: it.id, tipo: it.tipo, texto: it.texto,
        requerido: it.requerido, requiere_foto: it.requiere_foto,
      };
      if (it.tipo === 'check') {
        const completado = el ? el.checked : false;
        if (it.requerido && !completado) faltantes.push(i + 1);
        return { ...base, completado };
      }
      const valor = el ? String(el.value).trim() : '';
      if (it.requerido && !valor) faltantes.push(i + 1);
      return { ...base, valor, completado: !!valor };
    });

    return { respuestas, faltantes };
  }

  // ════════════════════════════════════════════
  //  READ-ONLY — vista de detalle (plan / OT)
  // ════════════════════════════════════════════

  function renderReadOnly(rawItems) {
    const items = normalizeList(rawItems);
    if (!items.length) {
      return '<p class="text-xs text-muted" style="padding:8px 0;">Sin campos definidos en el formulario.</p>';
    }
    return `<ul class="ff-readonly">
      ${items.map((it, i) => `
        <li class="ff-readonly-item">
          <span class="ff-readonly-num">${i + 1}</span>
          <div class="ff-readonly-body">
            <div class="ff-readonly-text">${esc(it.texto)}</div>
            <div class="ff-readonly-badges">
              <span class="ff-badge ff-badge-type">${typeIcon(it.tipo, 11)} ${FIELD_TYPES[it.tipo].label}</span>
              ${it.tipo === 'seleccion' && it.opciones.length ? `<span class="ff-badge">${it.opciones.map(esc).join(' · ')}</span>` : ''}
              ${it.requerido ? '<span class="ff-badge ff-badge-req">Obligatorio</span>' : ''}
              ${it.requiere_foto ? '<span class="ff-badge ff-badge-foto">📷 Requiere foto</span>' : ''}
            </div>
          </div>
        </li>`).join('')}
    </ul>`;
  }

  /**
   * Vista de respuestas ya completadas (checklist_completado).
   */
  function renderRespuestas(rawRespuestas) {
    let list = rawRespuestas;
    if (typeof list === 'string') { try { list = JSON.parse(list); } catch (e) { list = []; } }
    if (!Array.isArray(list) || !list.length) return '';

    return `<ul class="ff-readonly">
      ${list.map((r, i) => {
        const tipo = FIELD_TYPES[r.tipo] ? r.tipo : 'check';
        let valorHTML;
        if (tipo === 'check') {
          valorHTML = r.completado
            ? '<span class="ff-answer ff-answer-ok">✓ Completado</span>'
            : '<span class="ff-answer ff-answer-no">✗ No realizado</span>';
        } else {
          valorHTML = r.valor
            ? `<span class="ff-answer">${esc(r.valor)}</span>`
            : '<span class="ff-answer ff-answer-no">Sin respuesta</span>';
        }
        const fotos = Array.isArray(r.fotos) && r.fotos.length
          ? `<div class="ff-answer-fotos">${r.fotos.map(f => `<a href="${esc(f.url)}" target="_blank" rel="noopener"><img src="${esc(f.url)}" alt="Evidencia"></a>`).join('')}</div>`
          : '';
        return `
        <li class="ff-readonly-item">
          <span class="ff-readonly-num">${i + 1}</span>
          <div class="ff-readonly-body">
            <div class="ff-readonly-text">${esc(r.texto)}</div>
            <div style="margin-top:3px;">${valorHTML}</div>
            ${fotos}
          </div>
        </li>`;
      }).join('')}
    </ul>`;
  }

  // ── Exponer ──
  window.MAINTEN.FormBuilder = {
    FIELD_TYPES,
    normalizeList,
    create: createBuilder,
    renderFill,
    collectFill,
    renderReadOnly,
    renderRespuestas,
  };
})();
