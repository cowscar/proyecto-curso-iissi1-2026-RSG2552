USE pokehub;

DROP FUNCTION IF EXISTS fn_reputacion_media_vendedor;
DROP FUNCTION IF EXISTS fn_subtotal_item_carrito;
DROP FUNCTION IF EXISTS fn_total_carrito_comprador;
DROP FUNCTION IF EXISTS fn_subtotal_linea_pedido;
DROP FUNCTION IF EXISTS fn_importe_total_pedido;
DROP PROCEDURE IF EXISTS sp_publicar_ejemplar;
DROP PROCEDURE IF EXISTS sp_anadir_al_carrito;
DROP PROCEDURE IF EXISTS sp_formalizar_pedido;
DROP PROCEDURE IF EXISTS sp_registrar_envio_pedido;
DROP PROCEDURE IF EXISTS sp_cancelar_pedido;

DELIMITER //

-- BLOQUE A: FUNCIONES
-- FUNCIÓN 1: fn_reputacion_media_vendedor
-- Calcula el atributo derivado Usuario./reputacionMedia a partir de las valoraciones únicas asociadas a pedidos que contienen ejemplares del vendedor.
CREATE FUNCTION fn_reputacion_media_vendedor(p_vendedorId INT)
RETURNS DECIMAL(3, 2)
READS SQL DATA
BEGIN
    DECLARE v_media DECIMAL(3, 2);

    SELECT COALESCE(ROUND(AVG(val_unicas.puntuacion), 2), 0.00)
    INTO v_media
    FROM (
        SELECT DISTINCT v.valoracionId, v.puntuacion
        FROM Valoraciones v
        INNER JOIN Pedidos p ON v.pedidoId = p.pedidoId
        INNER JOIN LineasPedido lp ON p.pedidoId = lp.pedidoId
        INNER JOIN EjemplaresEnVenta e ON lp.ejemplarEnVentaId = e.ejemplarEnVentaId
        WHERE e.vendedorId = p_vendedorId
    ) AS val_unicas;

    RETURN v_media;
END //

-- FUNCIÓN 2: fn_subtotal_item_carrito
-- Calcula el atributo derivado ItemCarrito./subtotalItem: cantidadSeleccionada * EjemplaresEnVenta.precioUnitario.
CREATE FUNCTION fn_subtotal_item_carrito(p_itemCarritoId INT)
RETURNS DECIMAL(10, 2)
READS SQL DATA
BEGIN
    DECLARE v_subtotal DECIMAL(10, 2);

    SELECT COALESCE(ic.cantidadSeleccionada * e.precioUnitario, 0.00)
    INTO v_subtotal
    FROM ItemsCarrito ic
    INNER JOIN EjemplaresEnVenta e ON ic.ejemplarEnVentaId = e.ejemplarEnVentaId
    WHERE ic.itemCarritoId = p_itemCarritoId;

    RETURN COALESCE(v_subtotal, 0.00);
END //

-- FUNCIÓN 3: fn_total_carrito_comprador
-- Calcula el importe provisional acumulado de toda la cesta de un comprador
CREATE FUNCTION fn_total_carrito_comprador(p_compradorId INT)
RETURNS DECIMAL(10, 2)
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(10, 2);

    SELECT COALESCE(SUM(ic.cantidadSeleccionada * e.precioUnitario), 0.00)
    INTO v_total
    FROM ItemsCarrito ic
    INNER JOIN EjemplaresEnVenta e ON ic.ejemplarEnVentaId = e.ejemplarEnVentaId
    WHERE ic.compradorId = p_compradorId;

    RETURN v_total;
END //


-- FUNCIÓN 4: fn_subtotal_linea_pedido
-- Calcula el atributo derivado LineaPedido./subtotalLinea usando el precio congelado en el momento de la compra.
CREATE FUNCTION fn_subtotal_linea_pedido(p_lineaPedidoId INT)
RETURNS DECIMAL(10, 2)
READS SQL DATA
BEGIN
    DECLARE v_subtotal DECIMAL(10, 2);

    SELECT COALESCE(lp.cantidadComprada * lp.precioUnitarioCongelado, 0.00)
    INTO v_subtotal
    FROM LineasPedido lp
    WHERE lp.lineaPedidoId = p_lineaPedidoId;

    RETURN COALESCE(v_subtotal, 0.00);
END //

-- FUNCIÓN 5: fn_importe_total_pedido
-- Calcula el atributo derivado Pedido./importeTotal sumando el subtotal de todas las líneas asociadas a un pedido.
CREATE FUNCTION fn_importe_total_pedido(p_pedidoId INT)
RETURNS DECIMAL(10, 2)
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(10, 2);

    SELECT COALESCE(SUM(lp.cantidadComprada * lp.precioUnitarioCongelado), 0.00)
    INTO v_total
    FROM LineasPedido lp
    WHERE lp.pedidoId = p_pedidoId;

    RETURN v_total;
END //

-- BLOQUE B: PROCEDIMIENTOS ALMACENADOS
-- PROCEDIMIENTO 1: sp_publicar_ejemplar
-- Registra una nueva oferta física en EjemplaresEnVenta y, si esGraduada = TRUE, inserta su Certificacion asociada dentro de una única transacción atómica.
CREATE PROCEDURE sp_publicar_ejemplar(
    IN  p_cartaCatalogoId INT,
    IN  p_vendedorId INT,
    IN  p_estadoConservacion VARCHAR(25),
    IN  p_idioma VARCHAR(20),
    IN  p_precioUnitario DECIMAL(10, 2),
    IN  p_stockDisponible INT,
    IN  p_urlFotografiasReales VARCHAR(255),
    IN  p_esGraduada   BOOLEAN,
    IN  p_empresaCertificadora VARCHAR(10),
    IN  p_codigoCertificacion VARCHAR(50),
    IN  p_notaGraduacion DECIMAL(3, 1),
    OUT p_ejemplarEnVentaId INT
)
BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    IF p_esGraduada = TRUE AND (
        p_empresaCertificadora IS NULL
        OR p_codigoCertificacion IS NULL
        OR TRIM(p_codigoCertificacion) = ''
        OR p_notaGraduacion IS NULL
    ) THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: Un ejemplar graduado debe incluir empresa certificadora, código y nota de graduación.';
    END IF;

    START TRANSACTION;

    INSERT INTO EjemplaresEnVenta (
        cartaCatalogoId, vendedorId, estadoConservacion, idioma,
        precioUnitario, stockDisponible, urlFotografiasReales,
        fechaPublicacion, estadoPublicacion, esGraduada
    )
    VALUES (
        p_cartaCatalogoId, p_vendedorId, p_estadoConservacion, p_idioma,
        p_precioUnitario, p_stockDisponible, p_urlFotografiasReales,
        NOW(), IF(p_stockDisponible > 0, 'ACTIVA', 'AGOTADA'), p_esGraduada
    );

    SET p_ejemplarEnVentaId = LAST_INSERT_ID();

    IF p_esGraduada = TRUE THEN
        INSERT INTO Certificaciones (
            ejemplarEnVentaId, empresaCertificadora, codigoCertificacion, notaGraduacion
        )
        VALUES (
            p_ejemplarEnVentaId, p_empresaCertificadora, p_codigoCertificacion, p_notaGraduacion
        );
    END IF;

    COMMIT;
END //

-- PROCEDIMIENTO 2: sp_anadir_al_carrito
-- Añade un ejemplar al carrito del comprador o incrementa su cantidad si ya estaba presente.
CREATE PROCEDURE sp_anadir_al_carrito(
    IN p_compradorId       INT,
    IN p_ejemplarEnVentaId INT,
    IN p_cantidad          INT
)
BEGIN
    IF p_cantidad IS NULL OR p_cantidad <= 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: La cantidad a añadir al carrito debe ser mayor que 0.';
    END IF;
    INSERT INTO ItemsCarrito (compradorId, ejemplarEnVentaId, cantidadSeleccionada, fechaAgregado)
    VALUES (p_compradorId, p_ejemplarEnVentaId, p_cantidad, NOW())
    ON DUPLICATE KEY UPDATE
        cantidadSeleccionada = cantidadSeleccionada + p_cantidad,
        fechaAgregado = NOW();
END //

-- PROCEDIMIENTO 3: sp_formalizar_pedido
-- Convierte el carrito completo de un comprador en un Pedido con sus LineasPedido mediante operación por conjuntos dentro de una transacción atómica.
CREATE PROCEDURE sp_formalizar_pedido(
    IN  p_compradorId INT,
    IN  p_direccionEntrega VARCHAR(255),
    OUT p_pedidoId INT
)
BEGIN
    DECLARE v_numItems  INT DEFAULT 0;
    DECLARE v_existeUsuario  INT DEFAULT 0;
    DECLARE v_direccionFinal VARCHAR(255);
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;
    SELECT COUNT(*) INTO v_existeUsuario
    FROM Usuarios
    WHERE usuarioId = p_compradorId;

    IF v_existeUsuario = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: El comprador especificado no existe.';
    END IF;
    SELECT COUNT(*) INTO v_numItems
    FROM ItemsCarrito
    WHERE compradorId = p_compradorId;

    IF v_numItems = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: No se puede formalizar un pedido con el carrito vacío.';
    END IF;
    IF p_direccionEntrega IS NOT NULL AND TRIM(p_direccionEntrega) <> '' THEN
        SET v_direccionFinal = p_direccionEntrega;
    ELSE
        SELECT direccionPostal INTO v_direccionFinal
        FROM Usuarios
        WHERE usuarioId = p_compradorId;
    END IF;

    START TRANSACTION;
    INSERT INTO Pedidos (compradorId, fechaHoraCompra, estadoPedido, direccionEntrega, codigoSeguimiento)
    VALUES (p_compradorId, NOW(), 'PAGADO', v_direccionFinal, NULL);
    SET p_pedidoId = LAST_INSERT_ID();
    INSERT INTO LineasPedido (pedidoId, ejemplarEnVentaId, cantidadComprada, precioUnitarioCongelado)
    SELECT p_pedidoId, ic.ejemplarEnVentaId, ic.cantidadSeleccionada, 0.01
    FROM ItemsCarrito ic
    WHERE ic.compradorId = p_compradorId;
    DELETE FROM ItemsCarrito
    WHERE compradorId = p_compradorId;
    COMMIT;
END //
-- PROCEDIMIENTO 4: sp_registrar_envio_pedido
-- Transiciona un pedido en estado PAGADO a ENVIADO registrando su código de  seguimiento logístico (tracking).
CREATE PROCEDURE sp_registrar_envio_pedido(
    IN p_pedidoId INT,
    IN p_codigoSeguimiento VARCHAR(100)
)
BEGIN
    DECLARE v_estadoActual VARCHAR(15);
    DECLARE v_existe INT DEFAULT 0;

    IF p_codigoSeguimiento IS NULL OR TRIM(p_codigoSeguimiento) = '' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: Debe especificarse un código de seguimiento válido.';
    END IF;

    SELECT COUNT(*) INTO v_existe
    FROM Pedidos
    WHERE pedidoId = p_pedidoId;

    IF v_existe = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: El pedido especificado no existe.';
    END IF;

    SELECT estadoPedido INTO v_estadoActual
    FROM Pedidos
    WHERE pedidoId = p_pedidoId;

    IF v_estadoActual <> 'PAGADO' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: Solo se puede registrar envío sobre pedidos en estado PAGADO.';
    END IF;

    UPDATE Pedidos
    SET estadoPedido = 'ENVIADO',
        codigoSeguimiento = p_codigoSeguimiento
    WHERE pedidoId = p_pedidoId;
END //

-- PROCEDIMIENTO 5: sp_cancelar_pedido
-- Cancela un pedido que aún esté en estado PAGADO y restituye el stock de todas sus líneas mediante un UPDATE con JOIN, reactivando automáticamente los ejemplares que habían quedado en estado AGOTADA.
CREATE PROCEDURE sp_cancelar_pedido(
    IN p_pedidoId INT
)
BEGIN
    DECLARE v_estadoActual VARCHAR(15);
    DECLARE v_existe INT DEFAULT 0;

    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        RESIGNAL;
    END;

    SELECT COUNT(*) INTO v_existe
    FROM Pedidos
    WHERE pedidoId = p_pedidoId;

    IF v_existe = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: El pedido especificado no existe.';
    END IF;

    SELECT estadoPedido INTO v_estadoActual
    FROM Pedidos
    WHERE pedidoId = p_pedidoId;

    IF v_estadoActual <> 'PAGADO' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: Solo se pueden cancelar pedidos que aún estén en estado PAGADO.';
    END IF;

    START TRANSACTION;
    UPDATE EjemplaresEnVenta e
    INNER JOIN LineasPedido lp ON e.ejemplarEnVentaId = lp.ejemplarEnVentaId
    SET e.stockDisponible = e.stockDisponible + lp.cantidadComprada,
        e.estadoPublicacion = CASE
            WHEN e.estadoPublicacion = 'AGOTADA' THEN 'ACTIVA'
            ELSE e.estadoPublicacion
        END
    WHERE lp.pedidoId = p_pedidoId;

    UPDATE Pedidos
    SET estadoPedido = 'CANCELADO'
    WHERE pedidoId = p_pedidoId;

    COMMIT;
END //

DELIMITER ;
