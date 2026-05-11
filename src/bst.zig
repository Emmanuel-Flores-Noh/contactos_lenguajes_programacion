const std = @import("std");
const Contacto = @import("contacto.zig").Contacto;
const Fecha = @import("contacto.zig").Fecha;

const Nodo = struct {
    contacto: *Contacto,
    izq: ?*Nodo = null,
    der: ?*Nodo = null,
};

fn BST(comptime comparar: fn (*const Contacto, *const Contacto) std.math.Order) type {
    return struct {
        const Self = @This();

        raiz: ?*Nodo = null,
        allocator: std.mem.Allocator,

        pub fn insertar(self: *Self, c: *Contacto) !void {
            if (self.raiz == null) {
                const nuevo = try self.allocator.create(Nodo);
                nuevo.* = .{ .contacto = c };
                self.raiz = nuevo;
                return;
            }

            var actual: *Nodo = self.raiz.?;
            while (true) {
                switch (comparar(c, actual.contacto)) {
                    .lt => {
                        if (actual.izq == null) {
                            const nuevo = try self.allocator.create(Nodo);
                            nuevo.* = .{ .contacto = c };
                            actual.izq = nuevo;
                            return;
                        } else {
                            actual = actual.izq.?;
                        }
                    },
                    .eq, .gt => {
                        if (actual.der == null) {
                            const nuevo = try self.allocator.create(Nodo);
                            nuevo.* = .{ .contacto = c };
                            actual.der = nuevo;
                            return;
                        } else {
                            actual = actual.der.?;
                        }
                    },
                }
            }
        }

        fn inordenRec(nodo: ?*Nodo) void {
            const n = nodo orelse return;
            inordenRec(n.izq);
            //std.debug.print("{s}\n", .{n.contacto.nombre});
            n.contacto.imprimir();
            inordenRec(n.der);
        }

        pub fn inorden(self: *Self) void {
            inordenRec(self.raiz);
        }

        pub fn deinit(self: *Self) void {
            liberarNodos(self.allocator, self.raiz);
            self.raiz = null;
        }

        fn liberarNodos(allocator: std.mem.Allocator, nodo: ?*Nodo) void {
            const n = nodo orelse return;
            liberarNodos(allocator, n.izq);
            liberarNodos(allocator, n.der);
            allocator.destroy(n);
        }

        pub fn borrar(self: *Self, c: *Contacto) void {
            var padre: ?*Nodo = null;
            var actual: ?*Nodo = self.raiz;
            var es_hijo_izq: bool = false;

            while (actual) |nodo| {
                if (nodo.contacto == c) break; // encontrado
                                               
                padre = nodo;
                switch (comparar(c, nodo.contacto)) {
                    .lt => {
                        actual = nodo.izq;
                        es_hijo_izq = true;
                    },
                    .eq, .gt => {
                        actual = nodo.der;
                        es_hijo_izq = false;
                    },
                }
            }

            const nodo = actual orelse return;

            // Caso en que el nodo tenga 2 hijos
            if (nodo.izq != null and nodo.der != null) {
                // Minimo subarbol derecho
                var padre_suc: *Nodo = nodo;
                var sucesor: *Nodo = nodo.der.?;

                while (sucesor.izq) |izq| {
                    padre_suc = sucesor;
                    sucesor = izq;
                }

                nodo.contacto = sucesor.contacto;
                // borrar el sucesor (tiene máximo un hijo derecho)
                if (padre_suc == nodo) {
                    padre_suc.der = sucesor.der;
                } else {
                    padre_suc.izq = sucesor.der;
                }
                self.allocator.destroy(sucesor);
                return;
            }

            // Si solo tiene un hijo o es hoja
            const hijo: ?*Nodo = if (nodo.izq != null) nodo.izq else nodo.der;

            if (padre) |p| {
                if (es_hijo_izq) {
                    p.izq = hijo;
                } else {
                    p.der = hijo;
                }
            } else {
                // caso especial: borrando la raíz
                self.raiz = hijo;
            }

            self.allocator.destroy(nodo);
        }

        pub fn buscarPorNombre(self: *Self, nombre: []const u8) !*Contacto {
            var nodoActual: ?*Nodo = self.raiz;

            while(nodoActual != null) {
                switch( std.mem.order(u8, nombre, nodoActual.?.contacto.nombre) ) {
                    .lt => {
                        nodoActual = nodoActual.?.izq;
                    },
                    .eq => {
                        return nodoActual.?.contacto;
                    },
                    .gt => {
                        nodoActual = nodoActual.?.der;
                    }
                }
            }

            return error.ContactoNoEncontrado;
        }
    };
}

fn compararNombre(a: *const Contacto, b: *const Contacto) std.math.Order {
    return std.mem.order(u8, a.nombre, b.nombre);
}

fn calcularFechaActual() Fecha {
    const epoch_seconds = std.time.epoch.EpochSeconds{
        .secs = @intCast(std.time.timestamp()),
    };
    const epoch_day = epoch_seconds.getEpochDay();
    const year_day  = epoch_day.calculateYearDay();
    const month_day = year_day.calculateMonthDay();
    return .{
        .dia = month_day.day_index + 1,
        .mes = month_day.month.numeric(),
    };
}

fn diasHastaCumple(a: *const Contacto) u16 {
    const hoy = calcularFechaActual();
    const diasMes = [_]u16{ 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334 };

    const diaHoy    = diasMes[hoy.mes - 1]          + @as(u16, hoy.dia);
    const diaCumple = diasMes[a.cumpleanos.mes - 1]  + @as(u16, a.cumpleanos.dia);

    if (diaCumple >= diaHoy) {
        return diaCumple - diaHoy;
    } else {
        return 365 - diaHoy + diaCumple;
    }
}

fn compararCumpleanos(a: *const Contacto, b: *const Contacto) std.math.Order {
    return std.math.order(diasHastaCumple(a), diasHastaCumple(b));
}

pub const BSTAlfabetico = BST(compararNombre);
pub const BSTCumpleanos = BST(compararCumpleanos);
