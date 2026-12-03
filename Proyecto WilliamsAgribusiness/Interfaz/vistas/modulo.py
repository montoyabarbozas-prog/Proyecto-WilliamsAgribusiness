
from tkinter import messagebox
import customtkinter as ctk

from CapaNegocios.InventarioNegocio import InventarioNegocio
from CapaNegocios.VentasEntregasNegocio import VentasEntregasNegocio


class ModuleView(ctk.CTkFrame):

    def __init__(self, master, module_name, config):
        super().__init__(master, fg_color='transparent')

        self.module_name = module_name
        self.config_data = config
        self.selected_table = list(config['tables'])[0]
        self.entries = {}

        nombre_normalizado = module_name.lower().replace(" ", "").replace("&", "").replace("ó", "o")
        if nombre_normalizado == "inventario":
            self._build_inventario()
        elif "venta" in nombre_normalizado and "entrega" in nombre_normalizado:
            self._build_ventas_entregas()
        elif "cliente" in nombre_normalizado:
            self._build_clientes()
        elif "produccion" in nombre_normalizado:
            self._build_produccion()
        else:
            self._build()

    # ==================================================
    # MODULO INVENTARIO
    # ==================================================

    def _build_inventario(self):

        ctk.CTkLabel(
            self,
            text="Inventario",
            font=ctk.CTkFont(size=27, weight="bold"),
            text_color="#172B4D"
        ).pack(anchor="w", pady=(4, 0))

        ctk.CTkLabel(
            self,
            text="Consulta y administración de existencias y movimientos.",
            font=ctk.CTkFont(size=13),
            text_color="#64748B"
        ).pack(anchor="w", pady=(0, 18))

        selector = ctk.CTkFrame(self, fg_color="#FFFFFF", corner_radius=12)
        selector.pack(fill="x", pady=(0, 14))

        ctk.CTkLabel(
            selector,
            text="Operación:",
            font=ctk.CTkFont(size=12, weight="bold"),
            text_color="#334155"
        ).pack(side="left", padx=(15, 8), pady=12)

        self.operacion = ctk.CTkOptionMenu(
            selector,
            values=[
                "Consultar inventario",
                "Consultar inventario general (vista)",
                "Consultar productos con stock bajo (vista)",
                "Consultar resumen de movimientos (vista)",
                "Consultar estado de stock (función)",
                "Consultar valor total (función)",
                "Registrar entrada",
                "Registrar salida",
                "Registrar ajuste",
                "Consultar movimientos"
            ],
            command=self._cambiar_operacion,
            width=230
        )
        self.operacion.pack(side="left", pady=10)

        self.content = ctk.CTkFrame(
            self,
            fg_color="#FFFFFF",
            corner_radius=12,
            border_width=1,
            border_color="#E2E8F0"
        )
        self.content.pack(fill="both", expand=True)

        self._cambiar_operacion("Consultar inventario")

    def _cambiar_operacion(self, operacion):

        for widget in self.content.winfo_children():
            widget.destroy()

        self.entries = {}

        titulo = ctk.CTkLabel(
            self.content,
            text=operacion,
            font=ctk.CTkFont(size=19, weight="bold"),
            text_color="#172B4D"
        )
        titulo.pack(anchor="w", padx=18, pady=(16, 10))

        if operacion == "Consultar inventario":
            self._formulario_consulta()

        elif operacion == "Consultar movimientos":
            self._formulario_movimientos()

        elif operacion in (
            "Consultar inventario general (vista)",
            "Consultar productos con stock bajo (vista)",
            "Consultar resumen de movimientos (vista)"
        ):
            self._formulario_reporte_inventario(operacion)

        elif operacion in (
            "Consultar estado de stock (función)",
            "Consultar valor total (función)"
        ):
            self._formulario_funcion_inventario(operacion)

        else:
            self._formulario_movimiento(operacion)

    def _crear_campo(self, contenedor, nombre, placeholder):

        ctk.CTkLabel(
            contenedor,
            text=nombre,
            font=ctk.CTkFont(size=12),
            text_color="#475569"
        ).pack(anchor="w", padx=18, pady=(7, 2))

        entrada = ctk.CTkEntry(
            contenedor,
            placeholder_text=placeholder,
            height=35,
            width=300
        )
        entrada.pack(anchor="w", padx=18, pady=(0, 5))

        self.entries[nombre] = entrada

    def _obtener_id(self, nombre):

        valor = self.entries[nombre].get().strip()

        if not valor:
            return None

        try:
            numero = int(valor)
            if numero <= 0:
                raise ValueError
            return numero
        except ValueError:
            raise ValueError(f"{nombre} debe ser un número entero positivo.")

    def _formulario_consulta(self):

        self._crear_campo(
            self.content,
            "ID Producto",
            "Dejar vacío para consultar todos"
        )

        self._crear_campo(
            self.content,
            "ID Cultivo",
            "Dejar vacío para consultar todos"
        )

        ctk.CTkButton(
            self.content,
            text="Consultar inventario",
            command=self._consultar_inventario
        ).pack(anchor="w", padx=18, pady=12)

        self._crear_resultados()

        self._consultar_inventario()

    def _consultar_inventario(self):

        try:
            id_producto = self._obtener_id("ID Producto")
            id_cultivo = self._obtener_id("ID Cultivo")

            datos = InventarioNegocio.consultar_inventario(
                id_producto,
                id_cultivo
            )

            self._mostrar_resultados(datos)

        except Exception as error:
            messagebox.showerror("Error", str(error))

    def _formulario_movimiento(self, operacion):

        self._crear_campo(
            self.content,
            "ID Inventario",
            "Ingrese el ID del inventario"
        )

        self._crear_campo(
            self.content,
            "Cantidad",
            "Ingrese la cantidad"
        )

        self._crear_campo(
            self.content,
            "Motivo",
            "Motivo del movimiento"
        )

        self._crear_campo(
            self.content,
            "Referencia",
            "Referencia opcional"
        )

        self._crear_campo(
            self.content,
            "Observaciones",
            "Observaciones opcionales"
        )

        ctk.CTkButton(
            self.content,
            text=operacion,
            command=lambda: self._ejecutar_movimiento(operacion)
        ).pack(anchor="w", padx=18, pady=15)

    def _ejecutar_movimiento(self, operacion):

        try:
            id_inventario = self._obtener_id("ID Inventario")

            cantidad_texto = self.entries["Cantidad"].get().strip()

            try:
                cantidad = float(cantidad_texto)
            except ValueError:
                raise ValueError("La cantidad debe ser numérica.")

            motivo = self.entries["Motivo"].get().strip()
            referencia = self.entries["Referencia"].get().strip() or None
            observaciones = self.entries["Observaciones"].get().strip() or None

            if operacion == "Registrar entrada":

                InventarioNegocio.registrar_entrada(
                    id_inventario,
                    cantidad,
                    motivo,
                    referencia,
                    observaciones
                )

            elif operacion == "Registrar salida":

                InventarioNegocio.registrar_salida(
                    id_inventario,
                    cantidad,
                    motivo,
                    referencia,
                    observaciones
                )

            elif operacion == "Registrar ajuste":

                InventarioNegocio.registrar_ajuste(
                    id_inventario,
                    cantidad,
                    motivo,
                    referencia,
                    observaciones
                )

            messagebox.showinfo(
                "Operación exitosa",
                "El movimiento se registró correctamente."
            )

            self._cambiar_operacion("Consultar inventario")

        except Exception as error:
            messagebox.showerror("Error al registrar", str(error))

    def _formulario_movimientos(self):

        self._crear_campo(
            self.content,
            "ID Inventario",
            "Dejar vacío para consultar todos"
        )

        self._crear_campo(
            self.content,
            "Fecha inicio",
            "AAAA-MM-DD (opcional)"
        )

        self._crear_campo(
            self.content,
            "Fecha fin",
            "AAAA-MM-DD (opcional)"
        )

        ctk.CTkButton(
            self.content,
            text="Consultar movimientos",
            command=self._consultar_movimientos
        ).pack(anchor="w", padx=18, pady=12)

        self._crear_resultados()

    def _consultar_movimientos(self):

        try:
            id_inventario = self._obtener_id("ID Inventario")

            inicio = self.entries["Fecha inicio"].get().strip() or None
            fin = self.entries["Fecha fin"].get().strip() or None

            datos = InventarioNegocio.consultar_movimientos(
                id_inventario,
                inicio,
                fin
            )

            self._mostrar_resultados(datos)

        except Exception as error:
            messagebox.showerror("Error", str(error))

    def _formulario_reporte_inventario(self, operacion):

        ctk.CTkLabel(
            self.content,
            text="Reporte generado desde SQL Server.",
            font=ctk.CTkFont(size=12),
            text_color="#64748B"
        ).pack(anchor="w", padx=18, pady=(0, 8))

        ctk.CTkButton(
            self.content,
            text="Actualizar reporte",
            command=lambda: self._consultar_reporte_inventario(operacion)
        ).pack(anchor="w", padx=18, pady=(0, 8))

        self._crear_resultados()
        self._consultar_reporte_inventario(operacion)

    def _consultar_reporte_inventario(self, operacion):

        consultas = {
            "Consultar inventario general (vista)":
                "SELECT * FROM dbo.vw_InventarioGeneral ORDER BY NombreProducto, IdCultivo",
            "Consultar productos con stock bajo (vista)":
                "SELECT * FROM dbo.vw_InventarioStockBajo ORDER BY CantidadDisponible, NombreProducto",
            "Consultar resumen de movimientos (vista)":
                "SELECT * FROM dbo.vw_ResumenMovimientosInventario ORDER BY FechaMovimiento DESC, IdMovimiento DESC"
        }

        try:
            datos = self._ejecutar_sql_modulo(
                consultas[operacion],
                consulta=True
            )
            self._mostrar_resultados(datos)
        except Exception as error:
            messagebox.showerror("Error al consultar el reporte", str(error))

    def _formulario_funcion_inventario(self, operacion):

        self._crear_campo(
            self.content,
            "ID Inventario",
            "Ingrese el ID del inventario"
        )

        ctk.CTkButton(
            self.content,
            text="Consultar función",
            command=lambda: self._consultar_funcion_inventario(operacion)
        ).pack(anchor="w", padx=18, pady=12)

        self._crear_resultados()

    def _consultar_funcion_inventario(self, operacion):

        try:
            id_inventario = self._obtener_id("ID Inventario")
            if id_inventario is None:
                raise ValueError("Debe ingresar el ID del inventario.")

            if operacion == "Consultar estado de stock (función)":
                sql = """
                    SELECT
                        i.IdInventario,
                        p.NombreProducto,
                        i.CantidadDisponible,
                        i.StockMinimo,
                        dbo.fn_EstadoStock(i.IdInventario) AS EstadoStock
                    FROM dbo.Inventario AS i
                    INNER JOIN dbo.Producto AS p
                        ON p.IdProducto = i.IdProducto
                    WHERE i.IdInventario = ?
                """
            else:
                sql = """
                    SELECT
                        i.IdInventario,
                        p.NombreProducto,
                        i.CantidadDisponible,
                        p.PrecioVentaBase,
                        dbo.fn_ValorTotalInventario(i.IdInventario) AS ValorTotalInventario
                    FROM dbo.Inventario AS i
                    INNER JOIN dbo.Producto AS p
                        ON p.IdProducto = i.IdProducto
                    WHERE i.IdInventario = ?
                """

            datos = self._ejecutar_sql_modulo(
                sql,
                (id_inventario,),
                consulta=True
            )
            self._mostrar_resultados(datos)

        except Exception as error:
            messagebox.showerror("Error al consultar la función", str(error))

    def _crear_resultados(self):

        self.resultados = ctk.CTkTextbox(
            self.content,
            height=220,
            font=ctk.CTkFont(size=11)
        )
        self.resultados.pack(
            fill="both",
            expand=True,
            padx=18,
            pady=(5, 15)
        )

    def _mostrar_resultados(self, datos):

        self.resultados.configure(state="normal")
        self.resultados.delete("1.0", "end")

        if not datos:
            self.resultados.insert("end", "No se encontraron registros.")
        else:
            for registro in datos:
                for campo, valor in registro.items():
                    self.resultados.insert(
                        "end",
                        f"{campo}: {valor}\n"
                    )
                self.resultados.insert("end", "-" * 45 + "\n")

        self.resultados.configure(state="disabled")


    # ==================================================
    # MODULO VENTAS Y ENTREGAS
    # ==================================================

    def _build_ventas_entregas(self):
        ctk.CTkLabel(
            self, text="Ventas y Entregas",
            font=ctk.CTkFont(size=27, weight="bold"),
            text_color="#172B4D"
        ).pack(anchor="w", pady=(4, 0))

        ctk.CTkLabel(
            self,
            text="Registro de ventas, confirmación de entregas, trazabilidad e indicadores.",
            font=ctk.CTkFont(size=13), text_color="#64748B"
        ).pack(anchor="w", pady=(0, 18))

        selector = ctk.CTkFrame(self, fg_color="#FFFFFF", corner_radius=12)
        selector.pack(fill="x", pady=(0, 14))

        ctk.CTkLabel(
            selector, text="Operación:",
            font=ctk.CTkFont(size=12, weight="bold"), text_color="#334155"
        ).pack(side="left", padx=(15, 8), pady=12)

        self.operacion_ventas = ctk.CTkOptionMenu(
            selector,
            values=[
                "Consultar ventas",
                "Registrar venta",
                "Confirmar entrega",
                "Consultar trazabilidad",
                "KPIs y minería"
            ],
            command=self._cambiar_operacion_ventas,
            width=230
        )
        self.operacion_ventas.pack(side="left", pady=10)

        self.content = ctk.CTkFrame(
            self, fg_color="#FFFFFF", corner_radius=12,
            border_width=1, border_color="#E2E8F0"
        )
        self.content.pack(fill="both", expand=True)
        self._cambiar_operacion_ventas("Consultar ventas")

    def _cambiar_operacion_ventas(self, operacion):
        for widget in self.content.winfo_children():
            widget.destroy()
        self.entries = {}

        ctk.CTkLabel(
            self.content, text=operacion,
            font=ctk.CTkFont(size=19, weight="bold"),
            text_color="#172B4D"
        ).pack(anchor="w", padx=18, pady=(16, 10))

        self.form_ventas = ctk.CTkScrollableFrame(
            self.content, fg_color="transparent"
        )
        self.form_ventas.pack(fill="both", expand=True, padx=4, pady=(0, 8))

        if operacion == "Consultar ventas":
            self._form_consultar_ventas()
        elif operacion == "Registrar venta":
            self._form_registrar_venta()
        elif operacion == "Confirmar entrega":
            self._form_confirmar_entrega()
        elif operacion == "Consultar trazabilidad":
            self._form_trazabilidad()
        else:
            self._form_kpis_mineria()

    def _campo_ventas(self, nombre, placeholder, parent=None):
        contenedor = parent or self.form_ventas
        ctk.CTkLabel(
            contenedor, text=nombre, font=ctk.CTkFont(size=12),
            text_color="#475569"
        ).pack(anchor="w", padx=14, pady=(6, 2))

        entrada = ctk.CTkEntry(
            contenedor, placeholder_text=placeholder,
            height=35, width=330
        )
        entrada.pack(anchor="w", padx=14, pady=(0, 4))
        self.entries[nombre] = entrada

    def _valor_ventas(self, nombre):
        return self.entries[nombre].get().strip()

    def _entero_ventas(self, nombre, obligatorio=True):
        valor = self._valor_ventas(nombre)
        if not valor:
            if obligatorio:
                raise ValueError(f"El campo {nombre} es obligatorio.")
            return None
        try:
            return int(valor)
        except ValueError:
            raise ValueError(f"{nombre} debe ser un número entero.")

    def _decimal_ventas(self, nombre, obligatorio=True):
        valor = self._valor_ventas(nombre)
        if not valor:
            if obligatorio:
                raise ValueError(f"El campo {nombre} es obligatorio.")
            return None
        try:
            return float(valor.replace(",", "."))
        except ValueError:
            raise ValueError(f"{nombre} debe ser un número.")

    def _boton_ventas(self, texto, comando):
        ctk.CTkButton(
            self.form_ventas, text=texto, command=comando,
            height=36, width=210
        ).pack(anchor="w", padx=14, pady=12)

    def _crear_resultados_ventas(self):
        self.resultados_ventas = ctk.CTkTextbox(
            self.form_ventas, height=220,
            font=ctk.CTkFont(size=11)
        )
        self.resultados_ventas.pack(
            fill="both", expand=True, padx=14, pady=(5, 14)
        )

    def _mostrar_resultados_ventas(self, datos):
        self.resultados_ventas.configure(state="normal")
        self.resultados_ventas.delete("1.0", "end")

        if not datos:
            self.resultados_ventas.insert("end", "No se encontraron registros.")
        else:
            for registro in datos:
                if isinstance(registro, dict):
                    for campo, valor in registro.items():
                        self.resultados_ventas.insert("end", f"{campo}: {valor}\n")
                else:
                    self.resultados_ventas.insert("end", f"{registro}\n")
                self.resultados_ventas.insert("end", "-" * 48 + "\n")

        self.resultados_ventas.configure(state="disabled")

    def _form_consultar_ventas(self):
        self._campo_ventas("ID Cliente", "Opcional: dejar vacío para todos")
        self._campo_ventas("Estado de venta", "Opcional: estado exacto")
        self._boton_ventas("Consultar ventas", self._accion_consultar_ventas)
        self._crear_resultados_ventas()
        self._accion_consultar_ventas()

    def _accion_consultar_ventas(self):
        try:
            id_cliente = self._entero_ventas("ID Cliente", obligatorio=False)
            estado = self._valor_ventas("Estado de venta") or None
            datos = VentasEntregasNegocio.consultar_ventas(id_cliente, estado)
            self._mostrar_resultados_ventas(datos)
        except Exception as error:
            messagebox.showerror("Error al consultar ventas", str(error))

    def _form_registrar_venta(self):
        campos = [
            ("Número de venta", "Ej. V-0001"),
            ("ID Cliente", "ID del cliente"),
            ("Tipo de venta", "Piloto, Contrato o Directa"),
            ("Moneda", "CRC o USD"),
            ("Días de crédito", "Número de días"),
            ("ID Producto", "ID del producto"),
            ("Lote de producción", "Código del lote"),
            ("Cantidad", "Cantidad vendida"),
            ("Unidad de medida", "Ej. cajas, kg"),
            ("Precio unitario", "Precio por unidad"),
            ("Porcentaje descuento", "Opcional; por defecto 0"),
            ("Calibre", "Opcional"),
            ("Observaciones", "Opcional")
        ]
        for nombre, placeholder in campos:
            self._campo_ventas(nombre, placeholder)
        self._boton_ventas("Registrar venta", self._accion_registrar_venta)

    def _accion_registrar_venta(self):
        try:
            numero = self._valor_ventas("Número de venta")
            id_cliente = self._entero_ventas("ID Cliente")
            tipo = self._valor_ventas("Tipo de venta")
            moneda = self._valor_ventas("Moneda")
            dias = self._entero_ventas("Días de crédito")
            id_producto = self._entero_ventas("ID Producto")
            lote = self._valor_ventas("Lote de producción")
            cantidad = self._decimal_ventas("Cantidad")
            unidad = self._valor_ventas("Unidad de medida")
            precio = self._decimal_ventas("Precio unitario")
            descuento = self._decimal_ventas("Porcentaje descuento", obligatorio=False)
            descuento = 0 if descuento is None else descuento
            calibre = self._valor_ventas("Calibre") or None
            observaciones = self._valor_ventas("Observaciones") or None

            if not tipo or not moneda or not unidad:
                raise ValueError("Tipo de venta, moneda y unidad de medida son obligatorios.")

            VentasEntregasNegocio.registrar_venta(
                numero, id_cliente, tipo, moneda, dias,
                id_producto, lote, cantidad, unidad, precio,
                descuento, calibre, observaciones
            )
            messagebox.showinfo("Venta registrada", "La venta se registró correctamente.")
            self._cambiar_operacion_ventas("Consultar ventas")
        except Exception as error:
            messagebox.showerror("Error al registrar venta", str(error))

    def _form_confirmar_entrega(self):
        self._campo_ventas("Código de entrega", "Código de la entrega pendiente")
        self._campo_ventas("Nombre de quien recibe", "Nombre completo")
        self._campo_ventas("Temperatura", "Temperatura en °C")
        self._campo_ventas("Cajas retornables", "Cantidad de cajas")
        self._campo_ventas("Observaciones", "Opcional")
        self._boton_ventas("Confirmar entrega", self._accion_confirmar_entrega)

    def _accion_confirmar_entrega(self):
        try:
            codigo = self._valor_ventas("Código de entrega")
            nombre = self._valor_ventas("Nombre de quien recibe")
            temperatura = self._decimal_ventas("Temperatura")
            cajas = self._entero_ventas("Cajas retornables")
            observaciones = self._valor_ventas("Observaciones") or None

            alerta = VentasEntregasNegocio.confirmar_entrega(
                codigo, nombre, temperatura, cajas, observaciones
            )
            if alerta:
                messagebox.showwarning(
                    "Entrega confirmada con alerta",
                    "La entrega se confirmó, pero la temperatura supera los 6 °C. "
                    "Se registró la alerta de cadena de frío."
                )
            else:
                messagebox.showinfo("Entrega confirmada", "La entrega se confirmó correctamente.")
            self._cambiar_operacion_ventas("Consultar ventas")
        except Exception as error:
            messagebox.showerror("Error al confirmar entrega", str(error))

    def _form_trazabilidad(self):
        self._campo_ventas("Lote de producción", "Opcional: dejar vacío para consultar todos")
        self._boton_ventas("Consultar trazabilidad", self._accion_trazabilidad)
        self._crear_resultados_ventas()

    def _accion_trazabilidad(self):
        try:
            lote = self._valor_ventas("Lote de producción") or None
            datos = VentasEntregasNegocio.consultar_trazabilidad_lote(lote)
            self._mostrar_resultados_ventas(datos)
        except Exception as error:
            messagebox.showerror("Error de trazabilidad", str(error))

    def _form_kpis_mineria(self):
        ctk.CTkLabel(
            self.form_ventas,
            text="Consulta los indicadores de ventas/entregas y el análisis de incidencias.",
            font=ctk.CTkFont(size=12), text_color="#64748B"
        ).pack(anchor="w", padx=14, pady=(5, 8))
        self._boton_ventas("Generar KPIs y minería", self._accion_kpis_mineria)
        self._crear_resultados_ventas()
        self._accion_kpis_mineria()

    def _accion_kpis_mineria(self):
        try:
            datos = VentasEntregasNegocio.obtener_kpis_y_mineria()
            self.resultados_ventas.configure(state="normal")
            self.resultados_ventas.delete("1.0", "end")

            self.resultados_ventas.insert("end", "=== KPIs DEL CHOFER ===\n")
            kpis = datos.get("kpis_chofer") or []
            if kpis:
                self._insertar_bloque_resultados(kpis)
            else:
                self.resultados_ventas.insert("end", "No hay indicadores disponibles.\n")

            self.resultados_ventas.insert("end", "\n=== MINERÍA DE PATRONES ===\n")
            mineria = datos.get("mineria_patrones") or []
            if mineria:
                self._insertar_bloque_resultados(mineria)
            else:
                self.resultados_ventas.insert("end", "No hay operaciones para analizar.\n")

            self.resultados_ventas.configure(state="disabled")
        except Exception as error:
            messagebox.showerror("Error al generar indicadores", str(error))

    def _insertar_bloque_resultados(self, registros):
        for registro in registros:
            if isinstance(registro, dict):
                for campo, valor in registro.items():
                    self.resultados_ventas.insert("end", f"{campo}: {valor}\n")
            else:
                self.resultados_ventas.insert("end", f"{registro}\n")
            self.resultados_ventas.insert("end", "-" * 48 + "\n")


    # ==================================================
    # CONEXION COMPARTIDA PARA CLIENTES Y PRODUCCION
    # ==================================================

    def _ejecutar_sql_modulo(self, sql, parametros=(), consulta=False):
        from CapaDatos.Conexion import obtener_conexion

        conexion = None
        try:
            conexion = obtener_conexion()
            cursor = conexion.cursor()
            cursor.execute(sql, parametros)

            if consulta:
                while cursor.description is None:
                    if not cursor.nextset():
                        return []
                columnas = [col[0] for col in cursor.description]
                filas = cursor.fetchall()
                return [dict(zip(columnas, fila)) for fila in filas]

            # Consumir posibles resultados de los procedimientos almacenados.
            while cursor.nextset():
                pass
            conexion.commit()
            return True
        except Exception:
            if conexion:
                conexion.rollback()
            raise
        finally:
            if conexion:
                conexion.close()

    def _mostrar_tabla_modulo(self, registros):
        self.resultados_modulo.configure(state="normal")
        self.resultados_modulo.delete("1.0", "end")
        if not registros:
            self.resultados_modulo.insert("end", "No se encontraron registros.\n")
        else:
            for fila in registros:
                for campo, valor in fila.items():
                    self.resultados_modulo.insert("end", f"{campo}: {valor}\n")
                self.resultados_modulo.insert("end", "-" * 55 + "\n")
        self.resultados_modulo.configure(state="disabled")

    def _crear_interfaz_operativa(self, titulo, descripcion, operaciones, callback):
        ctk.CTkLabel(
            self, text=titulo, font=ctk.CTkFont(size=27, weight="bold"),
            text_color="#172B4D"
        ).pack(anchor="w", pady=(4, 0))
        ctk.CTkLabel(
            self, text=descripcion, font=ctk.CTkFont(size=13),
            text_color="#64748B"
        ).pack(anchor="w", pady=(0, 18))

        selector = ctk.CTkFrame(self, fg_color="#FFFFFF", corner_radius=12)
        selector.pack(fill="x", pady=(0, 14))
        ctk.CTkLabel(
            selector, text="Operación:", font=ctk.CTkFont(size=12, weight="bold"),
            text_color="#334155"
        ).pack(side="left", padx=(15, 8), pady=12)

        self.menu_modulo = ctk.CTkOptionMenu(
            selector, values=operaciones, command=callback, width=260
        )
        self.menu_modulo.pack(side="left", pady=10)

        self.panel_modulo = ctk.CTkFrame(
            self, fg_color="#FFFFFF", corner_radius=12,
            border_width=1, border_color="#E2E8F0"
        )
        self.panel_modulo.pack(fill="both", expand=True)

    def _reiniciar_panel_modulo(self, operacion):
        for widget in self.panel_modulo.winfo_children():
            widget.destroy()
        self.campos_modulo = {}
        ctk.CTkLabel(
            self.panel_modulo, text=operacion,
            font=ctk.CTkFont(size=19, weight="bold"),
            text_color="#172B4D"
        ).pack(anchor="w", padx=18, pady=(14, 8))
        self.form_modulo = ctk.CTkScrollableFrame(
            self.panel_modulo, fg_color="transparent"
        )
        self.form_modulo.pack(fill="both", expand=True, padx=5, pady=(0, 8))

    def _campo_modulo(self, nombre, placeholder="", default=""):
        ctk.CTkLabel(
            self.form_modulo, text=nombre, font=ctk.CTkFont(size=12),
            text_color="#475569"
        ).pack(anchor="w", padx=14, pady=(5, 2))
        entrada = ctk.CTkEntry(
            self.form_modulo, placeholder_text=placeholder,
            height=34, width=350
        )
        entrada.pack(anchor="w", padx=14, pady=(0, 4))
        if default:
            entrada.insert(0, str(default))
        self.campos_modulo[nombre] = entrada

    def _valor_modulo(self, nombre, obligatorio=True):
        valor = self.campos_modulo[nombre].get().strip()
        if obligatorio and not valor:
            raise ValueError(f"El campo '{nombre}' es obligatorio.")
        return valor or None

    def _numero_modulo(self, nombre, tipo=float, obligatorio=True, default=None):
        valor = self._valor_modulo(nombre, obligatorio)
        if valor is None:
            return default
        try:
            return tipo(valor.replace(",", ".") if tipo is float else valor)
        except (ValueError, TypeError):
            raise ValueError(f"El campo '{nombre}' tiene un valor numérico inválido.")

    def _boton_modulo(self, texto, comando):
        ctk.CTkButton(
            self.form_modulo, text=texto, command=comando,
            width=220, height=36
        ).pack(anchor="w", padx=14, pady=10)

    def _resultados_modulo(self):
        self.resultados_modulo = ctk.CTkTextbox(
            self.form_modulo, height=190, font=ctk.CTkFont(size=11)
        )
        self.resultados_modulo.pack(fill="both", expand=True, padx=14, pady=(4, 12))
        self.resultados_modulo.configure(state="disabled")

    def _accion_segura_modulo(self, accion, mensaje_exito):
        try:
            datos = accion()
            if isinstance(datos, list):
                self._mostrar_tabla_modulo(datos)
            else:
                messagebox.showinfo("Operación exitosa", mensaje_exito)
        except Exception as error:
            messagebox.showerror("Error", str(error))

    # ==================================================
    # MODULO CLIENTES
    # ==================================================

    def _build_clientes(self):
        self._crear_interfaz_operativa(
            "Clientes",
            "Administración de clientes, contactos, contratos y reportes.",
            [
                "Consultar clientes activos",
                "Consultar vistas e informes",
                "Registrar cliente",
                "Cambiar estado de cliente",
                "Consultar contratos de cliente",
                "Crear contrato con detalle"
            ],
            self._cambiar_operacion_clientes
        )
        self._cambiar_operacion_clientes("Consultar clientes activos")

    def _cambiar_operacion_clientes(self, operacion):
        self._reiniciar_panel_modulo(operacion)

        if operacion == "Consultar clientes activos":
            self._boton_modulo("Consultar clientes", lambda: self._accion_segura_modulo(
                lambda: self._ejecutar_sql_modulo(
                    "SELECT * FROM dbo.vw_ClientesActivos ORDER BY CodigoCliente",
                    consulta=True
                ), "Consulta completada."
            ))
            self._resultados_modulo()
            self._mostrar_tabla_modulo(self._ejecutar_sql_modulo(
                "SELECT * FROM dbo.vw_ClientesActivos ORDER BY CodigoCliente",
                consulta=True
            ))

        elif operacion == "Consultar vistas e informes":
            self._campo_modulo("Vista", "vw_ClientesActivos / vw_ContratosVigentes / vw_ResumenContratosPorCliente",
                               "vw_ClientesActivos")
            self._boton_modulo("Consultar vista", self._clientes_consultar_vista)
            self._resultados_modulo()

        elif operacion == "Registrar cliente":
            campos = [
                ("Código cliente", "CLI-0001"), ("Tipo identificación", "Cédula jurídica"),
                ("Número identificación", ""), ("Razón social", ""),
                ("Segmento", "Nombre exacto del segmento"), ("Dirección fiscal", ""),
                ("Provincia", ""), ("Cantón", ""), ("Correo facturación", ""),
                ("Moneda", "CRC o USD"), ("Límite crédito", "0"),
                ("Días crédito", "0"), ("Requiere trazabilidad", "1 o 0"),
                ("Nombre contacto", ""), ("Apellidos contacto", ""),
                ("Rol contacto", ""), ("Correo contacto", "")
            ]
            for n, ph in campos:
                self._campo_modulo(n, ph)
            self._boton_modulo("Registrar cliente", self._clientes_registrar)

        elif operacion == "Cambiar estado de cliente":
            self._campo_modulo("Código cliente", "CLI-0001")
            self._campo_modulo("Nuevo estado", "Prospecto / Piloto / Activo / Inactivo")
            self._boton_modulo("Cambiar estado", self._clientes_cambiar_estado)

        elif operacion == "Consultar contratos de cliente":
            self._campo_modulo("Código cliente", "CLI-0001")
            self._boton_modulo("Consultar contratos", self._clientes_contratos)
            self._resultados_modulo()

        elif operacion == "Crear contrato con detalle":
            campos = [
                ("Número contrato", "CT-2026-001"), ("Código cliente", "CLI-0001"),
                ("Tipo contrato", "Piloto / Abastecimiento programado / Por volumen"),
                ("Fecha inicio", "AAAA-MM-DD"), ("Fecha fin", "AAAA-MM-DD"),
                ("Frecuencia entrega", ""), ("Monto estimado", ""),
                ("Porcentaje anticipo", "0-100"), ("Descuento volumen", "0-100"),
                ("ID producto", ""), ("Cantidad pactada", ""),
                ("Unidad medida", ""), ("Precio pactado", ""),
                ("Especificación calibre", "Opcional"),
                ("Cláusula ajuste precio", "Opcional"), ("Observaciones", "Opcional")
            ]
            for n, ph in campos:
                self._campo_modulo(n, ph)
            self._boton_modulo("Crear contrato", self._clientes_crear_contrato)

    def _clientes_consultar_vista(self):
        try:
            vista = self._valor_modulo("Vista")
            permitidas = {
                "vw_ClientesActivos", "vw_ContratosVigentes",
                "vw_ResumenContratosPorCliente"
            }
            if vista not in permitidas:
                raise ValueError("La vista indicada no está entre las tres vistas permitidas.")
            datos = self._ejecutar_sql_modulo(f"SELECT * FROM dbo.{vista}", consulta=True)
            self._mostrar_tabla_modulo(datos)
        except Exception as error:
            messagebox.showerror("Error al consultar", str(error))

    def _clientes_registrar(self):
        try:
            v = self._valor_modulo
            n = self._numero_modulo
            trazabilidad = n("Requiere trazabilidad", int)
            if trazabilidad not in (0, 1):
                raise ValueError("Requiere trazabilidad debe ser 1 o 0.")
            sql = """EXEC dbo.sp_RegistrarClienteConContacto
                @CodigoCliente=?, @TipoIdentificacion=?, @NumeroIdentificacion=?,
                @RazonSocial=?, @NombreSegmento=?, @DireccionFiscal=?, @Provincia=?,
                @Canton=?, @CorreoFacturacion=?, @Moneda=?, @LimiteCredito=?,
                @DiasCredito=?, @RequiereTrazabilidad=?, @NombreContacto=?,
                @ApellidosContacto=?, @RolContacto=?, @CorreoContacto=?"""
            params = (
                v("Código cliente"), v("Tipo identificación"), v("Número identificación"),
                v("Razón social"), v("Segmento"), v("Dirección fiscal"), v("Provincia"),
                v("Cantón"), v("Correo facturación"), v("Moneda"),
                n("Límite crédito"), n("Días crédito", int), trazabilidad,
                v("Nombre contacto"), v("Apellidos contacto"), v("Rol contacto"),
                v("Correo contacto")
            )
            self._ejecutar_sql_modulo(sql, params)
            messagebox.showinfo("Cliente registrado", "Cliente y contacto principal registrados correctamente.")
            self._cambiar_operacion_clientes("Consultar clientes activos")
        except Exception as error:
            messagebox.showerror("Error al registrar cliente", str(error))

    def _clientes_cambiar_estado(self):
        try:
            codigo = self._valor_modulo("Código cliente")
            estado = self._valor_modulo("Nuevo estado")
            self._ejecutar_sql_modulo(
                "EXEC dbo.sp_CambiarEstadoCliente @CodigoCliente=?, @NuevoEstado=?",
                (codigo, estado)
            )
            messagebox.showinfo("Estado actualizado", "El estado del cliente se actualizó correctamente.")
        except Exception as error:
            messagebox.showerror("Error al cambiar estado", str(error))

    def _clientes_contratos(self):
        try:
            codigo = self._valor_modulo("Código cliente")
            datos = self._ejecutar_sql_modulo(
                """SELECT k.NumeroContrato, k.TipoContrato, k.EstadoContrato,
                          k.FechaInicio, k.FechaFin, k.Moneda, k.MontoEstimado
                   FROM dbo.Contrato k
                   INNER JOIN dbo.Cliente c ON c.IdCliente=k.IdCliente
                   WHERE c.CodigoCliente=? ORDER BY k.FechaInicio DESC""",
                (codigo,), consulta=True
            )
            self._mostrar_tabla_modulo(datos)
        except Exception as error:
            messagebox.showerror("Error al consultar contratos", str(error))

    def _clientes_crear_contrato(self):
        try:
            v = self._valor_modulo
            n = self._numero_modulo
            sql = """EXEC dbo.sp_CrearContratoConDetalle
                @NumeroContrato=?, @CodigoCliente=?, @TipoContrato=?,
                @FechaInicio=?, @FechaFin=?, @FrecuenciaEntrega=?,
                @MontoEstimado=?, @PorcentajeAnticipo=?, @DescuentoVolumen=?,
                @IdProducto=?, @CantidadPactada=?, @UnidadMedida=?,
                @PrecioPactado=?, @EspecificacionCalibre=?,
                @ClausulaAjustePrecio=?, @Observaciones=?"""
            params = (
                v("Número contrato"), v("Código cliente"), v("Tipo contrato"),
                v("Fecha inicio"), v("Fecha fin"), v("Frecuencia entrega"),
                n("Monto estimado"), n("Porcentaje anticipo"), n("Descuento volumen"),
                n("ID producto", int), n("Cantidad pactada"), v("Unidad medida"),
                n("Precio pactado"), v("Especificación calibre", False),
                v("Cláusula ajuste precio", False), v("Observaciones", False)
            )
            self._ejecutar_sql_modulo(sql, params)
            messagebox.showinfo("Contrato creado", "El contrato y su detalle se crearon en estado Borrador.")
            self._cambiar_operacion_clientes("Consultar contratos de cliente")
        except Exception as error:
            messagebox.showerror("Error al crear contrato", str(error))

    # ==================================================
    # MODULO PRODUCCION
    # ==================================================

    def _build_produccion(self):
        self._crear_interfaz_operativa(
            "Producción",
            "Administración de fincas, lotes, siembras, cosechas e indicadores.",
            [
                "Consultar reportes",
                "Registrar finca",
                "Registrar lote",
                "Registrar siembra",
                "Actualizar cultivo",
                "Registrar cosecha",
                "Marcar cultivo perdido"
            ],
            self._cambiar_operacion_produccion
        )
        self._cambiar_operacion_produccion("Consultar reportes")

    def _cambiar_operacion_produccion(self, operacion):
        self._reiniciar_panel_modulo(operacion)
        if operacion == "Consultar reportes":
            self._campo_modulo("Vista", "vw_Prod_Trazabilidad / vw_Prod_CultivosActivos / vw_Prod_KPI_Finca / vw_Prod_KPI_Cultivo",
                               "vw_Prod_Trazabilidad")
            self._boton_modulo("Consultar reporte", self._produccion_consultar_vista)
            self._resultados_modulo()
            self._produccion_consultar_vista()
        else:
            definiciones = {
                "Registrar finca": [
                    ("Código finca", ""), ("Nombre finca", ""), ("Provincia", ""),
                    ("Cantón", ""), ("Distrito", ""), ("Dirección", ""),
                    ("Área total hectáreas", ""), ("Tipo producción", ""), ("Responsable", "")
                ],
                "Registrar lote": [
                    ("Código lote", ""), ("Código finca", ""), ("Nombre lote", ""),
                    ("Área hectáreas", ""), ("Tipo ambiente", ""),
                    ("Tipo suelo", "Opcional"), ("Sistema riego", "Opcional")
                ],
                "Registrar siembra": [
                    ("Código cultivo", ""), ("Código lote", ""), ("Nombre cultivo", ""),
                    ("Fecha siembra", "AAAA-MM-DD"), ("Fecha cosecha estimada", "AAAA-MM-DD"),
                    ("Cantidad sembrada", ""), ("Producción estimada kg", ""),
                    ("Costo producción", ""), ("Variedad", "Opcional"), ("Método cultivo", "Opcional")
                ],
                "Actualizar cultivo": [
                    ("Código cultivo", ""), ("Producción estimada kg", "Opcional"),
                    ("Fecha cosecha estimada", "AAAA-MM-DD opcional"),
                    ("Costo producción", "Opcional")
                ],
                "Registrar cosecha": [
                    ("Código cultivo", ""), ("Producción real kg", ""),
                    ("Fecha cosecha real", "AAAA-MM-DD; opcional")
                ],
                "Marcar cultivo perdido": [("Código cultivo", "")]
            }
            for nombre, placeholder in definiciones[operacion]:
                self._campo_modulo(nombre, placeholder)
            self._boton_modulo(operacion, lambda op=operacion: self._accion_produccion(op))

    def _produccion_consultar_vista(self):
        try:
            vista = self._valor_modulo("Vista")
            permitidas = {
                "vw_Prod_Trazabilidad", "vw_Prod_CultivosActivos",
                "vw_Prod_KPI_Finca", "vw_Prod_KPI_Cultivo"
            }
            if vista not in permitidas:
                raise ValueError("La vista indicada no es válida.")
            datos = self._ejecutar_sql_modulo(f"SELECT * FROM dbo.{vista}", consulta=True)
            self._mostrar_tabla_modulo(datos)
        except Exception as error:
            messagebox.showerror("Error al consultar producción", str(error))

    def _accion_produccion(self, operacion):
        try:
            v = self._valor_modulo
            n = self._numero_modulo
            if operacion == "Registrar finca":
                sql = """EXEC dbo.sp_RegistrarFinca
                    @CodigoFinca=?, @NombreFinca=?, @Provincia=?, @Canton=?,
                    @Distrito=?, @Direccion=?, @AreaTotalHectareas=?,
                    @TipoProduccion=?, @Responsable=?"""
                params = (
                    v("Código finca"), v("Nombre finca"), v("Provincia"), v("Cantón"),
                    v("Distrito"), v("Dirección"), n("Área total hectáreas"),
                    v("Tipo producción"), v("Responsable")
                )
            elif operacion == "Registrar lote":
                sql = """EXEC dbo.sp_RegistrarLote
                    @CodigoLote=?, @CodigoFinca=?, @NombreLote=?, @AreaHectareas=?,
                    @TipoAmbiente=?, @TipoSuelo=?, @SistemaRiego=?"""
                params = (
                    v("Código lote"), v("Código finca"), v("Nombre lote"),
                    n("Área hectáreas"), v("Tipo ambiente"),
                    v("Tipo suelo", False), v("Sistema riego", False)
                )
            elif operacion == "Registrar siembra":
                sql = """EXEC dbo.sp_RegistrarSiembra
                    @CodigoCultivo=?, @CodigoLote=?, @NombreCultivo=?,
                    @FechaSiembra=?, @FechaCosechaEstimada=?, @CantidadSembrada=?,
                    @ProduccionEstimadaKg=?, @CostoProduccion=?, @Variedad=?, @MetodoCultivo=?"""
                params = (
                    v("Código cultivo"), v("Código lote"), v("Nombre cultivo"),
                    v("Fecha siembra"), v("Fecha cosecha estimada"),
                    n("Cantidad sembrada", int), n("Producción estimada kg"),
                    n("Costo producción"), v("Variedad", False), v("Método cultivo", False)
                )
            elif operacion == "Actualizar cultivo":
                sql = """EXEC dbo.sp_ActualizarCultivo
                    @CodigoCultivo=?, @ProduccionEstimadaKg=?,
                    @FechaCosechaEstimada=?, @CostoProduccion=?"""
                params = (
                    v("Código cultivo"),
                    n("Producción estimada kg", obligatorio=False),
                    v("Fecha cosecha estimada", False),
                    n("Costo producción", obligatorio=False)
                )
                if all(x is None for x in params[1:]):
                    raise ValueError("Indica al menos un dato para actualizar.")
            elif operacion == "Registrar cosecha":
                sql = """EXEC dbo.sp_RegistrarCosecha
                    @CodigoCultivo=?, @ProduccionRealKg=?, @FechaCosechaReal=?"""
                params = (
                    v("Código cultivo"), n("Producción real kg"),
                    v("Fecha cosecha real", False)
                )
            else:
                sql = "EXEC dbo.sp_MarcarCultivoPerdido @CodigoCultivo=?"
                params = (v("Código cultivo"),)

            self._ejecutar_sql_modulo(sql, params)
            messagebox.showinfo("Operación exitosa", f"{operacion} se ejecutó correctamente.")
            self._cambiar_operacion_produccion("Consultar reportes")
        except Exception as error:
            messagebox.showerror("Error en producción", str(error))

    # ==================================================
    # RESTO DE MODULOS: INTERFAZ DE DEMOSTRACION
    # ==================================================

    def _build(self):

        ctk.CTkLabel(
            self,
            text=self.module_name,
            font=ctk.CTkFont(size=27, weight='bold'),
            text_color='#172B4D'
        ).pack(anchor='w', pady=(4, 0))

        ctk.CTkLabel(
            self,
            text=self.config_data['description'],
            font=ctk.CTkFont(size=13),
            text_color='#64748B'
        ).pack(anchor='w', pady=(0, 18))

        selector = ctk.CTkFrame(self, fg_color='#FFFFFF', corner_radius=12)
        selector.pack(fill='x', pady=(0, 14))

        ctk.CTkLabel(
            selector,
            text='Tabla:',
            font=ctk.CTkFont(size=12, weight='bold'),
            text_color='#334155'
        ).pack(side='left', padx=(15, 8), pady=12)

        self.table_menu = ctk.CTkOptionMenu(
            selector,
            values=list(self.config_data['tables']),
            command=self.change_table,
            width=230
        )
        self.table_menu.pack(side='left', pady=10)

        self.content = ctk.CTkFrame(
            self,
            fg_color='#FFFFFF',
            corner_radius=12,
            border_width=1,
            border_color='#E2E8F0'
        )
        self.content.pack(fill='both', expand=True)

        self._render_table()

    def change_table(self, table_name):

        self.selected_table = table_name
        self._render_table()

    def _render_table(self):

        for widget in self.content.winfo_children():
            widget.destroy()

        self.entries = {}

        fields = self.config_data['tables'][self.selected_table]

        top = ctk.CTkFrame(self.content, fg_color='transparent')
        top.pack(fill='x', padx=18, pady=(16, 8))

        ctk.CTkLabel(
            top,
            text=f'Administrar {self.selected_table}',
            font=ctk.CTkFont(size=18, weight='bold'),
            text_color='#172B4D'
        ).pack(side='left')

        search = ctk.CTkFrame(self.content, fg_color='transparent')
        search.pack(fill='x', padx=18, pady=(4, 12))

        self.search_entry = ctk.CTkEntry(
            search,
            placeholder_text='Buscar (demostración)...',
            height=36
        )
        self.search_entry.pack(
            side='left',
            fill='x',
            expand=True,
            padx=(0, 8)
        )

        ctk.CTkButton(
            search,
            text='Buscar',
            width=95,
            height=36,
            command=self._not_connected
        ).pack(side='left')

        body = ctk.CTkFrame(self.content, fg_color='transparent')
        body.pack(fill='both', expand=True, padx=18, pady=(0, 12))

        form = ctk.CTkFrame(body, fg_color='#F8FAFC', corner_radius=10)
        form.pack(side='left', fill='y', padx=(0, 14))

        ctk.CTkLabel(
            form,
            text='Datos del registro',
            font=ctk.CTkFont(size=14, weight='bold'),
            text_color='#334155'
        ).pack(anchor='w', padx=12, pady=(12, 8))

        scroll = ctk.CTkScrollableFrame(
            form,
            width=230,
            height=350,
            fg_color='transparent'
        )
        scroll.pack(fill='both', expand=True, padx=8, pady=(0, 8))

        for field in fields:

            ctk.CTkLabel(
                scroll,
                text=field,
                font=ctk.CTkFont(size=11),
                text_color='#475569'
            ).pack(anchor='w', padx=4, pady=(5, 2))

            entry = ctk.CTkEntry(
                scroll,
                placeholder_text=f'Ingrese {field}',
                width=205,
                height=32
            )
            entry.pack(padx=4, pady=(0, 3))
            self.entries[field] = entry

        actions = ctk.CTkFrame(form, fg_color='transparent')
        actions.pack(fill='x', padx=10, pady=(0, 10))

        for label in ('Nuevo', 'Guardar', 'Actualizar', 'Eliminar'):

            ctk.CTkButton(
                actions,
                text=label,
                height=30,
                command=self._not_connected
            ).pack(fill='x', pady=3)

        listing = ctk.CTkFrame(
            body,
            fg_color='#FFFFFF',
            corner_radius=10,
            border_width=1,
            border_color='#E2E8F0'
        )
        listing.pack(side='left', fill='both', expand=True)

        ctk.CTkLabel(
            listing,
            text='Registros',
            font=ctk.CTkFont(size=14, weight='bold'),
            text_color='#334155'
        ).pack(anchor='w', padx=14, pady=(12, 5))

        ctk.CTkLabel(
            listing,
            text='La tabla de resultados aparecerá aquí al conectar SQL Server.',
            font=ctk.CTkFont(size=12),
            text_color='#64748B',
            wraplength=430
        ).pack(anchor='w', padx=14, pady=(4, 10))

        head = ctk.CTkFrame(listing, fg_color='#EFF4FA', corner_radius=6)
        head.pack(fill='x', padx=12, pady=5)

        for field in fields[:4]:

            ctk.CTkLabel(
                head,
                text=field,
                font=ctk.CTkFont(size=10, weight='bold'),
                text_color='#334155'
            ).pack(side='left', padx=8, pady=9)

        ctk.CTkLabel(
            listing,
            text='Sin datos: módulo todavía no conectado.',
            font=ctk.CTkFont(size=11),
            text_color='#94A3B8'
        ).pack(anchor='w', padx=14, pady=12)

    def _not_connected(self):

        messagebox.showinfo(
            'Interfaz en desarrollo',
            'Este módulo todavía no está conectado a SQL Server.'
        )