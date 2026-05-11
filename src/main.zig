const std = @import("std");
const bst = @import("bst.zig");
const csv = @import("csv.zig");
const Contacto = @import("contacto.zig").Contacto;
const Fecha = @import("contacto.zig").Fecha;

const stdin = std.io.getStdIn().reader();

const help =
    \\
    \\Comandos disponibles:
    \\  help          Muestra este mensaje
    \\  add           Agregar un nuevo contacto
    \\  del           Borrar un contacto por nombre
    \\  search        Buscar un contacto por nombre
    \\  printByName   Listar contactos ordenados alfabéticamente
    \\  printByBirth  Listar contactos ordenados por cumpleaños
    \\  save          Guardar contactos en un archivo CSV
    \\  exit          Salir del programa
    \\
;

fn borrarContacto(
    nombre: []const u8,
    lista: *std.ArrayList(*Contacto),
    arbolAlf: *bst.BSTAlfabetico,
    arbolCumple: *bst.BSTCumpleanos,
    allocator: std.mem.Allocator,
) anyerror!void {
    var indice: ?usize = null;
    for (lista.items, 0..) |c, i| {
        if (std.mem.eql(u8, c.nombre, nombre)) {
            indice = i;
            break;
        }
    }

    const idx = indice orelse return error.ContactoNoEncontrado; // no encontrado
    const contacto = lista.items[idx];

    arbolAlf.borrar(contacto);
    arbolCumple.borrar(contacto);

    allocator.free(contacto.nombre);
    allocator.free(contacto.telefono);
    allocator.free(contacto.correo);
    allocator.destroy(contacto);

    _ = lista.swapRemove(idx);
}

pub fn nuevoUsuario(lista: *std.ArrayList(*Contacto), arbolAlf: *bst.BSTAlfabetico, arbolCumple: *bst.BSTCumpleanos, allocator: std.mem.Allocator) anyerror!void {
    // Creamos un objeto contacto en el heap
    const nuevoContacto: *Contacto = try allocator.create(Contacto);
    errdefer allocator.destroy(nuevoContacto);
    
    // Obtener nombre
    std.debug.print("Nombre: ", .{});
    var buffer_str = try stdin.readUntilDelimiterAlloc(allocator, '\n', 100);
    defer allocator.free(buffer_str);

    nuevoContacto.nombre = try allocator.dupe(u8, buffer_str);

    while( true ) {
        std.debug.print("Cumpleaños (formato dd/mm): ", .{});
        allocator.free(buffer_str);
        buffer_str = try stdin.readUntilDelimiterAlloc(allocator, '\n', 100);
        nuevoContacto.cumpleanos = csv.parsearFecha(buffer_str) catch continue;
        break;
    }

    // Obtener correo
    std.debug.print("Telefono: ", .{});
    allocator.free(buffer_str);
    buffer_str = try stdin.readUntilDelimiterAlloc(allocator, '\n', 100);

    nuevoContacto.telefono = try allocator.dupe(u8, buffer_str);

    std.debug.print("Correo: ", .{});
    allocator.free(buffer_str);
    buffer_str = try stdin.readUntilDelimiterAlloc(allocator, '\n', 100);
    nuevoContacto.correo = try allocator.dupe(u8, buffer_str);

    try lista.append(nuevoContacto);

    try arbolAlf.insertar(nuevoContacto);
    try arbolCumple.insertar(nuevoContacto);
}

pub fn main() !void {
    var gpa: std.heap.GeneralPurposeAllocator(.{}) = .{};
    defer _ = gpa.deinit();
    const allocator = gpa.allocator();
    
    var listaContactos = std.ArrayList(*Contacto).init(allocator);

    defer {
        for (listaContactos.items) |c| {
            allocator.free(c.nombre);
            allocator.free(c.telefono);
            allocator.free(c.correo);
            allocator.destroy(c);
        }
        listaContactos.deinit();
    }


    std.debug.print("Archivo csv con los contactos: ", .{});
    var str_buffer = try stdin.readUntilDelimiterAlloc(allocator, '\n', 100);
    defer allocator.free(str_buffer);

    csv.leerCSV(allocator, str_buffer, &listaContactos) catch |err| switch (err) {
        error.ArchivoNoEncontrado => {
            std.debug.print("No se encontro el archivo CSV\n", .{});
            return;
        },
        error.FormatoInvalido => {
            std.debug.print("El archivo tiene un formato incorrecto\n", .{});
            return;
        },
        else => {
            std.debug.print("Error inesperado: {}\n", .{err});
            return;
        },
    };

    allocator.free(str_buffer);

    var arbolAlfabetico = bst.BSTAlfabetico{ .allocator = allocator };
    defer arbolAlfabetico.deinit();

    var arbolCumpleanos = bst.BSTCumpleanos{ .allocator = allocator };
    defer arbolCumpleanos.deinit();


    for (listaContactos.items) |c| {
        try arbolAlfabetico.insertar(c);
        try arbolCumpleanos.insertar(c);
    }

    while( true ) {
        std.debug.print("(help para mostrar comandos) > ", .{});
        str_buffer = try stdin.readUntilDelimiterAlloc(allocator, '\n', 100);

        if ( std.mem.eql(u8, str_buffer, "help") ) {
            std.debug.print(help, .{});
        }
        else if ( std.mem.eql(u8, str_buffer, "save") ) {
            allocator.free(str_buffer);
            std.debug.print("Nombre del archivo: ", .{});
            str_buffer = try stdin.readUntilDelimiterAlloc(allocator, '\n', 100);
            try csv.guardarCSV(str_buffer, &listaContactos);
        } 
        else if ( std.mem.eql(u8, str_buffer, "add") ) {
            try nuevoUsuario(&listaContactos, &arbolAlfabetico, &arbolCumpleanos, allocator); 
        }
        else if ( std.mem.eql(u8, str_buffer, "del") ) {
            allocator.free(str_buffer);
            std.debug.print("Nombre del contacto: ", .{});
            str_buffer = try stdin.readUntilDelimiterAlloc(allocator, '\n', 100);

            borrarContacto(str_buffer, &listaContactos, &arbolAlfabetico, &arbolCumpleanos, allocator) catch |err| switch (err) {
                error.ContactoNoEncontrado => {
                    std.debug.print("El usuario a borrar no se ha encontrado\n", .{});
                },
                else => return err
           };
        }
        else if ( std.mem.eql(u8, str_buffer, "search") ) {
            allocator.free(str_buffer);
            std.debug.print("Nombre del contacto: ", .{});
            str_buffer = try stdin.readUntilDelimiterAlloc(allocator, '\n', 100);

            const contacto = arbolAlfabetico.buscarPorNombre(str_buffer) catch |err| switch(err) {
                error.ContactoNoEncontrado => {
                    std.debug.print("El usuario a buscar no se ha encontrado\n", .{});
                    allocator.free(str_buffer);
                    continue;
                },
                else => return err
            };

            contacto.imprimir();
        }
        else if ( std.mem.eql(u8, str_buffer, "printByName") ) {
            arbolAlfabetico.inorden();
        }
        else if (std.mem.eql(u8, str_buffer, "printByBirth")) {
            arbolCumpleanos.inorden();
        }
        else if( std.mem.eql(u8, str_buffer, "exit") ) {
            break;
        }

        allocator.free(str_buffer);
    }
}
