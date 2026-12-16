# Taller Práctico: TechStore (MySQL 8.0)

Diseño e implementación completa de la base de datos relacional **TechStore**, abarcando definición de estructura (DDL), carga y actualización transaccional (DML) y consultas analíticas (DQL: `JOIN`s, subconsultas, índices con `EXPLAIN`, búsqueda `FULLTEXT` y vistas).

---

## Estructura del Repositorio

* **`techstore.sql`**: Script SQL único, comentado punto por punto (`A1` a `C21`) y 100% ejecutable de principio a fin en **MySQL 8.0** sin errores.
* **`README.md`**: Guía de ejecución en MySQL Workbench y matriz de verificación contra los resultados esperados.

---

## Cómo Ejecutar en MySQL Workbench

1. Abre una conexión activa hacia tu servidor **MySQL 8.0**.
2. Abre el archivo `techstore.sql` (`File > Open SQL Script...` o `Ctrl + Shift + O`).
3. Sin seleccionar texto parcial, ejecuta el script completo (`Ctrl + Shift + Enter` o el ícono del rayo amarillo).
4. Comprueba en el panel **Action Output** que todas las sentencias finalicen con marca verde (`✔`).

---

## Checklist de Resultados Verificados

| Punto | Técnica SQL | Resultado esperado |
| :--- | :--- | :--- |
| **C1** | `INNER JOIN` producto–categoría | **6 filas** (excluye `Cable HDMI 2m` y `Drones`). |
| **C2** | `LEFT JOIN` cliente–pedido | **7 filas**; `Sofía Torres` con pedido `NULL`. |
| **C3** | `LEFT JOIN` + `IS NULL` | **1 fila**: `Sofía Torres`. |
| **C4** | `RIGHT JOIN` producto–categoría | **7 filas**; `Drones` con producto `NULL`. |
| **C5** | `FULL OUTER JOIN` (`UNION`) | **8 filas**. |
| **C7** | Subconsulta escalar en `WHERE` | **3 filas**: `Laptop Lenovo IdeaPad`, `MacBook Air M3`, `iPhone 15`. |
| **C8** | Subconsulta con `IN` | **2 filas**: `Ana Gómez` y `Luis Pérez`. |
| **C9** | Tabla derivada en `FROM` | **`3023333.33`**. |
| **C11** | Subconsulta correlacionada | **3 filas**: `MacBook Air M3`, `iPhone 15`, `Teclado mecánico`. |
| **C12** | Subconsulta en `HAVING` | **3 filas**: `Ana Gómez`, `Luis Pérez` y `Carlos Díaz`. |
| **C13** | `JOIN` + subconsulta (`MIN`) | **2 filas**: `Luis Pérez` y `María Rojas` (`Cable HDMI 2m`). |
| **C19** | Vista `vista_ventas_por_categoria` | `Celulares`: **`9000000.00`**, `Portátiles`: **`2800000.00`**, `Accesorios`: **`340000.00`**, `Sin categoría`: **`100000.00`**. |