create database BDWilliamsAgribusiness

use BDWilliamsAgribusiness

CREATE TABLE SegmentoCliente (
    IdSegmento int PRIMARY KEY IDENTITY(1,1),
    NombreSegmento varchar(50) UNIQUE NOT NULL,
    Descripcion varchar(200) NULL
);


CREATE TABLE Cliente (
    IdCliente int PRIMARY KEY IDENTITY(1,1),
    CodigoCliente varchar(20) UNIQUE NOT NULL,
    TipoIdentificacion varchar(20) NOT NULL,
    NumeroIdentificacion varchar(20) UNIQUE NOT NULL,
    RazonSocial varchar(150) NOT NULL,
    NombreComercial varchar(150) NULL,
    IdSegmento int NOT NULL,
    EstadoCliente varchar(15) NOT NULL,
    FechaRegistro date NOT NULL,
    DireccionFiscal varchar(250) NOT NULL,
    Provincia varchar(50) NOT NULL,
    Canton varchar(50) NOT NULL,
    TelefonoPrincipal varchar(20) NULL,
    CorreoFacturacion varchar(100) NOT NULL,
    Moneda char(3) NOT NULL,
    LimiteCredito decimal(12,2) NOT NULL,
    DiasCredito int NOT NULL,
    RequiereTrazabilidad bit NOT NULL,
    RequisitosEspeciales varchar(500) NULL,
    FechaModificacion datetime NULL,
    Observaciones varchar(500) NULL,
    FOREIGN KEY (IdSegmento) REFERENCES SegmentoCliente(IdSegmento)
);


CREATE TABLE ContactoCliente (
    IdContacto int PRIMARY KEY IDENTITY(1,1),
    IdCliente int NOT NULL,
    Nombre varchar(80) NOT NULL,
    Apellidos varchar(100) NOT NULL,
    Cargo varchar(80) NULL,
    RolContacto varchar(30) NOT NULL,
    Telefono varchar(20) NULL,
    WhatsApp varchar(20) NULL,
    Correo varchar(100) NOT NULL,
    MedioPreferido varchar(15) NULL,
    EsContactoPrincipal bit NOT NULL,
    Activo bit NOT NULL,
    FechaRegistro date NOT NULL,
    FOREIGN KEY (IdCliente) REFERENCES Cliente(IdCliente)
);

CREATE TABLE Contrato (
    IdContrato int PRIMARY KEY IDENTITY(1,1),
    NumeroContrato varchar(20) UNIQUE NOT NULL,
    IdCliente int NOT NULL,
    TipoContrato varchar(25) NOT NULL,
    FechaInicio date NOT NULL,
    FechaFin date NOT NULL,
    EstadoContrato varchar(15) NOT NULL,
    FrecuenciaEntrega varchar(15) NOT NULL,
    Moneda char(3) NOT NULL,
    MontoEstimado decimal(14,2) NOT NULL,
    DiasCredito int NOT NULL,
    PorcentajeAnticipo decimal(5,2) NOT NULL,
    DescuentoVolumen decimal(5,2) NOT NULL,
    ClausulaAjustePrecio varchar(500) NULL,
    FechaCreacion datetime NOT NULL,
    Observaciones varchar(500) NULL,
    FOREIGN KEY (IdCliente) REFERENCES Cliente(IdCliente)
);

CREATE TABLE DetalleContrato (
    IdDetalleContrato int PRIMARY KEY IDENTITY(1,1),
    IdContrato int NOT NULL,
    IdProducto int NOT NULL,
    CantidadPactada decimal(10,2) NOT NULL,
    UnidadMedida varchar(20) NOT NULL,
    PrecioPactado decimal(12,2) NOT NULL,
    EspecificacionCalibre varchar(100) NULL,
    FOREIGN KEY (IdContrato) REFERENCES Contrato(IdContrato),
    FOREIGN KEY (IdProducto) REFERENCES Producto(IdProducto)
);

INSERT INTO SegmentoCliente (NombreSegmento, Descripcion) VALUES
('Retail de volumen', 'Cadenas de supermercados de alto volumen que priorizan continuidad, precio y documentación'),
('Retail premium', 'Supermercados premium que valoran frescura, presentación, origen y trazabilidad visible'),
('Food service / HORECA', 'Restaurantes, hoteles y comedores institucionales con calibres y entregas programadas'),
('Distribuidor especializado', 'Mayoristas y distribuidores regionales enfocados en volumen y rotación'),
('Agroindustria', 'Procesadores de alimentos que requieren estandarización y especificaciones técnicas');

INSERT INTO Cliente (CodigoCliente, TipoIdentificacion, NumeroIdentificacion, RazonSocial, NombreComercial, IdSegmento, EstadoCliente, FechaRegistro, DireccionFiscal, Provincia, Canton, TelefonoPrincipal, CorreoFacturacion, Moneda, LimiteCredito, DiasCredito, RequiereTrazabilidad, RequisitosEspeciales, FechaModificacion, Observaciones) VALUES
('CLI-0001', 'Cédula Jurídica', '3-101-845231', 'Operadora Comercial Centroamericana S.A.', 'Walmart', 1, 'Prospecto', '2026-05-04', 'Barrio Escalante, 200 m norte de la Iglesia, San José', 'San José', 'Central', '2222-1001', 'facturacion@opcomercial-ejemplo.com', 'CRC', 25000000.00, 60, 1, 'Entregas en centro de distribución; documentación de lote obligatoria', NULL, 'Cliente aspiracional, en etapa de prospección'),
('CLI-0002', 'Cédula Jurídica', '3-101-512876', 'Mercados del Valle Central S.A.', 'Perimercados', 1, 'Piloto', '2026-05-18', 'Calle Blancos, 100 m sur del Palí, Goicoechea', 'San José', 'Goicoechea', '2233-2002', 'pagos@mercadosvalle-ejemplo.com', 'CRC', 12000000.00, 45, 1, 'Cajas plásticas retornables; ventana de recibo de 5:00 a 8:00 a. m.', NULL, 'Piloto comercial en curso'),
('CLI-0003', 'Cédula Jurídica', '3-101-667420', 'Distribuidora Gourmet Fresh S.A.', 'Fresh Market', 2, 'Activo', '2026-03-10', 'Escazú, Plaza Itskatzú, local 12', 'San José', 'Escazú', '2288-3003', 'contabilidad@gourmetfresh-ejemplo.com', 'CRC', 8000000.00, 30, 1, 'Producto seleccionado, empaque premium y QR de trazabilidad', NULL, 'Cliente premium con recompra mensual'),
('CLI-0004', 'Cédula Jurídica', '3-101-390158', 'Supermercados Selectos Soreto S.A.', 'Soreto', 2, 'Activo', '2026-04-02', 'Santa Ana, centro comercial Lindora, local 5', 'San José', 'Santa Ana', '2282-4004', 'facturas@soreto-ejemplo.com', 'CRC', 7500000.00, 30, 1, 'Calibre uniforme y fecha de cosecha visible en la etiqueta', NULL, NULL),
('CLI-0005', 'Cédula Jurídica', '3-101-720944', 'Hotelera Valle Verde S.A.', 'Hotel Valle Verde', 3, 'Activo', '2026-02-20', 'Cartago, Tobosi, 1 km al este de la plaza', 'Cartago', 'El Guarco', '2551-5005', 'proveeduria@hotelvalleverde-ejemplo.com', 'USD', 15000.00, 15, 0, 'Entregas diarias antes de las 6:00 a. m.', NULL, 'Compra principalmente hortalizas de ensalada'),
('CLI-0006', 'Cédula Jurídica', '3-102-458312', 'Servicios Gastronómicos La Estación S.R.L.', 'Restaurante La Estación', 3, 'Piloto', '2026-09-14', 'Cartago, 150 m oeste de la Basílica', 'Cartago', 'Central', '2552-6006', 'admin@laestacion-ejemplo.com', 'CRC', 1500000.00, 15, 0, 'Calibres pequeños; pedidos semanales por WhatsApp', NULL, NULL),
('CLI-0007', 'Cédula Jurídica', '3-101-275689', 'Distribuidora Agrícola del Sur S.A.', 'DAS Distribución', 4, 'Activo', '2026-01-12', 'Heredia, zona industrial de Lagunilla', 'Heredia', 'Heredia', '2261-7007', 'cobros@dasdistribucion-ejemplo.com', 'CRC', 10000000.00, 30, 0, 'Producto en tarimas, entrega semanal', NULL, 'Distribuidor con cobertura regional'),
('CLI-0008', 'Cédula Jurídica', '3-101-933107', 'Alimentos Procesados Tierra Fértil S.A.', 'Tierra Fértil Alimentos', 5, 'Inactivo', '2026-01-25', 'Alajuela, zona franca El Coyol', 'Alajuela', 'Alajuela', '2440-8008', 'compras@tierrafertil-ejemplo.com', 'CRC', 6000000.00, 30, 1, 'Especificación técnica por lote y ficha de calidad', '2026-08-02T10:30:00', 'Contrato cancelado; sin compras recientes');

INSERT INTO ContactoCliente (IdCliente, Nombre, Apellidos, Cargo, RolContacto, Telefono, WhatsApp, Correo, MedioPreferido, EsContactoPrincipal, Activo, FechaRegistro) VALUES
(1, 'Andrea', 'Rojas Mora', 'Gerente de categoría de frescos', 'Comprador', '2222-1011', '8811-0001', 'arojas@opcomercial-ejemplo.com', 'Correo', 1, 1, '2026-05-04'),
(1, 'Luis', 'Campos Vargas', 'Jefe de calidad e inocuidad', 'Calidad/Inocuidad', '2222-1012', NULL, 'lcampos@opcomercial-ejemplo.com', 'Correo', 0, 1, '2026-05-04'),
(2, 'Marcela', 'Jiménez Solano', 'Compradora de frescos', 'Comprador', '2233-2012', '8822-0002', 'mjimenez@mercadosvalle-ejemplo.com', 'WhatsApp', 1, 1, '2026-05-18'),
(2, 'Esteban', 'Quesada Brenes', 'Coordinador de recibo', 'Logística/Recepción', '2233-2013', '8822-0003', 'equesada@mercadosvalle-ejemplo.com', 'Llamada', 0, 1, '2026-06-01'),
(3, 'Daniela', 'Alfaro Chaves', 'Gerente de compras', 'Gerencia', '2288-3012', '8833-0004', 'dalfaro@gourmetfresh-ejemplo.com', 'Presencial', 1, 1, '2026-03-10'),
(3, 'Mauricio', 'Soto Araya', 'Encargado de cuentas por pagar', 'Pagos', '2288-3013', NULL, 'msoto@gourmetfresh-ejemplo.com', 'Correo', 0, 1, '2026-03-12'),
(4, 'Karla', 'Vindas Ulate', 'Compradora de frutas y verduras', 'Comprador', '2282-4012', '8844-0005', 'kvindas@soreto-ejemplo.com', 'WhatsApp', 1, 1, '2026-04-02'),
(5, 'Chef Rodrigo', 'Mena Barrantes', 'Chef ejecutivo', 'Chef/Cocina', '2551-5012', '8855-0006', 'rmena@hotelvalleverde-ejemplo.com', 'WhatsApp', 1, 1, '2026-02-20'),
(5, 'Patricia', 'Cordero Piedra', 'Proveedora del hotel', 'Pagos', '2551-5013', NULL, 'pcordero@hotelvalleverde-ejemplo.com', 'Correo', 0, 1, '2026-02-22'),
(6, 'Jorge', 'Ramírez León', 'Administrador', 'Gerencia', '2552-6012', '8866-0007', 'jramirez@laestacion-ejemplo.com', 'WhatsApp', 1, 1, '2026-09-14'),
(7, 'Gabriela', 'Fonseca Arce', 'Gerente comercial', 'Comprador', '2261-7012', '8877-0008', 'gfonseca@dasdistribucion-ejemplo.com', 'Llamada', 1, 1, '2026-01-12'),
(8, 'Ricardo', 'Zamora Pérez', 'Jefe de compras', 'Comprador', '2440-8012', NULL, 'rzamora@tierrafertil-ejemplo.com', 'Correo', 1, 0, '2026-01-25');

INSERT INTO Contrato (NumeroContrato, IdCliente, TipoContrato, FechaInicio, FechaFin, EstadoContrato, FrecuenciaEntrega, Moneda, MontoEstimado, DiasCredito, PorcentajeAnticipo, DescuentoVolumen, ClausulaAjustePrecio, FechaCreacion, Observaciones) VALUES
('CT-2026-001', 2, 'Piloto', '2026-10-15', '2027-01-15', 'Vigente', 'Semanal', 'CRC', 3500000.00, 30, 0.00, 0.00, NULL, '2026-10-05T09:00:00', 'Piloto de tres meses; se evalúa rechazo, entregas a tiempo y recompra'),
('CT-2026-002', 3, 'Abastecimiento programado', '2026-07-01', '2027-06-30', 'Vigente', 'Semanal', 'CRC', 18000000.00, 30, 10.00, 3.00, 'Ajuste de precio por variación climática o aumento de insumos superior al 8%', '2026-06-20T14:00:00', 'Producto con QR de trazabilidad en cada caja'),
('CT-2026-003', 4, 'Abastecimiento programado', '2026-09-01', '2027-08-31', 'Vigente', 'Quincenal', 'CRC', 12000000.00, 30, 5.00, 2.00, 'Revisión de precios cada ciclo agrícola', '2026-08-22T11:15:00', NULL),
('CT-2026-004', 5, 'Abastecimiento programado', '2026-08-01', '2027-01-31', 'Vigente', 'Diaria', 'USD', 9000.00, 15, 0.00, 0.00, NULL, '2026-07-25T08:30:00', 'Entregas de lunes a sábado'),
('CT-2026-005', 7, 'Por volumen', '2026-03-01', '2026-09-30', 'Vencido', 'Semanal', 'CRC', 14000000.00, 30, 0.00, 5.00, 'Descuento escalonado según volumen mensual', '2026-02-20T10:00:00', 'Pendiente de renovación'),
('CT-2026-006', 8, 'Por volumen', '2026-01-25', '2026-07-25', 'Cancelado', 'Quincenal', 'CRC', 6500000.00, 30, 0.00, 4.00, NULL, '2026-01-20T16:45:00', 'Cancelado por el cliente en agosto'),
('CT-2026-007', 6, 'Piloto', '2026-12-01', '2027-02-28', 'Borrador', 'Semanal', 'CRC', 900000.00, 15, 0.00, 0.00, NULL, '2026-11-10T13:20:00', 'En revisión por ambas partes');

select * from SegmentoCliente
select * from Cliente
select * from ContactoCliente
select * from Contrato