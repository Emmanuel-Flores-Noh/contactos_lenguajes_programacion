const std = @import("std");
const Contacto = @import("contacto.zig").Contacto;
const Fecha = @import("contacto.zig").Fecha;

// espera formato "dd/mm"
pub fn parsearFecha(str: []const u8) !Fecha {
    const sep = std.mem.indexOf(u8, str, "/") orelse return error.FormatoInvalido;
    return .{
        .dia = try std.fmt.parseInt(u8, str[0..sep], 10),
        .mes = try std.fmt.parseInt(u8, str[sep + 1 ..], 10),
    };
}

pub fn leerCSV(
    allocator: std.mem.Allocator,
    path: []const u8,
    lista: *std.ArrayList(*Contacto),
) !void {
    const file = std.fs.cwd().openFile(path, .{}) catch return error.ArchivoNoEncontrado;
    defer file.close();

    var buf: [1024]u8 = undefined;
    const reader = file.reader();
    var primera_linea = true;

    while (try reader.readUntilDelimiterOrEof(&buf, '\n')) |linea| {
        // saltar encabezado
        if (primera_linea) {
            primera_linea = false;
            continue;
        }

        // limpiar \r en Windows
        const linea_limpia = std.mem.trimRight(u8, linea, "\r");
        if (linea_limpia.len == 0) continue;

        var campos: [4][]const u8 = undefined;
        var iter = std.mem.splitScalar(u8, linea_limpia, ',');
        var i: usize = 0;
        while (iter.next()) |campo| : (i += 1) {
            if (i >= 4) return error.FormatoInvalido;
            campos[i] = campo;
        }

        if (i != 4) return error.FormatoInvalido;

        const contacto = try allocator.create(Contacto);
        contacto.* = .{
            .nombre    = try allocator.dupe(u8, campos[0]),
            .cumpleanos = try parsearFecha(campos[1]),
            .telefono  = try allocator.dupe(u8, campos[2]),
            .correo    = try allocator.dupe(u8, campos[3]),
        };

        try lista.append(contacto);
    }
}

pub fn guardarCSV(
    path: []const u8,
    lista: *std.ArrayList(*Contacto),
) !void {
    const file = try std.fs.cwd().createFile(path, .{ .truncate = true });
    defer file.close();

    const writer = file.writer();

    // encabezado
    try writer.writeAll("nombre,cumpleanos,telefono,correo\n");

    for (lista.items) |c| {
        try writer.print("{s},{d:0>2}/{d:0>2},{s},{s}\n", .{
            c.nombre,
            c.cumpleanos.dia,
            c.cumpleanos.mes,
            c.telefono,
            c.correo,
        });
    }
}
