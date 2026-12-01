from CapaDatos.VentasEntregasDatos import VentasEntregasDatos


class VentasEntregasNegocio:

    @staticmethod
    def consultar_ventas(id_cliente=None, estado_venta=None):
        return VentasEntregasDatos.consultar_ventas(id_cliente, estado_venta)

    @staticmethod
    def registrar_venta(numero_venta, id_cliente, tipo_venta, moneda, dias_credito,
                        id_producto, lote_produccion, cantidad, unidad_medida,
                        precio_unitario, porcentaje_descuento=0, calibre=None, observaciones=None):
        if not numero_venta or not lote_produccion:
            raise ValueError("El número de venta y el lote de producción son obligatorios.")
        if cantidad <= 0 or precio_unitario <= 0:
            raise ValueError("La cantidad y el precio unitario deben ser mayores a cero.")
        if tipo_venta not in ("Piloto", "Contrato", "Directa"):
            raise ValueError("Tipo de venta inválido. Use: Piloto, Contrato o Directa.")

        return VentasEntregasDatos.registrar_venta(
            numero_venta, id_cliente, tipo_venta, moneda, dias_credito,
            id_producto, lote_produccion, cantidad, unidad_medida,
            precio_unitario, porcentaje_descuento, calibre, observaciones
        )

    @staticmethod
    def confirmar_entrega(codigo_entrega, nombre_recibe, temperatura, cajas_retornables, observaciones=None):
        if not codigo_entrega or not nombre_recibe:
            raise ValueError("El código de entrega y el nombre de quien recibe son obligatorios.")
        if cajas_retornables < 0:
            raise ValueError("Las cajas retornables no pueden ser negativas.")

        alerta_frio = temperatura > 6.0
        if alerta_frio:
            nota = f"[ALERTA CADENA DE FRÍO: {temperatura}°C]"
            observaciones = f"{observaciones} {nota}".strip() if observaciones else nota

        VentasEntregasDatos.confirmar_entrega(
            codigo_entrega, nombre_recibe, temperatura, cajas_retornables, observaciones
        )
        return alerta_frio

    @staticmethod
    def consultar_trazabilidad_lote(lote=None):
        return VentasEntregasDatos.consultar_trazabilidad_lote(lote)

    @staticmethod
    def obtener_kpis_y_mineria():
        kpis = VentasEntregasDatos.obtener_kpis()
        sabana = VentasEntregasDatos.obtener_sabana_mineria()

        total = len(sabana)
        incidencias = [r for r in sabana if r.get("TuvoIncidencia") == 1]
        por_temp = [r for r in incidencias if (r.get("TemperaturaDespacho") or 0) > 6.0]
        por_atraso = [r for r in incidencias if (r.get("MinutosDesviacion") or 0) > 0]

        resumen_mineria = [{
            "TotalOperacionesAnalizadas": total,
            "TotalIncidencias": len(incidencias),
            "TasaIncidenciaPct": round((len(incidencias) / total * 100), 2) if total else 0,
            "RupturaCadenaFrio(>6C)": len(por_temp),
            "EntregasConAtraso": len(por_atraso),
            "FactorCriticoDetectado": "Temperatura > 6.0°C" if len(por_temp) >= len(por_atraso) else "Desviación de Ruta"
        }]

        return {"kpis_chofer": kpis, "mineria_patrones": resumen_mineria}
