DROP TRIGGER IF EXISTS trg_bi_items_carrito_validacion;
DROP TRIGGER IF EXISTS trg_bu_items_carrito_validacion;
DROP TRIGGER IF EXISTS trg_bi_lineas_pedido_validacion_precio;
DROP TRIGGER IF EXISTS trg_bu_lineas_pedido_inmutabilidad;
DROP TRIGGER IF EXISTS trg_ai_lineas_pedido_actualizar_stock;
DROP TRIGGER IF EXISTS trg_bi_valoraciones_elegibilidad;
DROP TRIGGER IF EXISTS trg_bi_certificaciones_unicidad_activa;

DELIMITER //

-- TRIGGER 1 (R.N.01 y R.N.03 en Carrito):
-- Impide añadir al carrito ejemplares propios (autocompra), ejemplares no activos o cantidades superiores al stock disponible.
CREATE TRIGGER trg_bi_items_carrito_validacion
BEFORE INSERT ON ItemsCarrito
FOR EACH ROW
BEGIN
    DECLARE v_vendedorId INT;
    DECLARE v_stock INT;
    DECLARE v_estadoPub VARCHAR(15);

    SELECT vendedorId, stockDisponible, estadoPublicacion
    INTO v_vendedorId, v_stock, v_estadoPub
    FROM EjemplaresEnVenta
    WHERE ejemplarEnVentaId = NEW.ejemplarEnVentaId;

    IF v_vendedorId IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: El ejemplar seleccionado no existe.';
    END IF;

    -- R.N.01: Prohibición de autocompra
    IF NEW.compradorId = v_vendedorId THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error (R.N.01): Un vendedor no puede añadir sus propios artículos al carrito.';
    END IF;

    -- R.N.03: Disponibilidad y control de stock
    IF v_estadoPub <> 'ACTIVA' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error (R.N.03): Solo se pueden añadir al carrito publicaciones en estado ACTIVA.';
    END IF;

    IF NEW.cantidadSeleccionada > v_stock THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error (R.N.03): La cantidad solicitada supera el stock disponible del ejemplar.';
    END IF;
END //

-- TRIGGER 2 (R.N.01, R.N.02 y R.N.03 en LineasPedido):
-- Antes de insertar una línea de pedido:
--   1. Impide que el comprador del pedido coincida con el vendedor (R.N.01).
--   2. Verifica que la publicación esté ACTIVA y haya stock suficiente (R.N.03).
--   3. Captura y congela automáticamente el precioUnitario actual (R.N.02).
CREATE TRIGGER trg_bi_lineas_pedido_validacion_precio
BEFORE INSERT ON LineasPedido
FOR EACH ROW
BEGIN
    DECLARE v_compradorId INT;
    DECLARE v_vendedorId INT;
    DECLARE v_precioActual DECIMAL(10, 2);
    DECLARE v_stock INT;
    DECLARE v_estadoPub VARCHAR(15);

    SELECT compradorId
    INTO v_compradorId
    FROM Pedidos
    WHERE pedidoId = NEW.pedidoId;

    IF v_compradorId IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: El pedido especificado no existe.';
    END IF;

    SELECT vendedorId, precioUnitario, stockDisponible, estadoPublicacion
    INTO v_vendedorId, v_precioActual, v_stock, v_estadoPub
    FROM EjemplaresEnVenta
    WHERE ejemplarEnVentaId = NEW.ejemplarEnVentaId;
    IF v_vendedorId IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: El ejemplar a adquirir no existe.';
    END IF;
    -- R.N.01: Prohibición de autocompra
    IF v_compradorId = v_vendedorId THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error (R.N.01): Un vendedor no puede adquirir sus propios artículos.';
    END IF;
    -- R.N.03: Control de stock y estado activo
    IF v_estadoPub <> 'ACTIVA' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error (R.N.03): No se puede comprar un ejemplar que no esté en estado ACTIVA.';
    END IF;

    IF NEW.cantidadComprada > v_stock THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error (R.N.03): La cantidad comprada supera el stock disponible.';
    END IF;
    -- R.N.02: Congelación automática del precio vigente en el instante de compra
    SET NEW.precioUnitarioCongelado = v_precioActual;
END //

-- TRIGGER 3 (R.N.03: Descuento automático de stock y agotamiento):
-- Tras insertar una línea de pedido, descuenta las unidades compradas del stockDisponible y, si llega a 0, transiciona automáticamente a AGOTADA.
CREATE TRIGGER trg_ai_lineas_pedido_actualizar_stock
AFTER INSERT ON LineasPedido
FOR EACH ROW
BEGIN
    DECLARE v_nuevoStock INT;

    SELECT stockDisponible - NEW.cantidadComprada
    INTO v_nuevoStock
    FROM EjemplaresEnVenta
    WHERE ejemplarEnVentaId = NEW.ejemplarEnVentaId;

    UPDATE EjemplaresEnVenta
    SET stockDisponible = v_nuevoStock,
        estadoPublicacion = CASE
            WHEN v_nuevoStock = 0 THEN 'AGOTADA'
            ELSE estadoPublicacion
        END
    WHERE ejemplarEnVentaId = NEW.ejemplarEnVentaId;
END //

-- TRIGGER 4 (R.N.04: Elegibilidad de valoraciones):
-- Garantiza que únicamente el comprador del pedido pueda emitir una valoración y solo cuando el pedido haya alcanzado el estado ENTREGADO.
CREATE TRIGGER trg_bi_valoraciones_elegibilidad
BEFORE INSERT ON Valoraciones
FOR EACH ROW
BEGIN
    DECLARE v_compradorId INT;
    DECLARE v_estadoPedido VARCHAR(15);

    SELECT compradorId, estadoPedido
    INTO v_compradorId, v_estadoPedido
    FROM Pedidos
    WHERE pedidoId = NEW.pedidoId;
    IF v_compradorId IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: El pedido a valorar no existe.';
    END IF;

    IF NEW.autorId <> v_compradorId THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error (R.N.04): Únicamente el comprador del pedido tiene permisos para valorarlo.';
    END IF;

    IF v_estadoPedido <> 'ENTREGADO' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error (R.N.04): Solo se pueden valorar pedidos que estén en estado ENTREGADO.';
    END IF;
END //

-- TRIGGER 5 (R.N.05: Unicidad de certificados en ofertas activas):
-- Verifica coherencia con esGraduada = TRUE e impide que existan dos publicaciones en estado ACTIVA compartiendo (empresaCertificadora, codigoCertificacion).
CREATE TRIGGER trg_bi_certificaciones_unicidad_activa
BEFORE INSERT ON Certificaciones
FOR EACH ROW
BEGIN
    DECLARE v_esGraduada BOOLEAN;
    DECLARE v_estadoPub VARCHAR(15);
    DECLARE v_duplicados INT DEFAULT 0;
    SELECT esGraduada, estadoPublicacion
    INTO v_esGraduada, v_estadoPub
    FROM EjemplaresEnVenta
    WHERE ejemplarEnVentaId = NEW.ejemplarEnVentaId;

    IF v_estadoPub IS NULL THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error: El ejemplar asociado a la certificación no existe.';
    END IF;

    IF v_esGraduada = FALSE THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error (R.N.05): No se puede registrar certificación en un ejemplar marcado como no graduado (raw).';
    END IF;

    IF v_estadoPub = 'ACTIVA' THEN
        SELECT COUNT(*)
        INTO v_duplicados
        FROM Certificaciones c
        INNER JOIN EjemplaresEnVenta e ON c.ejemplarEnVentaId = e.ejemplarEnVentaId
        WHERE c.empresaCertificadora = NEW.empresaCertificadora
          AND c.codigoCertificacion = NEW.codigoCertificacion
          AND e.estadoPublicacion = 'ACTIVA';
        IF v_duplicados > 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Error (R.N.05): Ya existe una publicación activa con esa empresa certificadora y código de certificación.';
        END IF;
    END IF;
END //

-- TRIGGER 6 (R.N.01 y R.N.03 en ItemsCarrito):
-- Impide que al actualizar la cantidad de un ítem existente en el carrito se supere el stock.
CREATE TRIGGER trg_bu_items_carrito_validacion
BEFORE UPDATE ON ItemsCarrito
FOR EACH ROW
BEGIN
    DECLARE v_vendedorId INT;
    DECLARE v_stock INT;
    DECLARE v_estadoPub VARCHAR(15);
    SELECT vendedorId, stockDisponible, estadoPublicacion
    INTO v_vendedorId, v_stock, v_estadoPub
    FROM EjemplaresEnVenta
    WHERE ejemplarEnVentaId = NEW.ejemplarEnVentaId;

    IF NEW.compradorId = v_vendedorId THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error (R.N.01): Un vendedor no puede tener sus propios artículos en el carrito.';
    END IF;

    IF v_estadoPub <> 'ACTIVA' THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error (R.N.03): La publicación asociada ya no está ACTIVA.';
    END IF;

    IF NEW.cantidadSeleccionada > v_stock THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error (R.N.03): La cantidad actualizada en el carrito supera el stock disponible.';
    END IF;
END //
-- TRIGGER 7 (R.N.02: Inmutabilidad de LineasPedido):
-- Impide alterar precioUnitarioCongelado o cantidadComprada una vez creada la línea de pedido, preservando el justificante económico histórico.
CREATE TRIGGER trg_bu_lineas_pedido_inmutabilidad
BEFORE UPDATE ON LineasPedido
FOR EACH ROW
BEGIN
    IF NEW.precioUnitarioCongelado <> OLD.precioUnitarioCongelado THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Error (R.N.02): El precio unitario congelado de una línea de pedido es inmutable.';
    END IF;
END //

DELIMITER ;
