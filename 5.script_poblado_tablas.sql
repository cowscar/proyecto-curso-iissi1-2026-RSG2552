USE pokehub;

SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE Valoraciones;
TRUNCATE TABLE LineasPedido;
TRUNCATE TABLE Pedidos;
TRUNCATE TABLE ItemsCarrito;
TRUNCATE TABLE Certificaciones;
TRUNCATE TABLE EjemplaresEnVenta;
TRUNCATE TABLE CartasCatalogo;
TRUNCATE TABLE Colecciones;
TRUNCATE TABLE Usuarios;
SET FOREIGN_KEY_CHECKS = 1;

-- 1. USUARIOS:
INSERT INTO Usuarios (nickname, nombreCompleto, email, passwordHash, direccionPostal, fechaRegistro) VALUES
('pokemaster_sev', 'Óscar Fernández',     'oscar@us.es',     '$2a$10$X9v...', 'Calle Eneldo, Sevilla',                 '2026-01-15'),
('Pau_tcg',        'Pau Becerra',         'pau@us.es',       '$2a$10$K7m...', 'C/ Lolito 12, Málaga',                  '2026-02-10'),
('danieh_tcg',     'Daniel Yamal',        'daniel@us.es',    '$2a$10$K7m...', 'Avenida David Bustamante 12, Toledo',   '2026-02-10'),
('misty_cards',    'Lucía Gómez Navarro', 'lucia@pokehub.es','$2a$10$L4p...', 'Calle Betis 45, Sevilla',               '2026-02-20'),
('ash_ketchum_us', 'Carlos Ruiz Mendoza', 'carlos@pokehub.es','$2a$10$C8r...','Calle Luis Montoto 88, Sevilla',        '2026-03-10');

-- 2. COLECCIONES:
INSERT INTO Colecciones (codigoColeccion, nombreColeccion, serie, fechaLanzamiento, totalCartasOficiales) VALUES
('MEW', '151',                      'Escarlata y Purpura', '2023-09-22', 165),
('EVS', 'Cielos Evolutivos',        'Espada y Escudo',     '2021-08-27', 203),
('SVI', 'Escarlata y Purpura Base', 'Escarlata y Purpura', '2023-03-31', 198),
('BS1', 'Base Set',                 'Clásica',             '1999-01-09', 102);

-- 3. CARTAS DEL CATÁLOGO:
INSERT INTO CartasCatalogo (coleccionId, nombreCarta, numeroCarta, rareza, tipoCategoria, urlImagenOficial) VALUES
(1, 'Charizard ex',  '199/165', 'ILUSTRACION_ESPECIAL_RARA', 'Fuego',     'https://tcg.pokemon.com/mew199.png'),
(2, 'Umbreon VMAX',  '215/203', 'ILUSTRACION_ESPECIAL_RARA', 'Siniestro', 'https://tcg.pokemon.com/evs215.png'),
(1, 'Pikachu',       '173/165', 'ILUSTRACION_RARA',          'Rayo',      'https://tcg.pokemon.com/mew173.png'),
(1, 'Mew ex',        '151/165', 'ULTRA_RARA',                'Psíquico',  'https://tcg.pokemon.com/mew151.png'),
(2, 'Rayquaza VMAX', '218/203', 'ILUSTRACION_ESPECIAL_RARA', 'Dragón',    'https://tcg.pokemon.com/evs218.png'),
(3, 'Gardevoir ex',  '245/198', 'ILUSTRACION_ESPECIAL_RARA', 'Psíquico',  'https://tcg.pokemon.com/svi245.png'),
(4, 'Charizard',     '004/102', 'RARA_HOLO',                 'Fuego',     'https://tcg.pokemon.com/bs1004.png');

-- 4. EJEMPLARES EN VENTA Y CERTIFICACIONES
-- ID 1: pokemaster_sev publica carta Charizard ex:
CALL sp_publicar_ejemplar(
    1, 1, 'MINT', 'ESPANOL', 67.00, 1,
    'https://img.poke.es/slab849.jpg',
    TRUE, 'PSA', '84920174', 10.0, @ej1
);
UPDATE EjemplaresEnVenta
SET fechaPublicacion = '2026-10-20 10:00:00'
WHERE ejemplarEnVentaId = @ej1;

-- ID 2: pokemaster_sev publica carta Umbreon VMAX:
CALL sp_publicar_ejemplar(
    2, 1, 'NEAR_MINT', 'INGLES', 650.00, 1,
    'https://img.poke.es/umbreon_raw.jpg',
    FALSE, NULL, NULL, NULL, @ej2
);
UPDATE EjemplaresEnVenta
SET fechaPublicacion = '2026-10-10 09:00:00'
WHERE ejemplarEnVentaId = @ej2;

-- ID 3: misty_cards publica otra oferta de Charizard ex:
CALL sp_publicar_ejemplar(
    1, 4, 'NEAR_MINT', 'INGLES', 115.00, 2,
    'https://img.poke.es/charizard_raw_en.jpg',
    FALSE, NULL, NULL, NULL, @ej3
);

-- ID 4: ash_ketchum_us publica otra oferta de Charizard ex:
CALL sp_publicar_ejemplar(
    1, 5, 'LIGHTLY_PLAYED', 'ESPANOL', 52.50, 3,
    'https://img.poke.es/charizard_lp_es.jpg',
    FALSE, NULL, NULL, NULL, @ej4
);

-- ID 5: pokemaster_sev publica Pikachu:
CALL sp_publicar_ejemplar(
    3, 1, 'NEAR_MINT', 'JAPONES', 24.90, 4,
    'https://img.poke.es/pikachu_jp.jpg',
    FALSE, NULL, NULL, NULL, @ej5
);

-- ID 6: pokemaster_sev publica Mew ex y la retira:
CALL sp_publicar_ejemplar(
    4, 1, 'MODERATELY_PLAYED', 'ESPANOL', 12.00, 1,
    'https://img.poke.es/mew_mp.jpg',
    FALSE, NULL, NULL, NULL, @ej6
);
UPDATE EjemplaresEnVenta
SET estadoPublicacion = 'RETIRADA'
WHERE ejemplarEnVentaId = @ej6;

-- ID 7: misty_cards publica Rayquaza VMAX graduado por BGS:
CALL sp_publicar_ejemplar(
    5, 4, 'MINT', 'INGLES', 380.00, 1,
    'https://img.poke.es/rayquaza_bgs95.jpg',
    TRUE, 'BGS', '84920174', 9.5, @ej7
);

-- ID 8: Pau_tcg publica Gardevoir ex:
CALL sp_publicar_ejemplar(
    6, 2, 'NEAR_MINT', 'ESPANOL', 42.00, 2,
    'https://img.poke.es/gardevoir_es.jpg',
    FALSE, NULL, NULL, NULL, @ej8
);

-- ID 9: ash_ketchum_us publica Charizard Base Set:
CALL sp_publicar_ejemplar(
    7, 5, 'LIGHTLY_PLAYED', 'INGLES', 290.00, 1,
    'https://img.poke.es/charizard_bs1_cgc.jpg',
    TRUE, 'CGC', '40192837', 8.5, @ej9
);

-- 5. CARRITO DE LA COMPRA:
-- Pau_tcg añade 1 unidad de Charizar ex al carrito:
CALL sp_anadir_al_carrito(2, @ej1, 1);
UPDATE ItemsCarrito
SET fechaAgregado = '2026-10-27 11:15:00'
WHERE compradorId = 2 AND ejemplarEnVentaId = @ej1;

-- 6. PEDIDOS, LÍNEAS DE PEDIDO Y VALORACIONES
-- PEDIDO 501:
-- danieh_tcg formaliza un pedido del Umbreon WAN:
INSERT INTO Pedidos (pedidoId, compradorId, fechaHoraCompra, estadoPedido, direccionEntrega, codigoSeguimiento)
VALUES (501, 3, '2026-10-25 18:30:00', 'PAGADO', 'Avenida David Bustamante 12, Toledo', NULL);
SET @ped501 = 501;
INSERT INTO LineasPedido (pedidoId, ejemplarEnVentaId, cantidadComprada, precioUnitarioCongelado)
VALUES (@ped501, @ej2, 1, 650.00);

-- Envío con código de seguimiento:
CALL sp_registrar_envio_pedido(@ped501, 'PQ84920192ES');

-- Recepción del pedido:
UPDATE Pedidos
SET estadoPedido = 'ENTREGADO'
WHERE pedidoId = @ped501;

INSERT INTO Valoraciones (valoracionId, pedidoId, autorId, puntuacion, comentarioResena, fechaValoracion)
VALUES (
    501,
    @ped501,
    3,
    5,
    'Vendedor atractivo y carta bien protegida con sleeve y toploader, estado impecable',
    '2026-10-27 13:00:00'
);

-- PEDIDO 502:
-- misty_cards añade 2 unidades de Pikachu al carrito y formaliza pedido:
CALL sp_anadir_al_carrito(4, @ej5, 2);
CALL sp_formalizar_pedido(4, NULL, @ped502);

-- pokemaster_sev modifica posteriormente el precio de Pikachu:
UPDATE EjemplaresEnVenta
SET precioUnitario = 29.90
WHERE ejemplarEnVentaId = @ej5;

-- PEDIDO 503:
-- danieh_tcg compra 1 Gardevoir ex a Pau_tcg, se entrega y lo valora con 5 estrellas:
INSERT INTO Pedidos (compradorId, fechaHoraCompra, estadoPedido, direccionEntrega, codigoSeguimiento)
VALUES (3, '2026-10-18 16:00:00', 'PAGADO', 'Avenida David Bustamante 12, Toledo', NULL);
SET @ped503 = LAST_INSERT_ID();
INSERT INTO LineasPedido (pedidoId, ejemplarEnVentaId, cantidadComprada, precioUnitarioCongelado)
VALUES (@ped503, @ej8, 1, 42.00);
CALL sp_registrar_envio_pedido(@ped503, 'PQ77112233ES');
UPDATE Pedidos
SET estadoPedido = 'ENTREGADO'
WHERE pedidoId = @ped503;
INSERT INTO Valoraciones (pedidoId, autorId, puntuacion, comentarioResena, fechaValoracion)
VALUES (
    @ped503,
    3,
    5,
    'Trato excelente por parte de Pau_tcg, envío rápido y bien protegido.',
    '2026-10-21 12:30:00'
);

-- PEDIDO 504:
-- Daniel compra Charizard ex a Lucía:
INSERT INTO Pedidos (compradorId, fechaHoraCompra, estadoPedido, direccionEntrega, codigoSeguimiento)
VALUES (3, '2026-11-20 19:00:00', 'PAGADO', 'Avenida David Bustamante 12, Toledo', NULL);
SET @ped504 = LAST_INSERT_ID();
INSERT INTO LineasPedido (pedidoId, ejemplarEnVentaId, cantidadComprada, precioUnitarioCongelado)
VALUES (@ped504, @ej3, 1, 115.00);
CALL sp_registrar_envio_pedido(@ped504, 'PQ99001122ES');

-- Carrito adicional de ash_ketchum_us (ID 5) con stock disponible restante (1 de @ej8 y 1 de @ej3)
CALL sp_anadir_al_carrito(5, @ej8, 1);
CALL sp_anadir_al_carrito(5, @ej3, 1);


-- Prueba negativa 1: pokemaster_sev intenta añadir su propio Charmander ex (Autocompra)
-- CALL sp_anadir_al_carrito(1, 1, 1);

-- Prueba negativa 2: Intento de modificar el precio congelado de un pedido
-- UPDATE LineasPedido SET precioUnitarioCongelado = 1.00 WHERE pedidoId = 501;

-- Prueba negativa 3: Pau_tcg intenta añadir 10 unidades de Pikachu (Exceso de stock)
-- CALL sp_anadir_al_carrito(2, 5, 10);

-- Prueba negativa 4: Valoración sobre un pedido no entregado
-- INSERT INTO Valoraciones (pedidoId, autorId, puntuacion, comentarioResena)
-- VALUES (502, 4, 5, 'No debería permitirse valorar antes de la entrega.');

-- Prueba negativa 5: Valoración emitida por un usuario que no es comprador de un pedido
-- INSERT INTO Valoraciones (pedidoId, autorId, puntuacion, comentarioResena)
-- VALUES (501, 2, 1, 'Soy Pau_tcg intentando valorar un pedido de danieh_tcg.');

-- Prueba negativa 5: Segunda valoración sobre un pedido que ya tiene valoración
-- INSERT INTO Valoraciones (pedidoId, autorId, puntuacion, comentarioResena)
-- VALUES (501, 3, 4, 'Segunda reseña prohibida.');

-- Prueba negativa 5: Código de certificación duplicado en misma empresa
-- CALL sp_publicar_ejemplar(1, 4, 'MINT', 'ESPANOL', 90.00, 1, 'https://img.poke.es/dup.jpg', TRUE, 'PSA', '84920174', 10.0, @ejDup);
