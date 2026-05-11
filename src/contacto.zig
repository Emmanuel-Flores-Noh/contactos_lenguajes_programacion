const std = @import("std");
pub const Fecha = struct {
    dia: u8,
    mes: u8,
};

pub const Contacto = struct {
    nombre: []const u8,
    cumpleanos: Fecha,
    telefono: []const u8,
    correo: []const u8,
    pub fn imprimir(self: Contacto) void {
        std.debug.print("nombre: {s}\n\tcumpleaños: {d}/{d}\n\ttelefono: {s}\n\tcorreo: {s}\n", .{
            self.nombre, self.cumpleanos.dia, self.cumpleanos.mes, self.telefono, self.correo
        });
    }
};
