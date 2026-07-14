-- ============================================================
--  MANTIA CMMS — Datos de ejemplo
--  SOLO para desarrollo/demo. NO ejecutar en producción.
--  Requiere que database/schema.sql ya haya sido ejecutado.
--
--  Contenido: 1 empresa, 3 sedes, 19 tipos de activo, 89 activos,
--  10 órdenes de trabajo y 15 registros de mantenimiento.
--
--  NOTA sobre tecnico_id: registros_mantenimiento.tecnico_id es
--  NOT NULL. Si todavía no hay ningún perfil en la empresa (aún
--  no creaste tu primer usuario admin), la sección 5 fallará.
--  Crea al menos un usuario primero, o ejecuta la sección 5 con
--  el rol service_role de Supabase.
-- ============================================================


-- ─────────────────────────────────────────────────────────────
-- 1. EMPRESA Y SEDES DEMO
-- ─────────────────────────────────────────────────────────────
INSERT INTO empresas (id, nombre, rut) VALUES
  ('11111111-0000-0000-0000-000000000001', 'Demo SpA', '76.000.001-K');

INSERT INTO sedes (id, empresa_id, nombre, direccion, ciudad) VALUES
  ('22222222-0000-0000-0000-000000000001', '11111111-0000-0000-0000-000000000001', 'Casa Matriz',    'Av. Providencia 1234', 'Santiago'),
  ('22222222-0000-0000-0000-000000000002', '11111111-0000-0000-0000-000000000001', 'Sucursal Norte', 'Av. Recoleta 456',     'Santiago'),
  ('22222222-0000-0000-0000-000000000003', '11111111-0000-0000-0000-000000000001', 'Planta Sur',     'Ruta 5 Sur Km 12',     'Rancagua');


-- ─────────────────────────────────────────────────────────────
-- 2. TIPOS DE ACTIVO
--    Cubre las 6 categorías/especialidades del sistema
--    (ver schema.sql: tipos_activo.categoria).
-- ─────────────────────────────────────────────────────────────
INSERT INTO tipos_activo (empresa_id, nombre, icono, categoria) VALUES
  ('11111111-0000-0000-0000-000000000001', 'Ascensor',             'arrow-up',        'Transporte Vertical'),
  ('11111111-0000-0000-0000-000000000001', 'Bomba',                'droplets',        'Sanitario'),
  ('11111111-0000-0000-0000-000000000001', 'Cisterna',             'droplet',         'Sanitario'),
  ('11111111-0000-0000-0000-000000000001', 'Grupo de Presión',     'gauge',           'Sanitario'),
  ('11111111-0000-0000-0000-000000000001', 'Caldera',              'flame',           'Sanitario'),
  ('11111111-0000-0000-0000-000000000001', 'Tablero Eléctrico',    'zap',             'Eléctrico'),
  ('11111111-0000-0000-0000-000000000001', 'Generador',            'battery',         'Eléctrico'),
  ('11111111-0000-0000-0000-000000000001', 'UPS',                  'battery-charging','Eléctrico'),
  ('11111111-0000-0000-0000-000000000001', 'Transformador',        'plug-zap',        'Eléctrico'),
  ('11111111-0000-0000-0000-000000000001', 'Luminaria Emergencia', 'lightbulb',       'Eléctrico'),
  ('11111111-0000-0000-0000-000000000001', 'Aire Acondicionado',   'wind',            'Climatización'),
  ('11111111-0000-0000-0000-000000000001', 'Compresor',            'fan',             'Climatización'),
  ('11111111-0000-0000-0000-000000000001', 'Motobomba CI',         'droplets',        'Redes de Incendio'),
  ('11111111-0000-0000-0000-000000000001', 'Extintor',             'shield-alert',    'Redes de Incendio'),
  ('11111111-0000-0000-0000-000000000001', 'Portón Automático',    'door-open',       'Infraestructura'),
  ('11111111-0000-0000-0000-000000000001', 'Puerta Cortafuego',    'door-closed',     'Infraestructura'),
  ('11111111-0000-0000-0000-000000000001', 'Sistema de Seguridad', 'camera',          'Infraestructura'),
  ('11111111-0000-0000-0000-000000000001', 'Planta de Tratamiento','droplets',        'Infraestructura'),
  ('11111111-0000-0000-0000-000000000001', 'Sistema de Riego',     'droplets',        'Infraestructura');


-- ─────────────────────────────────────────────────────────────
-- 3. ACTIVOS (89)
--    Distribuidos alternadamente entre Casa Matriz y Sucursal
--    Norte. Incluye proveedor y especialidad para poder probar
--    filtros, import Excel y reportes por proveedor.
-- ─────────────────────────────────────────────────────────────
WITH
  e  AS (SELECT id FROM empresas LIMIT 1),
  s1 AS (SELECT id FROM sedes WHERE empresa_id = (SELECT id FROM e) ORDER BY nombre LIMIT 1),
  s2 AS (SELECT id FROM sedes WHERE empresa_id = (SELECT id FROM e) ORDER BY nombre LIMIT 1 OFFSET 1),
  t  AS (SELECT id, nombre FROM tipos_activo WHERE empresa_id = (SELECT id FROM e))
INSERT INTO activos (
  id, empresa_id, sede_id, tipo_activo_id, frecuencia_id,
  codigo, nombre, area, criticidad, estado,
  especialidad, proveedor, activo_en_plan,
  qr_url, created_at
)
SELECT
  gen_random_uuid(),
  (SELECT id FROM e),
  CASE WHEN v.s = 1 THEN (SELECT id FROM s1) ELSE COALESCE((SELECT id FROM s2),(SELECT id FROM s1)) END,
  (SELECT id FROM t WHERE nombre = v.tipo LIMIT 1),
  v.f,
  v.cod, v.nom, v.area, v.crit::criticidad_activo, 'Activo',
  v.esp, v.prov, true,
  'https://mantia.pages.dev/activos.html#activo=' || v.cod,
  NOW() - (random() * interval '300 days')
FROM (VALUES
  -- Transporte Vertical (8)
  (1,'ASC-0001','Ascensor Principal Edificio A',     'Ascensor',           4,'Núcleo Circulación Piso 1-12','Alta', 'Transporte Vertical','Ascensores del Pacífico Ltda'),
  (2,'ASC-0002','Ascensor Servicio Edificio A',      'Ascensor',           4,'Núcleo Circulación Piso 1-12','Alta', 'Transporte Vertical','Ascensores del Pacífico Ltda'),
  (1,'ASC-0003','Ascensor Principal Edificio B',     'Ascensor',           4,'Núcleo Circulación Edificio B','Alta','Transporte Vertical','Ascensores del Pacífico Ltda'),
  (2,'ASC-0004','Ascensor Servicio Edificio B',      'Ascensor',           4,'Núcleo Circulación Edificio B','Alta','Transporte Vertical','Ascensores del Pacífico Ltda'),
  (1,'ASC-0005','Montacarga Área Logística',         'Ascensor',           4,'Bodega Nivel 1',             'Alta', 'Transporte Vertical','Ascensores del Pacífico Ltda'),
  (2,'ASC-0006','Ascensor Hall de Visitas',          'Ascensor',           4,'Hall de Entrada',            'Alta', 'Transporte Vertical','Ascensores del Pacífico Ltda'),
  (1,'ASC-0007','Ascensor Estacionamiento',          'Ascensor',           4,'Estacionamiento Subterráneo','Media','Transporte Vertical','Ascensores del Pacífico Ltda'),
  (2,'ASC-0008','Silla Salvaescaleras Acceso',       'Ascensor',           8,'Acceso Principal',           'Baja', 'Transporte Vertical','Ascensores del Pacífico Ltda'),
  -- Sanitario - Bombas (8)
  (1,'BOM-0001','Bomba Agua Potable Primaria',       'Bomba',              4,'Sala de Bombas Subterráneo', 'Alta', 'Sanitario',          'Sanitec Chile SpA'),
  (2,'BOM-0002','Bomba Agua Potable Secundaria',     'Bomba',              4,'Sala de Bombas Subterráneo', 'Alta', 'Sanitario',          'Sanitec Chile SpA'),
  (1,'BOM-0003','Bomba Retorno Agua Caliente 1',     'Bomba',              4,'Sala de Bombas Piso 6',      'Media','Sanitario',          'Sanitec Chile SpA'),
  (2,'BOM-0004','Bomba Retorno Agua Caliente 2',     'Bomba',              4,'Sala de Bombas Piso 6',      'Media','Sanitario',          'Sanitec Chile SpA'),
  (1,'BOM-0005','Bomba Impulso Riego Exterior',      'Bomba',              5,'Sala de Bombas Exterior',    'Baja', 'Sanitario',          'Sanitec Chile SpA'),
  (2,'BOM-0006','Bomba Sumidero Estacionamiento A',  'Bomba',              4,'Estacionamiento Subterráneo','Alta', 'Sanitario',          'Sanitec Chile SpA'),
  (1,'BOM-0007','Bomba Sumidero Estacionamiento B',  'Bomba',              4,'Estacionamiento Subterráneo','Alta', 'Sanitario',          'Sanitec Chile SpA'),
  (2,'BOM-0008','Bomba Trasvase Cisterna Alta',      'Bomba',              4,'Techo Piso 12',              'Alta', 'Sanitario',          'Sanitec Chile SpA'),
  -- Sanitario - Cisternas y Grupos (6)
  (1,'CIS-0001','Cisterna Agua Potable Principal',   'Cisterna',           6,'Subterráneo Nivel -2',       'Alta', 'Sanitario',          'Sanitec Chile SpA'),
  (2,'CIS-0002','Estanque Agua Fría Techo',          'Cisterna',           6,'Techo Piso 12',              'Alta', 'Sanitario',          'Sanitec Chile SpA'),
  (1,'CIS-0003','Cisterna Agua Caliente Solar',      'Cisterna',           6,'Techo Piso 12',              'Media','Sanitario',          'Sanitec Chile SpA'),
  (2,'GRP-0001','Grupo de Presión Zona Norte',       'Grupo de Presión',   4,'Sala de Bombas Piso 3',      'Alta', 'Sanitario',          'Sanitec Chile SpA'),
  (1,'GRP-0002','Grupo de Presión Zona Sur',         'Grupo de Presión',   4,'Sala de Bombas Piso 3',      'Alta', 'Sanitario',          'Sanitec Chile SpA'),
  (2,'GRP-0003','Grupo de Presión Zona Central',     'Grupo de Presión',   4,'Sala de Bombas Piso 6',      'Alta', 'Sanitario',          'Sanitec Chile SpA'),
  -- Sanitario - Calderas (4)
  (1,'CAL-0001','Caldera Gas 1 - Agua Caliente',     'Caldera',            4,'Sala de Calderas Subterráneo','Alta','Sanitario',          'Sanitec Chile SpA'),
  (2,'CAL-0002','Caldera Gas 2 - Respaldo',          'Caldera',            4,'Sala de Calderas Subterráneo','Alta','Sanitario',          'Sanitec Chile SpA'),
  (1,'CAL-0003','Caldera Eléctrica Zona Ejecutiva',  'Caldera',            6,'Sala de Calderas Piso 8',    'Media','Sanitario',          'Sanitec Chile SpA'),
  (2,'CAL-0004','Intercambiador de Calor ACS',       'Caldera',            6,'Sala de Calderas Subterráneo','Alta','Sanitario',          'Sanitec Chile SpA'),
  -- Eléctrico - Tableros (8)
  (1,'TAB-0001','Tablero General Baja Tensión A',    'Tablero Eléctrico',  6,'Sala Eléctrica Subterráneo', 'Alta', 'Eléctrico',          'TecnoElec SpA'),
  (2,'TAB-0002','Tablero General Baja Tensión B',    'Tablero Eléctrico',  6,'Sala Eléctrica Subterráneo', 'Alta', 'Eléctrico',          'TecnoElec SpA'),
  (1,'TAB-0003','Tablero Distribución Piso 1-4',     'Tablero Eléctrico',  6,'Ducto Eléctrico Piso 2',     'Media','Eléctrico',          'TecnoElec SpA'),
  (2,'TAB-0004','Tablero Distribución Piso 5-8',     'Tablero Eléctrico',  6,'Ducto Eléctrico Piso 6',     'Media','Eléctrico',          'TecnoElec SpA'),
  (1,'TAB-0005','Tablero Distribución Piso 9-12',    'Tablero Eléctrico',  6,'Ducto Eléctrico Piso 10',    'Media','Eléctrico',          'TecnoElec SpA'),
  (2,'TAB-0006','Tablero Iluminación Exterior',      'Tablero Eléctrico',  6,'Sala Eléctrica Piso 1',      'Baja', 'Eléctrico',          'TecnoElec SpA'),
  (1,'TAB-0007','Tablero Fuerza Sala de Máquinas',   'Tablero Eléctrico',  6,'Sala de Máquinas Piso 12',   'Alta', 'Eléctrico',          'TecnoElec SpA'),
  (2,'TAB-0008','Tablero Servicios Comunes',         'Tablero Eléctrico',  8,'Sala Eléctrica Piso 1',      'Media','Eléctrico',          'TecnoElec SpA'),
  -- Eléctrico - Generadores y UPS (9)
  (1,'GEN-0001','Grupo Electrógeno Principal 250kVA','Generador',          4,'Patio Exterior Norte',        'Alta', 'Eléctrico',          'TecnoElec SpA'),
  (2,'GEN-0002','Grupo Electrógeno Respaldo 100kVA', 'Generador',          4,'Patio Exterior Norte',        'Alta', 'Eléctrico',          'TecnoElec SpA'),
  (1,'GEN-0003','Generador Emergencia CI',           'Generador',          4,'Sala de Máquinas Subterráneo','Alta', 'Eléctrico',          'TecnoElec SpA'),
  (2,'GEN-0004','Generador Portátil 15kVA',          'Generador',          8,'Bodega Mantenimiento',        'Baja', 'Eléctrico',          'TecnoElec SpA'),
  (1,'UPS-0001','UPS Sala de Servidores 10kVA',      'UPS',                6,'Sala TI Piso 5',              'Alta', 'Eléctrico',          'TecnoElec SpA'),
  (2,'UPS-0002','UPS Central Telefónica 3kVA',       'UPS',                6,'Sala TI Piso 5',              'Alta', 'Eléctrico',          'TecnoElec SpA'),
  (1,'UPS-0003','UPS Sistema CI 5kVA',               'UPS',                6,'Sala Central CI Subterráneo', 'Alta', 'Eléctrico',          'TecnoElec SpA'),
  (2,'UPS-0004','UPS Control Accesos 1kVA',          'UPS',                6,'Sala TI Piso 1',              'Media','Eléctrico',          'TecnoElec SpA'),
  (1,'UPS-0005','UPS CCTV 2kVA',                    'UPS',                6,'Sala TI Piso 1',              'Media','Eléctrico',          'TecnoElec SpA'),
  -- Eléctrico - Transformadores y Luminarias (5)
  (2,'TRF-0001','Transformador AT/BT 630kVA',        'Transformador',      8,'Sala Eléctrica Subterráneo', 'Alta', 'Eléctrico',          'TecnoElec SpA'),
  (1,'TRF-0002','Transformador BT 250kVA Respaldo',  'Transformador',      8,'Sala Eléctrica Subterráneo', 'Alta', 'Eléctrico',          'TecnoElec SpA'),
  (2,'TRF-0003','Transformador Aislación Piso 3',    'Transformador',      6,'Sala Eléctrica Piso 3',      'Alta', 'Eléctrico',          'TecnoElec SpA'),
  (1,'LUM-0001','Luminarias Emergencia Zona A',      'Luminaria Emergencia',4,'Pasillos Piso 1-6',         'Alta', 'Eléctrico',          'TecnoElec SpA'),
  (2,'LUM-0002','Luminarias Emergencia Zona B',      'Luminaria Emergencia',4,'Pasillos Piso 7-12',        'Alta', 'Eléctrico',          'TecnoElec SpA'),
  -- Climatización (20)
  (1,'ACU-0001','Aire Acondicionado Sala Reuniones 1','Aire Acondicionado', 4,'Sala Reuniones Piso 1',     'Media','Climatización',       'ClimaTec Chile SpA'),
  (2,'ACU-0002','Aire Acondicionado Sala Reuniones 2','Aire Acondicionado', 4,'Sala Reuniones Piso 2',     'Media','Climatización',       'ClimaTec Chile SpA'),
  (1,'ACU-0003','Aire Acondicionado Zona Gerencial', 'Aire Acondicionado', 4,'Piso 8 - Zona Gerencial',   'Alta', 'Climatización',       'ClimaTec Chile SpA'),
  (2,'ACU-0004','Aire Acondicionado Sala TI',        'Aire Acondicionado', 4,'Sala TI Piso 5',            'Alta', 'Climatización',       'ClimaTec Chile SpA'),
  (1,'ACU-0005','Aire Acondicionado Atención Público','Aire Acondicionado', 4,'Hall Piso 1',               'Media','Climatización',       'ClimaTec Chile SpA'),
  (2,'ACU-0006','Aire Acondicionado Bodega',         'Aire Acondicionado', 6,'Bodega Piso 1',             'Baja', 'Climatización',       'ClimaTec Chile SpA'),
  (1,'ACU-0007','Fancoil Piso 3 Norte',              'Aire Acondicionado', 4,'Oficinas Piso 3',           'Media','Climatización',       'ClimaTec Chile SpA'),
  (2,'ACU-0008','Fancoil Piso 3 Sur',               'Aire Acondicionado', 4,'Oficinas Piso 3',           'Media','Climatización',       'ClimaTec Chile SpA'),
  (1,'ACU-0009','Fancoil Piso 4 Norte',              'Aire Acondicionado', 4,'Oficinas Piso 4',           'Media','Climatización',       'ClimaTec Chile SpA'),
  (2,'ACU-0010','Fancoil Piso 4 Sur',               'Aire Acondicionado', 4,'Oficinas Piso 4',           'Media','Climatización',       'ClimaTec Chile SpA'),
  (1,'COM-0001','Compresor Scroll 15HP Zona Norte',  'Compresor',          4,'Sala de Máquinas Techo',    'Alta', 'Climatización',       'ClimaTec Chile SpA'),
  (2,'COM-0002','Compresor Scroll 10HP Zona Sur',    'Compresor',          4,'Sala de Máquinas Techo',    'Alta', 'Climatización',       'ClimaTec Chile SpA'),
  (1,'COM-0003','Compresor Tornillo 20HP Planta',    'Compresor',          4,'Sala de Máquinas Subterráneo','Alta','Climatización',      'ClimaTec Chile SpA'),
  (2,'COM-0004','Compresor Respaldo 10HP',           'Compresor',          4,'Sala de Máquinas Techo',    'Media','Climatización',       'ClimaTec Chile SpA'),
  (1,'MAA-0001','Manejadora Aire Zona Piso 1-3',     'Aire Acondicionado', 4,'Sala de Máquinas Piso 3',   'Alta', 'Climatización',       'ClimaTec Chile SpA'),
  (2,'MAA-0002','Manejadora Aire Zona Piso 4-6',     'Aire Acondicionado', 4,'Sala de Máquinas Piso 6',   'Alta', 'Climatización',       'ClimaTec Chile SpA'),
  (1,'MAA-0003','Manejadora Aire Zona Piso 7-9',     'Aire Acondicionado', 4,'Sala de Máquinas Piso 9',   'Alta', 'Climatización',       'ClimaTec Chile SpA'),
  (2,'MAA-0004','Manejadora Aire Zona Piso 10-12',   'Aire Acondicionado', 4,'Sala de Máquinas Techo',    'Alta', 'Climatización',       'ClimaTec Chile SpA'),
  (1,'TOR-0001','Torre de Enfriamiento 1 - 45TR',    'Aire Acondicionado', 4,'Techo Piso 12',             'Alta', 'Climatización',       'ClimaTec Chile SpA'),
  (2,'TOR-0002','Torre de Enfriamiento 2 - 30TR',    'Aire Acondicionado', 4,'Techo Piso 12',             'Alta', 'Climatización',       'ClimaTec Chile SpA'),
  -- Redes de Incendio (14)
  (1,'MCI-0001','Motobomba CI Diésel Principal',     'Motobomba CI',       4,'Sala Bombas CI Subterráneo', 'Alta', 'Redes de Incendio',   'ProtecFire Ltda'),
  (2,'MCI-0002','Motobomba CI Eléctrica Respaldo',   'Motobomba CI',       4,'Sala Bombas CI Subterráneo', 'Alta', 'Redes de Incendio',   'ProtecFire Ltda'),
  (1,'EXT-0001','Extintores PQS Zona A - Piso 1-3',  'Extintor',           8,'Pasillos Piso 1-3',          'Media','Redes de Incendio',   'ProtecFire Ltda'),
  (2,'EXT-0002','Extintores PQS Zona B - Piso 4-6',  'Extintor',           8,'Pasillos Piso 4-6',          'Media','Redes de Incendio',   'ProtecFire Ltda'),
  (1,'EXT-0003','Extintores PQS Zona C - Piso 7-9',  'Extintor',           8,'Pasillos Piso 7-9',          'Media','Redes de Incendio',   'ProtecFire Ltda'),
  (2,'EXT-0004','Extintores PQS Zona D - Piso 10-12','Extintor',           8,'Pasillos Piso 10-12',        'Media','Redes de Incendio',   'ProtecFire Ltda'),
  (1,'EXT-0005','Extintores CO2 Sala TI',            'Extintor',           8,'Sala TI Piso 5',             'Alta', 'Redes de Incendio',   'ProtecFire Ltda'),
  (2,'EXT-0006','Extintores CO2 Sala Eléctrica',     'Extintor',           8,'Sala Eléctrica Subterráneo', 'Alta', 'Redes de Incendio',   'ProtecFire Ltda'),
  (1,'ROC-0001','Red Rociadores Zona A - Piso 1-4',  'Extintor',           8,'Piso 1-4',                   'Alta', 'Redes de Incendio',   'ProtecFire Ltda'),
  (2,'ROC-0002','Red Rociadores Zona B - Piso 5-8',  'Extintor',           8,'Piso 5-8',                   'Alta', 'Redes de Incendio',   'ProtecFire Ltda'),
  (1,'ROC-0003','Red Rociadores Zona C - Piso 9-12', 'Extintor',           8,'Piso 9-12',                  'Alta', 'Redes de Incendio',   'ProtecFire Ltda'),
  (2,'ROC-0004','Red Rociadores Estacionamiento',    'Extintor',           8,'Estacionamiento Subterráneo','Alta', 'Redes de Incendio',   'ProtecFire Ltda'),
  (1,'CAI-0001','Central Alarma de Incendio',        'Extintor',           6,'Sala de Control Piso 1',     'Alta', 'Redes de Incendio',   'ProtecFire Ltda'),
  (2,'VCI-0001','Válvulas de Control CI',            'Extintor',           8,'Sala Bombas CI Subterráneo', 'Alta', 'Redes de Incendio',   'ProtecFire Ltda'),
  -- Infraestructura (14)
  (1,'POR-0001','Portón Automático Acceso Norte',    'Portón Automático',  4,'Acceso Norte',               'Media','Infraestructura',     'Manttek SA'),
  (2,'POR-0002','Portón Automático Acceso Sur',      'Portón Automático',  4,'Acceso Sur',                 'Media','Infraestructura',     'Manttek SA'),
  (1,'POR-0003','Portón Peatonal Hall Principal',    'Portón Automático',  4,'Hall Principal',             'Baja', 'Infraestructura',     'Manttek SA'),
  (2,'PCT-0001','Puertas Cortafuego Escalera 1',     'Puerta Cortafuego',  6,'Escalera Evacuación A',      'Alta', 'Infraestructura',     'Manttek SA'),
  (1,'PCT-0002','Puertas Cortafuego Escalera 2',     'Puerta Cortafuego',  6,'Escalera Evacuación B',      'Alta', 'Infraestructura',     'Manttek SA'),
  (2,'PCT-0003','Puertas Cortafuego Sala Eléctrica', 'Puerta Cortafuego',  6,'Sala Eléctrica Subterráneo', 'Alta', 'Infraestructura',     'Manttek SA'),
  (1,'SCC-0001','Sistema CCTV 32 Cámaras Interior',  'Sistema de Seguridad',6,'Sala de Control Piso 1',   'Media','Infraestructura',     'Manttek SA'),
  (2,'SCC-0002','Sistema CCTV 16 Cámaras Exterior',  'Sistema de Seguridad',6,'Sala de Control Piso 1',   'Media','Infraestructura',     'Manttek SA'),
  (1,'SCA-0001','Control Acceso Biométrico Principal','Sistema de Seguridad',6,'Acceso Principal Piso 1',  'Media','Infraestructura',     'Manttek SA'),
  (2,'SCA-0002','Control Acceso Estacionamiento',    'Sistema de Seguridad',6,'Estacionamiento Nivel -1',  'Media','Infraestructura',     'Manttek SA'),
  (1,'PTA-0001','Planta Tratamiento Aguas Grises',   'Planta de Tratamiento',4,'Subterráneo Nivel -2',     'Media','Infraestructura',     'Manttek SA'),
  (2,'PTA-0002','Planta Tratamiento Aguas Lluvias',  'Planta de Tratamiento',6,'Patio Exterior',           'Baja', 'Infraestructura',     'Manttek SA'),
  (1,'RIE-0001','Sistema Riego Automatizado Jardines','Sistema de Riego',  4,'Jardines Exteriores',        'Baja', 'Infraestructura',     'Manttek SA'),
  (2,'TEC-0001','Impermeabilización Techumbre',      'Puerta Cortafuego',  9,'Techo Edificio Principal',   'Media','Infraestructura',     'Manttek SA')
) AS v(s, cod, nom, tipo, f, area, crit, esp, prov);


-- ─────────────────────────────────────────────────────────────
-- 4. ÓRDENES DE TRABAJO (10)
--    Numeración OT-DEMO-XXXX para no chocar con las OTs que
--    genera automáticamente el sistema (OT-0001, OT-0002...).
-- ─────────────────────────────────────────────────────────────
WITH
  e   AS (SELECT id FROM empresas LIMIT 1),
  act AS (
    SELECT id, sede_id, codigo
    FROM   activos
    WHERE  empresa_id = (SELECT id FROM e)
  )
INSERT INTO ordenes_trabajo (
  id, empresa_id, sede_id, activo_id, activo_ids,
  numero, tipo, prioridad, estado,
  titulo, descripcion,
  fecha_programada, fecha_vencimiento,
  fecha_completada, completada_con_retraso, dias_retraso,
  periodo_anio, periodo_mes
)
SELECT
  gen_random_uuid(),
  (SELECT id FROM e),
  act.sede_id,
  act.id,
  ARRAY[act.id],
  v.numero,
  v.tipo::tipo_ot,
  v.prioridad::prioridad_ot,
  v.estado::estado_ot,
  v.titulo,
  v.descripcion,
  v.f_prog::date,
  v.f_venc::date,
  -- fecha_completada: 8 días después del inicio programado para OTs Completadas
  CASE WHEN v.estado = 'Completada'
       THEN (v.f_prog::date + interval '8 days')::timestamptz
       ELSE NULL END,
  -- completada_con_retraso: la completamos el día 8, ¿supera el vencimiento?
  CASE WHEN v.estado = 'Completada'
            AND (v.f_prog::date + 8) > v.f_venc::date
       THEN true ELSE false END,
  -- dias_retraso
  CASE
    WHEN v.estado = 'Vencida'
         THEN CURRENT_DATE - v.f_venc::date
    WHEN v.estado = 'Completada'
         AND (v.f_prog::date + 8) > v.f_venc::date
         THEN (v.f_prog::date + 8) - v.f_venc::date
    ELSE NULL
  END,
  EXTRACT(YEAR  FROM v.f_prog::date)::int,
  EXTRACT(MONTH FROM v.f_prog::date)::int
FROM (VALUES
  -- cod_activo | numero | tipo | prioridad | estado | titulo | descripcion | f_prog | f_venc
  (
    'BOM-0001', 'OT-DEMO-0001', 'Preventiva', 'Alta', 'Pendiente',
    'Mantención mensual — Bomba Agua Potable Primaria',
    'Revisión de presiones, caudales, lubricación de rodamientos y estado del sello mecánico.',
    '2026-06-20', '2026-07-20'
  ),
  (
    'TAB-0001', 'OT-DEMO-0002', 'Preventiva', 'Alta', 'En curso',
    'Revisión termográfica — Tablero General Baja Tensión A',
    'Inspección con cámara termográfica, ajuste de conexiones y verificación de protecciones térmicas.',
    '2026-06-01', '2026-06-30'
  ),
  (
    'ACU-0003', 'OT-DEMO-0003', 'Preventiva', 'Media', 'Completada',
    'Mantención trimestral — Aire Acondicionado Zona Gerencial',
    'Limpieza de filtros de retorno, revisión de compresor y verificación de carga de refrigerante R-410A.',
    '2026-05-01', '2026-05-28'
  ),
  (
    'ASC-0001', 'OT-DEMO-0004', 'Correctiva', 'Alta', 'Completada',
    'Corrección de desnivelación en paradas — Ascensor Principal Edificio A',
    'Ajuste de encoder de posición y calibración del sistema de nivelación. Prueba de 20 viajes tras la corrección.',
    '2026-04-15', '2026-04-22'
  ),
  (
    'GEN-0001', 'OT-DEMO-0005', 'Preventiva', 'Alta', 'Vencida',
    'Prueba de carga — Grupo Electrógeno Principal 250kVA',
    'Prueba de arranque automático y operación bajo carga al 100 % durante 30 minutos. Registrar voltajes y temperaturas.',
    '2026-05-15', '2026-06-14'
  ),
  (
    'BOM-0001', 'OT-DEMO-0006', 'Predictiva', 'Media', 'Completada',
    'Análisis de vibraciones — Bomba Agua Potable Primaria',
    'Medición de vibraciones con analizador portátil en rodamientos de succión y descarga. Comparar con línea base.',
    '2026-03-01', '2026-03-31'
  ),
  (
    'TAB-0001', 'OT-DEMO-0007', 'Preventiva', 'Media', 'Pendiente',
    'Mantención mensual — Tablero General Baja Tensión A',
    'Limpieza interior, verificación de protecciones térmicas y magnéticas, ajuste de bornes de salida.',
    '2026-07-01', '2026-07-31'
  ),
  (
    'ACU-0003', 'OT-DEMO-0008', 'Correctiva', 'Alta', 'Cancelada',
    'Reparación de fuga de refrigerante — Aire Acondicionado Zona Gerencial',
    'OT cancelada por falta de disponibilidad del técnico especialista certificado RSEC. Reprogramar.',
    '2026-06-10', '2026-06-17'
  ),
  (
    'ASC-0001', 'OT-DEMO-0009', 'Preventiva', 'Alta', 'Vencida',
    'Mantención semestral — Ascensor Principal Edificio A',
    'Revisión completa de cables de tracción, contrapesos, motor de tracción y sistema de seguridad.',
    '2026-05-01', '2026-05-31'
  ),
  (
    'GEN-0001', 'OT-DEMO-0010', 'Emergencia', 'Alta', 'En curso',
    'Atención urgente: falla en arranque — Grupo Electrógeno Principal 250kVA',
    'El generador no arrancó durante la prueba semanal programada. Revisar batería, motor de arranque y sistema de control.',
    '2026-06-22', '2026-06-29'
  )
) AS v(cod_activo, numero, tipo, prioridad, estado, titulo, descripcion, f_prog, f_venc)
JOIN act ON act.codigo = v.cod_activo;


-- ─────────────────────────────────────────────────────────────
-- 5. REGISTROS DE MANTENIMIENTO (15)
--    Distribuidos entre 5 de los activos demo. Sin
--    orden_trabajo_id (registros manuales/históricos).
-- ─────────────────────────────────────────────────────────────
WITH
  e   AS (SELECT id FROM empresas LIMIT 1),
  act AS (
    SELECT id, sede_id, codigo
    FROM   activos
    WHERE  empresa_id = (SELECT id FROM e)
  ),
  tec AS (
    SELECT id
    FROM   perfiles
    WHERE  empresa_id = (SELECT id FROM e)
    LIMIT  1
  )
INSERT INTO registros_mantenimiento (
  id, empresa_id, sede_id, activo_id, tecnico_id,
  tipo, fecha_realizado, duracion_hrs, costo_clp,
  descripcion_trabajo, realizado_con_retraso, dias_retraso
)
SELECT
  gen_random_uuid(),
  (SELECT id FROM e),
  act.sede_id,
  act.id,
  (SELECT id FROM tec),
  v.tipo::tipo_mantenimiento,
  v.fecha::date,
  v.hrs::numeric,
  v.costo::numeric,
  v.descripcion,
  v.retraso::boolean,
  v.dias_ret::int
FROM (VALUES
  -- ── BOM-0001 (4 registros) ──────────────────────────────
  (
    'BOM-0001', 'Preventivo', '2026-01-15', '2.5', '45000',
    'Revisión mensual: verificación de presiones, caudales y lubricación de rodamientos. Estado general bueno. Sin novedades.',
    'false', NULL
  ),
  (
    'BOM-0001', 'Preventivo', '2026-02-14', '2.0', '45000',
    'Revisión mensual: limpieza de filtros de succión, verificación de sello mecánico y prensaestopas. Sin fugas. Sin novedades.',
    'false', NULL
  ),
  (
    'BOM-0001', 'Correctivo', '2026-03-22', '4.5', '185000',
    'Reemplazo de sello mecánico tipo cartucho por fuga detectada en carcasa. Se verificó alineación de eje y ajustó prensaestopa. Sistema operativo tras reparación.',
    'false', NULL
  ),
  (
    'BOM-0001', 'Preventivo', '2026-04-15', '2.5', '45000',
    'Revisión mensual post-reparación: presiones y caudales normales, sin fugas visibles. Sello mecánico nuevo en buen estado.',
    'false', NULL
  ),

  -- ── TAB-0001 (3 registros) ──────────────────────────────
  (
    'TAB-0001', 'Preventivo', '2026-01-20', '1.5', '30000',
    'Revisión termográfica: se detectaron 3 bornes con temperatura elevada en barra de salida; se ajustaron conexiones. Temperatura de operación normal al cierre.',
    'false', NULL
  ),
  (
    'TAB-0001', 'Preventivo', '2026-02-18', '1.5', '30000',
    'Revisión mensual: limpieza de compartimiento interior, verificación de protecciones térmicas y magnéticas. Sin novedades.',
    'false', NULL
  ),
  (
    'TAB-0001', 'Correctivo', '2026-03-05', '3.0', '120000',
    'Reemplazo de interruptor termomagnético 3x63A en circuito de fuerza por disparo intermitente bajo carga normal. Se verificó coordinación de protecciones tras el cambio.',
    'true', '2'
  ),

  -- ── ACU-0003 (3 registros) ─────────────────────────────
  (
    'ACU-0003', 'Preventivo', '2026-01-10', '3.0', '95000',
    'Mantención trimestral: limpieza de filtros de retorno, revisión de compresor, medición de presiones alta/baja de refrigerante R-410A. Valores dentro de rango normal.',
    'false', NULL
  ),
  (
    'ACU-0003', 'Revisión', '2026-02-28', '1.0', '20000',
    'Revisión de rutina: verificación visual de unidad exterior e interior, limpieza superficial de aletas de condensador. Sin anomalías detectadas.',
    'false', NULL
  ),
  (
    'ACU-0003', 'Preventivo', '2026-05-08', '3.5', '95000',
    'Mantención trimestral: recarga de refrigerante R-410A (0.5 kg), limpieza de evaporador, verificación de drenajes y prueba de funcionamiento en frío.',
    'false', NULL
  ),

  -- ── ASC-0001 (3 registros) ──────────────────────────────
  (
    'ASC-0001', 'Preventivo', '2026-01-08', '2.0', '75000',
    'Mantención trimestral: revisión de frenos, puertas automáticas y nivelación de cabina. Lubricación de guías, cables de tracción y poleas de desvío.',
    'false', NULL
  ),
  (
    'ASC-0001', 'Predictivo', '2026-03-20', '2.5', '85000',
    'Análisis de vibraciones y medición de desgaste en cables de tracción. Cable N°2 presenta desgaste incipiente en zona de acanaladura. Se recomienda programar reemplazo en próxima mantención semestral.',
    'false', NULL
  ),
  (
    'ASC-0001', 'Correctivo', '2026-04-18', '5.0', '320000',
    'Corrección de desnivelación en pisos 3 y 7: ajuste de encoder de posición y calibración del sistema de nivelación electrónica. Se realizaron 20 viajes de prueba tras la corrección.',
    'true', '3'
  ),

  -- ── GEN-0001 (2 registros) ──────────────────────────────
  (
    'GEN-0001', 'Preventivo', '2026-02-12', '4.0', '110000',
    'Mantención anual: cambio de aceite de motor (15W-40, 12 L), filtros de aceite y aire, revisión de correas de transmisión y batería de arranque (12V/100Ah). Motor en buen estado.',
    'false', NULL
  ),
  (
    'GEN-0001', 'Preventivo', '2026-04-10', '3.0', '75000',
    'Prueba de carga al 75 % durante 1 hora: temperaturas de motor, presión de aceite y voltajes de generación dentro de rango normal. Sin novedades.',
    'false', NULL
  )

) AS v(cod_activo, tipo, fecha, hrs, costo, descripcion, retraso, dias_ret)
JOIN act ON act.codigo = v.cod_activo;
