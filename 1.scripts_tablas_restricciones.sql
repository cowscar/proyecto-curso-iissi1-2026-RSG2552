CREATE DATABASE IF NOT EXISTS pokehub
    CHARACTER SET utf8mb4
    COLLATE utf8mb4_unicode_ci;

USE pokehub;

DROP TABLE IF EXISTS Valoraciones;
DROP TABLE IF EXISTS LineasPedido;
DROP TABLE IF EXISTS Pedidos;
DROP TABLE IF EXISTS ItemsCarrito;
DROP TABLE IF EXISTS Certificaciones;
DROP TABLE IF EXISTS EjemplaresEnVenta;
DROP TABLE IF EXISTS CartasCatalogo;
DROP TABLE IF EXISTS Colecciones;
DROP TABLE IF EXISTS Usuarios;

-- 1. Usuarios

CREATE TABLE Usuarios (
    usuarioId INT AUTO_INCREMENT,
    nickname VARCHAR(50) NOT NULL,
    nombreCompleto VARCHAR(120) NOT NULL,
    email VARCHAR(120) NOT NULL,
    passwordHash VARCHAR(255) NOT NULL,
    direccionPostal VARCHAR(255) NOT NULL,
    fechaRegistro DATE NOT NULL,
    CONSTRAINT pk_usuarios PRIMARY KEY (usuarioId),
    CONSTRAINT ak_usuarios_nick UNIQUE (nickname),
    CONSTRAINT ak_usuarios_email UNIQUE (email),
    CONSTRAINT ck_usuarios_email CHECK (email LIKE '%@%.%')
) ENGINE=InnoDB;

-- 2. Colecciones

CREATE TABLE Colecciones (
    coleccionId INT AUTO_INCREMENT,
    codigoColeccion VARCHAR(20) NOT NULL,
    nombreColeccion VARCHAR(120) NOT NULL,
    serie VARCHAR(100) NOT NULL,
    fechaLanzamiento DATE NOT NULL,
    totalCartasOficiales INT NOT NULL,
    CONSTRAINT pk_colecciones PRIMARY KEY (coleccionId),
    CONSTRAINT ak_colecciones_codigo UNIQUE (codigoColeccion),
    CONSTRAINT ck_colecciones_total  CHECK (totalCartasOficiales > 0)
) ENGINE=InnoDB;

-- 3. CartasCatalogo

CREATE TABLE CartasCatalogo (
    cartaCatalogoId INT AUTO_INCREMENT,
    coleccionId INT NOT NULL,
    nombreCarta VARCHAR(120) NOT NULL,
    numeroCarta VARCHAR(20)  NOT NULL,
    rareza VARCHAR(30)  NOT NULL,
    tipoCategoria VARCHAR(50)  NOT NULL,
    urlImagenOficial VARCHAR(255) NOT NULL,

    CONSTRAINT pk_cartas_catalogo PRIMARY KEY (cartaCatalogoId),
    CONSTRAINT fk_cartas_coleccion FOREIGN KEY (coleccionId)
        REFERENCES Colecciones (coleccionId)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT ak_cartas_coleccion_num UNIQUE (coleccionId, numeroCarta),
    CONSTRAINT ck_cartas_rareza CHECK (rareza IN (
        'COMUN',
        'INFRECUENTE',
        'RARA',
        'RARA_HOLO',
        'ULTRA_RARA',
        'ILUSTRACION_RARA',
        'ILUSTRACION_ESPECIAL_RARA',
        'HIPER_RARA'
    ))
) ENGINE=InnoDB;

-- 4. EjemplaresEnVenta

CREATE TABLE EjemplaresEnVenta (
    ejemplarEnVentaId INT AUTO_INCREMENT,
    cartaCatalogoId INT NOT NULL,
    vendedorId INT NOT NULL,
    estadoConservacion VARCHAR(25) NOT NULL,
    idioma VARCHAR(20) NOT NULL,
    precioUnitario DECIMAL(10, 2) NOT NULL,
    stockDisponible INT NOT NULL,
    urlFotografiasReales VARCHAR(255) NOT NULL,
    fechaPublicacion DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    estadoPublicacion VARCHAR(15) NOT NULL DEFAULT 'ACTIVA',
    esGraduada BOOLEAN NOT NULL DEFAULT FALSE,
    CONSTRAINT pk_ejemplares PRIMARY KEY (ejemplarEnVentaId),
    CONSTRAINT fk_ejemplares_carta FOREIGN KEY (cartaCatalogoId)
        REFERENCES CartasCatalogo (cartaCatalogoId)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT fk_ejemplares_vendedor FOREIGN KEY (vendedorId)
        REFERENCES Usuarios (usuarioId)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT ck_ejemplares_estado_con CHECK (estadoConservacion IN (
        'MINT',
        'NEAR_MINT',
        'LIGHTLY_PLAYED',
        'MODERATELY_PLAYED',
        'HEAVILY_PLAYED',
        'DAMAGED'
    )),
    CONSTRAINT ck_ejemplares_idioma CHECK (idioma IN (
        'ESPANOL',
        'INGLES',
        'JAPONES',
        'FRANCES',
        'ALEMAN',
        'ITALIANO'
    )),
    CONSTRAINT ck_ejemplares_precio CHECK (precioUnitario > 0),
    CONSTRAINT ck_ejemplares_stock CHECK (stockDisponible >= 0),
    CONSTRAINT ck_ejemplares_estado_pub CHECK (estadoPublicacion IN (
        'ACTIVA',
        'AGOTADA',
        'RETIRADA'
    )),
    CONSTRAINT ck_ejemplares_stock_act  CHECK (
        NOT (estadoPublicacion = 'ACTIVA' AND stockDisponible = 0)
    )
) ENGINE=InnoDB;

-- 5. Certificaciones

CREATE TABLE Certificaciones (
    certificacionId INT AUTO_INCREMENT,
    ejemplarEnVentaId INT NOT NULL,
    empresaCertificadora VARCHAR(10) NOT NULL,
    codigoCertificacion VARCHAR(50) NOT NULL,
    notaGraduacion DECIMAL(3, 1) NOT NULL,

    CONSTRAINT pk_certificaciones PRIMARY KEY (certificacionId),
    CONSTRAINT fk_certificaciones_ejemp FOREIGN KEY (ejemplarEnVentaId)
        REFERENCES EjemplaresEnVenta (ejemplarEnVentaId)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT ak_certificaciones_ejemp UNIQUE (ejemplarEnVentaId),
    CONSTRAINT ck_certificaciones_empresa CHECK (empresaCertificadora IN ('PSA', 'BGS', 'CGC')),
    CONSTRAINT ck_certificaciones_nota CHECK (notaGraduacion >= 1.0 AND notaGraduacion <= 10.0)
) ENGINE=InnoDB;

-- 6. ItemsCarrito

CREATE TABLE ItemsCarrito (
    itemCarritoId INT AUTO_INCREMENT,
    compradorId INT NOT NULL,
    ejemplarEnVentaId INT NOT NULL,
    cantidadSeleccionada INT NOT NULL,
    fechaAgregado  DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT pk_items_carrito PRIMARY KEY (itemCarritoId),
    CONSTRAINT fk_carrito_comprador FOREIGN KEY (compradorId)
        REFERENCES Usuarios (usuarioId)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_carrito_ejemplar FOREIGN KEY (ejemplarEnVentaId)
        REFERENCES EjemplaresEnVenta (ejemplarEnVentaId)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT ak_carrito_comp_ejemplar UNIQUE (compradorId, ejemplarEnVentaId),
    CONSTRAINT ck_carrito_cantidad CHECK (cantidadSeleccionada > 0)
) ENGINE=InnoDB;

-- 7. Pedidos

CREATE TABLE Pedidos (
    pedidoId INT AUTO_INCREMENT,
    compradorId INT NOT NULL,
    fechaHoraCompra DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    estadoPedido VARCHAR(15) NOT NULL DEFAULT 'PAGADO',
    direccionEntrega VARCHAR(255) NOT NULL,
    codigoSeguimiento VARCHAR(100) NULL,

    CONSTRAINT pk_pedidos PRIMARY KEY (pedidoId),
    CONSTRAINT fk_pedidos_comprador FOREIGN KEY (compradorId)
        REFERENCES Usuarios (usuarioId)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT ak_pedidos_seguimiento UNIQUE (codigoSeguimiento),
    CONSTRAINT ck_pedidos_estado CHECK (estadoPedido IN (
        'PAGADO',
        'ENVIADO',
        'ENTREGADO',
        'CANCELADO'
    ))
) ENGINE=InnoDB;

-- 8. LineasPedido

CREATE TABLE LineasPedido (
    lineaPedidoId INT AUTO_INCREMENT,
    pedidoId INT NOT NULL,
    ejemplarEnVentaId INT NOT NULL,
    cantidadComprada INT NOT NULL,
    precioUnitarioCongelado DECIMAL(10, 2) NOT NULL,

    CONSTRAINT pk_lineas_pedido PRIMARY KEY (lineaPedidoId),
    CONSTRAINT fk_lineas_pedido FOREIGN KEY (pedidoId)
        REFERENCES Pedidos (pedidoId)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_lineas_ejemplar FOREIGN KEY (ejemplarEnVentaId)
        REFERENCES EjemplaresEnVenta (ejemplarEnVentaId)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT ak_lineas_ped_ejemplar  UNIQUE (pedidoId, ejemplarEnVentaId),
    CONSTRAINT ck_lineas_cantidad CHECK (cantidadComprada > 0),
    CONSTRAINT ck_lineas_precio CHECK (precioUnitarioCongelado > 0)
) ENGINE=InnoDB;

-- 9. Valoraciones

CREATE TABLE Valoraciones (
    valoracionId INT AUTO_INCREMENT,
    pedidoId INT NOT NULL,
    autorId INT NOT NULL,
    puntuacion INT NOT NULL,
    comentarioResena VARCHAR(1000) NOT NULL,
    fechaValoracion  DATETIME  NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT pk_valoraciones PRIMARY KEY (valoracionId),
    CONSTRAINT fk_valoraciones_pedido FOREIGN KEY (pedidoId)
        REFERENCES Pedidos (pedidoId)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_valoraciones_autor FOREIGN KEY (autorId)
        REFERENCES Usuarios (usuarioId)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT ak_valoraciones_pedido UNIQUE (pedidoId),
    CONSTRAINT ck_valoraciones_puntuacion CHECK (puntuacion BETWEEN 1 AND 5)
) ENGINE=InnoDB;
