-- ============================================================================
-- TALLER PRÁCTICO: TECHSTORE
-- Diseño de Bases de Datos en MySQL 8.0: JOINs, subconsultas, índices y vistas
-- ============================================================================

-- ============================================================================
-- PARTE A: DDL (DEFINICIÓN DE LA ESTRUCTURA - 25%)
-- ============================================================================

-- A1. Creación idempotente de la base de datos techstore con soporte completo Unicode (utf8mb4)
DROP DATABASE IF EXISTS techstore;

CREATE DATABASE techstore
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE techstore;

-- A2. Creación de las 5 tablas respetando el orden de dependencia de llaves foráneas

-- Tabla padre 1: categoria (sin dependencias externas)
CREATE TABLE categoria (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(60) NOT NULL UNIQUE
) ENGINE=InnoDB;

-- Tabla padre 2: cliente (sin dependencias externas; telefono se incorpora en A3)
CREATE TABLE cliente (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(100) NOT NULL UNIQUE,
    ciudad VARCHAR(60) NOT NULL,
    fecha_registro DATE NOT NULL DEFAULT (CURRENT_DATE)
) ENGINE=InnoDB;

-- Tabla hija 1: producto (depende de categoria; ON DELETE SET NULL conserva el producto si se borra la categoría)
CREATE TABLE producto (
    id INT AUTO_INCREMENT PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    descripcion TEXT,
    precio DECIMAL(10,2) NOT NULL CHECK (precio > 0),
    stock INT NOT NULL DEFAULT 0,
    id_categoria INT NULL,
    CONSTRAINT fk_producto_categoria
        FOREIGN KEY (id_categoria) REFERENCES categoria(id)
        ON DELETE SET NULL
) ENGINE=InnoDB;

-- Tabla hija 2: pedido (depende obligatoriamente de cliente)
CREATE TABLE pedido (
    id INT AUTO_INCREMENT PRIMARY KEY,
    id_cliente INT NOT NULL,
    fecha DATE NOT NULL,
    estado ENUM('PENDIENTE', 'ENVIADO', 'ENTREGADO', 'CANCELADO') NOT NULL DEFAULT 'PENDIENTE',
    CONSTRAINT fk_pedido_cliente
        FOREIGN KEY (id_cliente) REFERENCES cliente(id)
) ENGINE=InnoDB;

-- Tabla asociativa N:M: detalle_pedido (PK compuesta y borrado en cascada al eliminar un pedido)
CREATE TABLE detalle_pedido (
    id_pedido INT NOT NULL,
    id_producto INT NOT NULL,
    cantidad INT NOT NULL CHECK (cantidad > 0),
    precio_unitario DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (id_pedido, id_producto),
    CONSTRAINT fk_detalle_pedido
        FOREIGN KEY (id_pedido) REFERENCES pedido(id)
        ON DELETE CASCADE,
    CONSTRAINT fk_detalle_producto
        FOREIGN KEY (id_producto) REFERENCES producto(id)
) ENGINE=InnoDB;

-- A3. Modificación estructural de cliente para añadir la columna opcional telefono después de email
ALTER TABLE cliente
    ADD COLUMN telefono VARCHAR(20) NULL AFTER email;

-- A4. Creación de índices y justificación técnica de su utilidad

-- 1) Índice simple sobre ciudad: acelera los filtros WHERE y agrupaciones GROUP BY por ubicación geográfica
--    sin tener que recorrer toda la tabla cliente fila por fila.
CREATE INDEX idx_cliente_ciudad
    ON cliente (ciudad);

-- 2) Índice único sobre email: garantiza a nivel físico que no existan correos duplicados y permite
--    búsquedas exactas de autenticación o validación en tiempo logarítmico O(log n).
CREATE UNIQUE INDEX idx_cliente_email
    ON cliente (email);

-- 3) Índice compuesto sobre (fecha, estado): optimiza reportes operativos que filtran por rangos de fechas
--    (columna líder a la izquierda) o por combinación exacta de fecha y estado del pedido.
CREATE INDEX idx_pedido_fecha_estado
    ON pedido (fecha, estado);

-- 4) Índice de texto completo (FULLTEXT) sobre descripcion: permite realizar búsquedas lingüísticas por palabras
--    clave con MATCH ... AGAINST de forma mucho más rápida y precisa que un LIKE '%palabra%'.
CREATE FULLTEXT INDEX idx_producto_descripcion
    ON producto (descripcion);

-- A5. ¿Por qué NO conviene crear un índice solo sobre pedido.estado?
-- RESPUESTA: La columna pedido.estado tiene muy baja cardinalidad (solo 4 valores posibles: PENDIENTE,
-- ENVIADO, ENTREGADO y CANCELADO), lo que implica baja selectividad (cada estado representa ~25% de los datos).
-- Cuando una consulta recupera un porcentaje alto de filas de una tabla, el optimizador de MySQL descarta
-- el índice secundario y prefiere un escaneo secuencial completo (Full Table Scan), ya que saltar repetidamente
-- entre el árbol B+ del índice y los bloques de datos resulta más costoso en I/O. Además, mantener ese índice
-- penalizaría innecesariamente cada INSERT y UPDATE de cambio de estado.


-- ============================================================================
-- PARTE B: DML (MANIPULACIÓN DE DATOS - 15%)
-- ============================================================================

-- B1. Inserción de registros iniciales respetando el orden de llaves y los IDs esperados

-- Categorías (IDs 1 a 4)
INSERT INTO categoria (nombre) VALUES
    ('Portátiles'),
    ('Celulares'),
    ('Accesorios'),
    ('Drones');

-- Clientes (IDs 1 a 5; María Rojas y Sofía Torres sin teléfono -> NULL)
INSERT INTO cliente (nombre, email, telefono, ciudad, fecha_registro) VALUES
    ('Ana Gómez', 'ana@mail.com', '3001112233', 'Bucaramanga', '2026-01-10'),
    ('Luis Pérez', 'luis@mail.com', '3104445566', 'Bogotá', '2026-02-05'),
    ('María Rojas', 'maria@mail.com', NULL, 'Bucaramanga', '2026-03-12'),
    ('Carlos Díaz', 'carlos@mail.com', '3157778899', 'Medellín', '2026-04-20'),
    ('Sofía Torres', 'sofia@mail.com', NULL, 'Bogotá', '2026-05-02');

-- Productos (IDs 1 a 7; Cable HDMI 2m sin categoría -> NULL)
INSERT INTO producto (nombre, descripcion, precio, stock, id_categoria) VALUES
    ('Laptop Lenovo IdeaPad', 'Portátil liviano para estudiantes con 16GB RAM', 2800000.00, 10, 1),
    ('MacBook Air M3', 'Portátil Apple ultradelgado con gran batería', 5900000.00, 5, 1),
    ('Samsung Galaxy A55', 'Celular gama media con cámara de 50MP', 1600000.00, 20, 2),
    ('iPhone 15', 'Celular Apple con cámara avanzada', 4200000.00, 8, 2),
    ('Mouse inalámbrico', 'Mouse ergonómico inalámbrico recargable', 85000.00, 50, 3),
    ('Teclado mecánico', 'Teclado mecánico RGB para programadores', 320000.00, 15, 3),
    ('Cable HDMI 2m', 'Cable HDMI de alta velocidad 4K', 25000.00, 100, NULL);

-- Pedidos (IDs 1 a 6)
INSERT INTO pedido (id_cliente, fecha, estado) VALUES
    (1, '2026-06-01', 'ENTREGADO'),
    (2, '2026-06-03', 'ENTREGADO'),
    (1, '2026-07-15', 'ENVIADO'),
    (3, '2026-08-20', 'PENDIENTE'),
    (4, '2026-09-10', 'CANCELADO'),
    (2, '2026-10-05', 'PENDIENTE');

-- Detalle de pedidos (10 registros exactos correspondientes a los 6 pedidos)
INSERT INTO detalle_pedido (id_pedido, id_producto, cantidad, precio_unitario) VALUES
    (1, 1, 1, 2800000.00),
    (1, 5, 2, 85000.00),
    (2, 3, 1, 1600000.00),
    (2, 7, 3, 25000.00),
    (3, 4, 1, 4200000.00),
    (4, 5, 1, 85000.00),
    (4, 7, 1, 25000.00),
    (5, 2, 1, 5900000.00),
    (6, 3, 2, 1600000.00),
    (6, 5, 1, 85000.00);

-- B2. Actualización del estado del pedido 4 a ENVIADO
UPDATE pedido
SET estado = 'ENVIADO'
WHERE id = 4;

-- B3. Descuento de stock con subconsulta para pedidos no cancelados
-- Se desactiva temporalmente SQL_SAFE_UPDATES para permitir la actualización masiva controlada en Workbench
-- y se usa COALESCE(..., 0) para que productos sin ventas (como Teclado mecánico) conserven su stock intacto.
SET SQL_SAFE_UPDATES = 0;

UPDATE producto p
SET p.stock = p.stock - COALESCE((
    SELECT SUM(dp.cantidad)
    FROM detalle_pedido dp
    INNER JOIN pedido pe ON dp.id_pedido = pe.id
    WHERE dp.id_producto = p.id
      AND pe.estado <> 'CANCELADO'
), 0);

SET SQL_SAFE_UPDATES = 1;

-- B4. Inserción y posterior eliminación segura de un cliente de prueba usando su email único
INSERT INTO cliente (nombre, email, telefono, ciudad, fecha_registro)
VALUES ('Cliente Prueba', 'test@mail.com', '3000000000', 'Cali', CURRENT_DATE);

DELETE FROM cliente
WHERE email = 'test@mail.com';


-- ============================================================================
-- PARTE C: DQL (CONSULTAS, SUBCONSULTAS, ÍNDICES Y VISTAS - 55%)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- BLOQUE 1: JOINS (20%)
-- ----------------------------------------------------------------------------

-- C1. INNER JOIN: lista cada producto con el nombre de su categoría y su precio.
-- Elección: INNER JOIN devuelve únicamente las filas con coincidencia en ambas tablas (6 filas).
-- Explicación: El Cable HDMI 2m no aparece porque su columna id_categoria es NULL (no tiene pareja en categoria),
-- y la categoría Drones tampoco aparece porque ningún producto apunta a ella.
SELECT
    p.nombre AS producto,
    c.nombre AS categoria,
    p.precio
FROM producto p
INNER JOIN categoria c ON p.id_categoria = c.id
ORDER BY p.id;

-- C2. LEFT JOIN: lista todos los clientes con sus pedidos (id y fecha), incluso quienes nunca han comprado.
-- Elección: LEFT JOIN preserva el 100% de los registros de la tabla izquierda (cliente), rellenando con NULL
-- los datos del pedido cuando el cliente aún no tiene compras (Sofía Torres -> 7 filas en total).
SELECT
    c.id AS id_cliente,
    c.nombre AS cliente,
    p.id AS id_pedido,
    p.fecha AS fecha_pedido
FROM cliente c
LEFT JOIN pedido p ON c.id = p.id_cliente
ORDER BY c.id, p.id;

-- C3. LEFT JOIN + IS NULL: muestra exclusivamente los clientes que nunca han hecho un pedido.
-- Elección: El patrón anti-join (LEFT JOIN filtrado por clave derecha IS NULL) aísla de forma eficiente
-- los registros huérfanos de pedidos, devolviendo únicamente a Sofía Torres.
SELECT
    c.id,
    c.nombre,
    c.email,
    c.ciudad
FROM cliente c
LEFT JOIN pedido p ON c.id = p.id_cliente
WHERE p.id IS NULL;

-- C4. RIGHT JOIN: lista todas las categorías con sus productos, incluyendo categorías sin productos.
-- Elección: RIGHT JOIN garantiza que aparezcan todas las filas de la tabla derecha (categoria),
-- mostrando a Drones con producto y precio en NULL (7 filas en total).
SELECT
    c.nombre AS categoria,
    p.nombre AS producto,
    p.precio
FROM producto p
RIGHT JOIN categoria c ON p.id_categoria = c.id
ORDER BY c.id, p.id;

-- C5. FULL OUTER JOIN (simulado con UNION): muestra todos los productos y todas las categorías,
-- incluyendo productos sin categoría (Cable HDMI 2m) y categorías sin productos (Drones).
-- Elección: MySQL 8.0 no implementa FULL OUTER JOIN de forma nativa; combinar LEFT JOIN y RIGHT JOIN
-- mediante UNION une ambos extremos y elimina automáticamente los 6 pares duplicados (8 filas en total).
SELECT
    p.nombre AS producto,
    c.nombre AS categoria,
    p.precio
FROM producto p
LEFT JOIN categoria c ON p.id_categoria = c.id

UNION

SELECT
    p.nombre AS producto,
    c.nombre AS categoria,
    p.precio
FROM producto p
RIGHT JOIN categoria c ON p.id_categoria = c.id;

-- C6. JOIN de 4 tablas: detalle completo de cada pedido con cliente, producto, cantidad, precio y subtotal.
-- Elección: Se encadenan tres INNER JOIN desde pedido hacia cliente, detalle_pedido y producto para
-- reconstruir el desglose transaccional de las líneas vendidas.
SELECT
    pe.id AS id_pedido,
    pe.fecha,
    pe.estado,
    c.nombre AS cliente,
    pr.nombre AS producto,
    dp.cantidad,
    dp.precio_unitario,
    (dp.cantidad * dp.precio_unitario) AS subtotal
FROM pedido pe
INNER JOIN cliente c ON pe.id_cliente = c.id
INNER JOIN detalle_pedido dp ON pe.id = dp.id_pedido
INNER JOIN producto pr ON dp.id_producto = pr.id
ORDER BY pe.id, pr.id;

-- ----------------------------------------------------------------------------
-- BLOQUE 2: SUBCONSULTAS (20%)
-- ----------------------------------------------------------------------------

-- C7. Subconsulta escalar en WHERE: productos con precio superior al promedio global del catálogo.
-- Elección: Una subconsulta escalar calcula AVG(precio) de toda la tabla producto una sola vez
-- para filtrar los artículos por encima de ese umbral (Laptop Lenovo IdeaPad, MacBook Air M3, iPhone 15).
SELECT
    id,
    nombre,
    precio
FROM producto
WHERE precio > (
    SELECT AVG(precio)
    FROM producto
)
ORDER BY precio DESC;

-- C8. Subconsulta con IN: clientes que han comprado al menos un producto de la categoría 'Celulares'.
-- Elección: El operador IN permite comprobar pertenencia frente a la lista de clientes obtenida al cruzar
-- pedidos, detalles, productos y categorías filtradas por 'Celulares' (Ana Gómez y Luis Pérez).
SELECT
    id,
    nombre,
    ciudad
FROM cliente
WHERE id IN (
    SELECT DISTINCT pe.id_cliente
    FROM pedido pe
    INNER JOIN detalle_pedido dp ON pe.id = dp.id_pedido
    INNER JOIN producto pr ON dp.id_producto = pr.id
    INNER JOIN categoria ca ON pr.id_categoria = ca.id
    WHERE ca.nombre = 'Celulares'
)
ORDER BY id;

-- C9. Subconsulta en FROM (tabla derivada): valor promedio de un pedido.
-- Elección: SQL no permite anidar funciones de agregación directamente (AVG(SUM(...))); por ello se usa una
-- tabla derivada que totaliza primero cada pedido y luego la consulta externa promedia esos totales (3023333.33).
SELECT
    ROUND(AVG(totales.total_pedido), 2) AS promedio_por_pedido
FROM (
    SELECT
        id_pedido,
        SUM(cantidad * precio_unitario) AS total_pedido
    FROM detalle_pedido
    GROUP BY id_pedido
) AS totales;

-- C10. Subconsulta escalar en SELECT: nombre de cada cliente y su cantidad de pedidos (0 si no tiene).
-- Elección: Una subconsulta correlacionada en la lista de proyección cuenta los pedidos por cada cliente
-- sin necesidad de agrupar la tabla externa, devolviendo 0 automáticamente cuando no hay coincidencias.
SELECT
    c.nombre AS cliente,
    (
        SELECT COUNT(*)
        FROM pedido p
        WHERE p.id_cliente = c.id
    ) AS total_pedidos
FROM cliente c
ORDER BY c.id;

-- C11. Subconsulta correlacionada: productos más caros que el promedio de su propia categoría.
-- Elección: La subconsulta interna referencia p1.id_categoria de la fila externa para calcular dinámicamente
-- el precio promedio de cada categoría (devuelve MacBook Air M3, iPhone 15 y Teclado mecánico).
SELECT
    p1.nombre AS producto,
    c.nombre AS categoria,
    p1.precio
FROM producto p1
INNER JOIN categoria c ON p1.id_categoria = c.id
WHERE p1.precio > (
    SELECT AVG(p2.precio)
    FROM producto p2
    WHERE p2.id_categoria = p1.id_categoria
)
ORDER BY c.id, p1.precio DESC;

-- C12. Subconsulta en HAVING: clientes cuyo total comprado supera el promedio de compra por cliente.
-- Elección: HAVING filtra grupos ya agregados por cliente comparando su SUM total contra el promedio
-- calculado en una tabla derivada (devuelve Ana Gómez, Luis Pérez y Carlos Díaz).
SELECT
    c.id,
    c.nombre AS cliente,
    COALESCE(SUM(dp.cantidad * dp.precio_unitario), 0) AS total_comprado
FROM cliente c
LEFT JOIN pedido pe ON c.id = pe.id_cliente
LEFT JOIN detalle_pedido dp ON pe.id = dp.id_pedido
GROUP BY c.id, c.nombre
HAVING COALESCE(SUM(dp.cantidad * dp.precio_unitario), 0) > (
    SELECT AVG(compras.total_cliente)
    FROM (
        SELECT
            c2.id,
            COALESCE(SUM(dp2.cantidad * dp2.precio_unitario), 0) AS total_cliente
        FROM cliente c2
        LEFT JOIN pedido pe2 ON c2.id = pe2.id_cliente
        LEFT JOIN detalle_pedido dp2 ON pe2.id = dp2.id_pedido
        GROUP BY c2.id
    ) AS compras
)
ORDER BY total_comprado DESC;

-- C13. JOIN + subconsulta: clientes que compraron el producto más barato del catálogo.
-- Elección: Se combinan JOINs entre cliente, pedido, detalle_pedido y producto con una subconsulta escalar
-- que obtiene MIN(precio) (Cable HDMI 2m a 25.000 -> Luis Pérez y María Rojas).
SELECT DISTINCT
    c.id,
    c.nombre AS cliente,
    pr.nombre AS producto_comprado,
    pr.precio
FROM cliente c
INNER JOIN pedido pe ON c.id = pe.id_cliente
INNER JOIN detalle_pedido dp ON pe.id = dp.id_pedido
INNER JOIN producto pr ON dp.id_producto = pr.id
WHERE pr.precio = (
    SELECT MIN(precio)
    FROM producto
)
ORDER BY c.id;

-- ----------------------------------------------------------------------------
-- BLOQUE 3: ÍNDICES Y EXPLAIN (15% junto con Vistas)
-- ----------------------------------------------------------------------------

-- C14. Análisis con EXPLAIN de búsqueda de clientes en Bucaramanga.
-- INTERPRETACIÓN: En la columna 'key' del plan de ejecución aparece el índice 'idx_cliente_ciudad'
-- (con type = ref), confirmando que MySQL utiliza el índice simple en lugar de recorrer toda la tabla.
EXPLAIN
SELECT *
FROM cliente
WHERE ciudad = 'Bucaramanga';

-- C15. Análisis con EXPLAIN de pedidos entre 2026-06-01 y 2026-07-31.
-- INTERPRETACIÓN: ¿Usa el índice compuesto? SÍ lo evalúa y aplica ('idx_pedido_fecha_estado' aparece en
-- possible_keys / key con acceso de rango), porque 'fecha' es la primera columna (prefijo izquierdo)
-- de la definición (fecha, estado). En MySQL, un índice compuesto puede utilizarse siempre que la consulta
-- filtre por su columna inicial, aunque no incluya la segunda columna (estado).
EXPLAIN
SELECT *
FROM pedido
WHERE fecha BETWEEN '2026-06-01' AND '2026-07-31';

-- C16. Búsqueda de texto completo (FULLTEXT) en la descripción de productos.
-- Elección: MATCH ... AGAINST aprovecha el índice FULLTEXT idx_producto_descripcion para localizar
-- productos cuya descripción contenga la palabra 'portátil' (Laptop Lenovo IdeaPad y MacBook Air M3).
SELECT
    id,
    nombre,
    descripcion,
    precio
FROM producto
WHERE MATCH(descripcion) AGAINST('portátil');

-- ----------------------------------------------------------------------------
-- BLOQUE 4: VISTAS
-- ----------------------------------------------------------------------------

-- C17. Creación de vista_detalle_ventas consolidando pedidos, clientes, productos, categorías y subtotales.
CREATE VIEW vista_detalle_ventas AS
SELECT
    pe.id AS id_pedido,
    pe.fecha,
    pe.estado,
    c.id AS id_cliente,
    c.nombre AS cliente,
    c.ciudad,
    pr.nombre AS producto,
    COALESCE(ca.nombre, 'Sin categoría') AS categoria,
    dp.cantidad,
    dp.precio_unitario,
    (dp.cantidad * dp.precio_unitario) AS subtotal
FROM pedido pe
INNER JOIN cliente c ON pe.id_cliente = c.id
INNER JOIN detalle_pedido dp ON pe.id = dp.id_pedido
INNER JOIN producto pr ON dp.id_producto = pr.id
LEFT JOIN categoria ca ON pr.id_categoria = ca.id;

-- C18. Creación de vista_clientes_publicos sin datos sensibles de contacto.
-- VENTAJA DE SEGURIDAD: Aplica el principio de mínimo privilegio (encapsulamiento de datos), permitiendo
-- otorgar permisos de lectura sobre esta vista a áreas comerciales o reportes sin exponer información
-- personal identificable (PII) como el correo electrónico o el número de teléfono del cliente.
CREATE VIEW vista_clientes_publicos AS
SELECT
    id,
    nombre,
    ciudad
FROM cliente;

-- C19. Creación de vista_ventas_por_categoria apoyada en vista_detalle_ventas (excluyendo cancelados).
CREATE VIEW vista_ventas_por_categoria AS
SELECT
    categoria,
    SUM(cantidad) AS unidades_vendidas,
    SUM(subtotal) AS total_vendido
FROM vista_detalle_ventas
WHERE estado <> 'CANCELADO'
GROUP BY categoria
ORDER BY total_vendido DESC;

-- C20. Consulta de las tres vistas y cruce entre vista_clientes_publicos y vista_detalle_ventas.
SELECT * FROM vista_detalle_ventas ORDER BY id_pedido, producto;
SELECT * FROM vista_clientes_publicos ORDER BY id;
SELECT * FROM vista_ventas_por_categoria;

-- Total vendido a cada cliente combinando ambas vistas (la condición estado <> 'CANCELADO' va en el ON
-- del LEFT JOIN para conservar a clientes sin compras válidas como Carlos Díaz y Sofía Torres con 0).
SELECT
    vcp.id,
    vcp.nombre AS cliente,
    vcp.ciudad,
    COALESCE(SUM(vdv.subtotal), 0) AS total_vendido
FROM vista_clientes_publicos vcp
LEFT JOIN vista_detalle_ventas vdv
    ON vcp.id = vdv.id_cliente
    AND vdv.estado <> 'CANCELADO'
GROUP BY vcp.id, vcp.nombre, vcp.ciudad
ORDER BY total_vendido DESC, vcp.id;

-- C21. Modificación de vista_clientes_publicos con ALTER VIEW, listado de vistas y limpieza final.
ALTER VIEW vista_clientes_publicos AS
SELECT
    id,
    nombre,
    COALESCE(telefono, 'No registra') AS telefono,
    ciudad
FROM cliente;

-- Verificación de la vista modificada
SELECT * FROM vista_clientes_publicos ORDER BY id;

-- Listado de todas las vistas existentes en la base de datos techstore
SHOW FULL TABLES WHERE Table_type = 'VIEW';

-- Eliminación de la vista vista_clientes_publicos y del índice idx_cliente_ciudad
DROP VIEW IF EXISTS vista_clientes_publicos;
DROP INDEX idx_cliente_ciudad ON cliente;