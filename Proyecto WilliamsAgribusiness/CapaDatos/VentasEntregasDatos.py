from CapaDatos.Conexion import obtener_conexion


class VentasEntregasDatos:

    @staticmethod
    def ejecutar_procedimiento(sql, parametros=()):
        conexion = None
        try:
            conexion = obtener_conexion()
            cursor = conexion.cursor()
            cursor.execute(sql, parametros)
            conexion.commit()
            return True
        except Exception:
            if conexion:
                conexion.rollback()
            raise
        finally:
            if conexion:
                conexion.close()

    @staticmethod
    def consultar_procedimiento(sql, parametros=()):
        conexion = None
        try:
            conexion = obtener_conexion()
            cursor = conexion.cursor()
            cursor.execute(sql, parametros)
            columnas = [columna[0] for columna in cursor.description]
            return [dict(zip(columnas, fila)) for fila in cursor.fetchall()]
        finally:
            if conexion:
                conexion.close()

    @staticmethod
    def consultar_ventas(id_cliente=None, estado_venta=None):
        sql = "EXEC dbo.sp_ConsultarVentas @IdCliente = ?, @EstadoVenta = ?"
        return VentasEntregasDatos.consultar_procedimiento(sql, (id_cliente, estado_venta))

    @staticmethod
    def registrar_venta(numero_venta, id_cliente, tipo_venta, moneda, dias_credito,
                        id_producto, lote_produccion, cantidad, unidad_medida,
                        precio_unitario, porcentaje_descuento=0, calibre=None, observaciones=None):
        sql = """
            EXEC dbo.sp_RegistrarVenta
                @NumeroVenta = ?, @IdCliente = ?, @TipoVenta = ?, @Moneda = ?,
                @DiasCredito = ?, @IdProducto = ?, @LoteProduccion = ?, @Cantidad = ?,
                @UnidadMedida = ?, @PrecioUnitario = ?, @PorcentajeDescuento = ?,
                @EspecificacionCalibre = ?, @Observaciones = ?
        """
        return VentasEntregasDatos.ejecutar_procedimiento(
            sql, (numero_venta, id_cliente, tipo_venta, moneda, dias_credito,
                  id_producto, lote_produccion, cantidad, unidad_medida,
                  precio_unitario, porcentaje_descuento, calibre, observaciones)
        )

    @staticmethod
    def confirmar_entrega(codigo_entrega, nombre_recibe, temperatura, cajas_retornables, observaciones=None):
        sql = """
            EXEC dbo.sp_ConfirmarEntrega
                @CodigoEntrega = ?, @NombreRecibe = ?, @TemperaturaDespacho = ?,
                @CajasRetornables = ?, @Observaciones = ?
        """
        return VentasEntregasDatos.ejecutar_procedimiento(
            sql, (codigo_entrega, nombre_recibe, temperatura, cajas_retornables, observaciones)
        )

    @staticmethod
    def consultar_trazabilidad_lote(lote=None):
        sql = "EXEC dbo.sp_ConsultarTrazabilidadLote @LoteProduccion = ?"
        return VentasEntregasDatos.consultar_procedimiento(sql, (lote,))

    @staticmethod
    def obtener_kpis():
        return VentasEntregasDatos.consultar_procedimiento("EXEC dbo.sp_ObtenerKPIsVentasEntregas")

    @staticmethod
    def obtener_sabana_mineria():
        return VentasEntregasDatos.consultar_procedimiento("EXEC dbo.sp_SabanaMineriaVentas")
