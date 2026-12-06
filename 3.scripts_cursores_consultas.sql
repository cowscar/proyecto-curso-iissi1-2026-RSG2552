USE pokehub;

SELECT
    cc.cartaCatalogoId,
    col.codigoColeccion,
    col.nombreColeccion,
    cc.numeroCarta,
    cc.nombreCarta,
    cc.rareza,
    cc.tipoCategoria,
    cc.urlImagenOficial
FROM CartasCatalogo cc
INNER JOIN Colecciones col ON cc.coleccionId = col.coleccionId
WHERE (cc.nombreCarta LIKE '%Charizard%' OR cc.tipoCategoria IN ('Fuego', 'Siniestro'))
  AND cc.rareza IN ('RARA_HOLO', 'ILUSTRACION_ESPECIAL_RARA')
ORDER BY col.fechaLanzamiento DESC, cc.numeroCarta ASC;

-- CONSULTA 2 (R.F.02): Consultar el listado de colecciones y expansiones
-- Lista todas las colecciones ordenadas por serie y fecha de lanzamiento, incluyendo el tamaño oficial del set y cuántas fichas hay registradas

SELECT
    col.coleccionId,
    col.codigoColeccion,
    col.nombreColeccion,
    col.serie,
    col.fechaLanzamiento,
    col.totalCartasOficiales,
    COUNT(cc.cartaCatalogoId) AS cartasRegistradasEnPokehub
FROM Colecciones col
LEFT JOIN CartasCatalogo cc ON col.coleccionId = cc.coleccionId
GROUP BY
    col.coleccionId,
    col.codigoColeccion,
    col.nombreColeccion,
    col.serie,
    col.fechaLanzamiento,
    col.totalCartasOficiales
ORDER BY col.serie ASC, col.fechaLanzamiento DESC;

-- CONSULTA 3 (R.F.03): Consultar ofertas activas de una carta concreta
-- Muestra todos los ejemplares en estado ACTIVA de 'Charizard ex' (MEW 199/165) filtrando por idioma, estado de conservación y rango de precio.

SELECT
    e.ejemplarEnVentaId,
    cc.nombreCarta,
    cc.numeroCarta,
    u.nickname AS vendedor,
    fn_reputacion_media_vendedor(u.usuarioId) AS reputacionVendedor,
    e.idioma,
    e.estadoConservacion,
    e.esGraduada,
    e.precioUnitario,
    e.stockDisponible
FROM EjemplaresEnVenta e
INNER JOIN CartasCatalogo cc ON e.cartaCatalogoId = cc.cartaCatalogoId
INNER JOIN Colecciones col   ON cc.coleccionId = col.coleccionId
INNER JOIN Usuarios u        ON e.vendedorId = u.usuarioId
WHERE col.codigoColeccion = 'MEW'
  AND cc.numeroCarta = '199/165'
  AND e.estadoPublicacion = 'ACTIVA'
  AND e.idioma IN ('ESPANOL', 'INGLES')
  AND e.estadoConservacion IN ('MINT', 'NEAR_MINT', 'LIGHTLY_PLAYED')
  AND e.precioUnitario BETWEEN 40.00 AND 150.00
ORDER BY e.precioUnitario ASC;

-- CONSULTA 4 (R.F.04): Consultar el detalle completo de un ejemplar y su certificación
-- Muestra la vista detallada de ofertaSlab: Charizard ex PSA 10 publicado por pokemaster_sev.

SELECT
    e.ejemplarEnVentaId,
    col.nombreColeccion,
    cc.nombreCarta,
    cc.numeroCarta,
    cc.rareza,
    u.nickname AS vendedor,
    fn_reputacion_media_vendedor(u.usuarioId) AS reputacionVendedor,
    e.estadoConservacion,
    e.idioma,
    e.precioUnitario,
    e.stockDisponible,
    e.estadoPublicacion,
    e.urlFotografiasReales,
    e.fechaPublicacion,
    e.esGraduada,
    cert.empresaCertificadora,
    cert.codigoCertificacion,
    cert.notaGraduacion
FROM EjemplaresEnVenta e
INNER JOIN CartasCatalogo cc ON e.cartaCatalogoId = cc.cartaCatalogoId
INNER JOIN Colecciones col ON cc.coleccionId = col.coleccionId
INNER JOIN Usuarios u  ON e.vendedorId = u.usuarioId
LEFT JOIN Certificaciones cert ON e.ejemplarEnVentaId = cert.ejemplarEnVentaId
WHERE e.ejemplarEnVentaId = 1;

-- CONSULTA 5 (R.F.05): Consultar el contenido y subtotal del carrito de la compra
-- Muestra las líneas del carrito de 'Pau_tcg' junto con el subtotal de cada línea (67.00 €) y el total provisional.
SELECT
    ic.itemCarritoId,
    comp.nickname AS comprador,
    cc.nombreCarta,
    col.codigoColeccion,
    vend.nickname AS vendedor,
    e.idioma,
    e.estadoConservacion,
    e.precioUnitario,
    ic.cantidadSeleccionada,
    fn_subtotal_item_carrito(ic.itemCarritoId) AS subtotalItem,
    fn_total_carrito_comprador(comp.usuarioId) AS totalCarritoAcumulado,
    ic.fechaAgregado
FROM ItemsCarrito ic
INNER JOIN Usuarios comp ON ic.compradorId = comp.usuarioId
INNER JOIN EjemplaresEnVenta e ON ic.ejemplarEnVentaId = e.ejemplarEnVentaId
INNER JOIN CartasCatalogo cc ON e.cartaCatalogoId = cc.cartaCatalogoId
INNER JOIN Colecciones col  ON cc.coleccionId = col.coleccionId
INNER JOIN Usuarios vend ON e.vendedorId = vend.usuarioId
WHERE comp.nickname = 'Pau_tcg'
ORDER BY ic.fechaAgregado DESC;

-- CONSULTA 6 (R.F.06): Consultar el inventario de publicaciones propias
-- Lista todas las publicaciones de 'pokemaster_sev' filtrando por estado, incluyendo ofertaSlab (ACTIVA) y ofertaRaw (AGOTADA).
SELECT
    e.ejemplarEnVentaId,
    col.codigoColeccion,
    cc.nombreCarta,
    cc.numeroCarta,
    e.idioma,
    e.estadoConservacion,
    e.precioUnitario,
    e.stockDisponible,
    e.estadoPublicacion,
    e.esGraduada,
    cert.empresaCertificadora,
    cert.codigoCertificacion,
    cert.notaGraduacion,
    e.fechaPublicacion
FROM EjemplaresEnVenta e
INNER JOIN Usuarios u ON e.vendedorId = u.usuarioId
INNER JOIN CartasCatalogo cc ON e.cartaCatalogoId = cc.cartaCatalogoId
INNER JOIN Colecciones col ON cc.coleccionId = col.coleccionId
LEFT JOIN Certificaciones cert ON e.ejemplarEnVentaId = cert.ejemplarEnVentaId
WHERE u.nickname = 'pokemaster_sev'
  AND e.estadoPublicacion IN ('ACTIVA', 'AGOTADA', 'RETIRADA')
ORDER BY FIELD(e.estadoPublicacion, 'ACTIVA', 'AGOTADA', 'RETIRADA'), e.fechaPublicacion DESC;

-- CONSULTA 7 (R.F.07): Consultar el historial de pedidos realizados y su seguimiento
-- Lista los pedidos de 'danieh_tcg'
SELECT
    p.pedidoId,
    u.nickname AS comprador,
    p.fechaHoraCompra,
    p.estadoPedido,
    p.direccionEntrega,
    COALESCE(p.codigoSeguimiento, 'Pendiente de envío') AS codigoSeguimiento,
    COUNT(lp.lineaPedidoId) AS numeroLineas,
    fn_importe_total_pedido(p.pedidoId) AS importeTotal
FROM Pedidos p
INNER JOIN Usuarios u ON p.compradorId = u.usuarioId
INNER JOIN LineasPedido lp ON p.pedidoId = lp.pedidoId
WHERE u.nickname = 'danieh_tcg'
GROUP BY
    p.pedidoId,
    u.nickname,
    p.fechaHoraCompra,
    p.estadoPedido,
    p.direccionEntrega,
    p.codigoSeguimiento
ORDER BY p.fechaHoraCompra DESC;

-- CONSULTA 8 (R.F.08): Consultar el desglose y factura de un pedido
-- Muestra las líneas de pedido501 y del pedido 502 (donde el precio congelado 24.90 € permanece inmutable tras subir la oferta a 29.90 €).

SELECT
    p.pedidoId,
    p.fechaHoraCompra,
    p.estadoPedido,
    comp.nickname AS comprador,
    vend.nickname AS vendedor,
    cc.nombreCarta,
    col.codigoColeccion,
    lp.cantidadComprada,
    lp.precioUnitarioCongelado,
    e.precioUnitario AS precioActualPublicacion,
    fn_subtotal_linea_pedido(lp.lineaPedidoId) AS subtotalLinea,
    fn_importe_total_pedido(p.pedidoId) AS importeTotalPedido
FROM Pedidos p
INNER JOIN Usuarios comp ON p.compradorId = comp.usuarioId
INNER JOIN LineasPedido lp ON p.pedidoId = lp.pedidoId
INNER JOIN EjemplaresEnVenta e ON lp.ejemplarEnVentaId = e.ejemplarEnVentaId
INNER JOIN Usuarios vend ON e.vendedorId = vend.usuarioId
INNER JOIN CartasCatalogo cc ON e.cartaCatalogoId = cc.cartaCatalogoId
INNER JOIN Colecciones col ON cc.coleccionId = col.coleccionId
WHERE p.pedidoId IN (501, 502)
ORDER BY p.pedidoId ASC, lp.lineaPedidoId ASC;

-- CONSULTA 9 (R.F.09): Consultar los pedidos pendientes de envío
-- Muestra al vendedor 'pokemaster_sev' los pedidos en estado PAGADO que contienen ejemplares suyos y aún deben prepararse y enviarse.

SELECT
    p.pedidoId,
    p.fechaHoraCompra,
    comp.nickname AS comprador,
    comp.nombreCompleto AS nombreComprador,
    p.direccionEntrega,
    cc.nombreCarta,
    e.idioma,
    e.estadoConservacion,
    lp.cantidadComprada,
    lp.precioUnitarioCongelado,
    fn_subtotal_linea_pedido(lp.lineaPedidoId) AS subtotalLinea
FROM Pedidos p
INNER JOIN Usuarios comp  ON p.compradorId = comp.usuarioId
INNER JOIN LineasPedido lp ON p.pedidoId = lp.pedidoId
INNER JOIN EjemplaresEnVenta e ON lp.ejemplarEnVentaId = e.ejemplarEnVentaId
INNER JOIN Usuarios vend ON e.vendedorId = vend.usuarioId
INNER JOIN CartasCatalogo cc ON e.cartaCatalogoId = cc.cartaCatalogoId
WHERE vend.nickname = 'pokemaster_sev'
  AND p.estadoPedido = 'PAGADO'
ORDER BY p.fechaHoraCompra ASC;

-- CONSULTA 10 (R.F.10): Consultar el perfil de reputación y valoraciones de un vendedor
-- Muestra la reputación media de 'pokemaster_sev' (5.00) junto con el histórico de reseñas recibidas en sus pedidos entregados (val501)

SELECT DISTINCT
    vend.nickname AS vendedor,
    fn_reputacion_media_vendedor(vend.usuarioId) AS reputacionMedia,
    v.valoracionId,
    p.pedidoId,
    autor.nickname AS compradorAutor,
    v.puntuacion,
    v.comentarioResena,
    v.fechaValoracion
FROM Usuarios vend
INNER JOIN EjemplaresEnVenta e ON vend.usuarioId = e.vendedorId
INNER JOIN LineasPedido lp ON e.ejemplarEnVentaId = lp.ejemplarEnVentaId
INNER JOIN Pedidos p ON lp.pedidoId = p.pedidoId
INNER JOIN Valoraciones v  ON p.pedidoId = v.pedidoId
INNER JOIN Usuarios autor ON v.autorId = autor.usuarioId
WHERE vend.nickname = 'pokemaster_sev'
  AND p.estadoPedido = 'ENTREGADO'
ORDER BY v.fechaValoracion DESC;
