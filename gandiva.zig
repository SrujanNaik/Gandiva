// MIT License

// Copyright (c) 2026 SrujanNaik

// Permission is hereby granted, free of charge, to any person obtaining a copy of this software and
// associated documentation files (the "Software"), to deal in the Software without restriction, including
// without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell
// copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the
// following conditions:

// The above copyright notice and this permission notice shall be included in all copies or substantial
// portions of the Software.

// THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT
// LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO
// EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER
// IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE
// USE OR OTHER DEALINGS IN THE SOFTWARE.

// This is a single file dependiency no need to install anything external
// How to use this file
// ```
// const g = @import("gandiva.zig");
// ```

const std = @import("std");

// Refference for all the avaliable api in this library
//
// pub fn gdv_line(pixels: []i32, width: usize, height: usize, x1: i32, y1: i32, x2: i32, y2: i32, color: i32) void {
//
// pub fn gdv_thick_line(pixels: []i32,
//     width: usize, height: usize,
//     x1: i32, y1: i32,
//     x2: i32, y2: i32,
//     thickness: i32, color: i32) void;
//
// pub fn gdv_write_ppm(init: std.process.Init, game_pixels: []i32,
//     game_width: i32, game_height: i32, filename: []const u8) !void {

// Helper functions
pub fn rgb(r: u8, g: u8, b: u8) u32 {
    return ((@as(u32, r) << 16) | @as(u32, g) << 8) | @as(u32, b);
}

pub fn channels(color: u32) struct { r: u8, g: u8, b: u8 } {
    return .{
        .r = @truncate(color >> 16),
        .g = @truncate(color >> 8),
        .b = @truncate(color),
    };
}
// Helper function to put pixels into framebuffer
pub fn put_pixel(pixels: []u32, width: usize, height: usize, x: i32, y: i32, r: u8, g: u8, b: u8) void {
    const w: i32 = @intCast(width);
    const h: i32 = @intCast(height);
    if (x >= w or y >= h) return;
    const index = (y * w + x);
    const color = rgb(r, g, b);
    const i: usize = @as(usize, @intCast(index));
    pixels[i] = color;
}

// gdv_line function is use to draw line from one point to another point like
// a(x1,y1) to b(x2, y2)
// pixels - is the frame buffer you declare in your main program
// width - is width of your buffer/screen
// height - is height of your buffer/screen
// x1, y1 - is the first point in space
// x2, y2 - is the second point in space
// color - is the color of your line. you can pass the hex value eg: 0xFFFF0000
// example usage
// ```
// const color = 0xFFFF0000;
// gz.draw_line(&pixels, width, height, 40, 40, 40, 600, color);
// ```

pub fn gdv_line(pixels: []u32, width: usize, height: usize, x1: i32, y1: i32, x2: i32, y2: i32, color: u32) void {
    const r: u8 = @truncate(color >> 16);
    const g: u8 = @truncate(color >> 8);
    const b: u8 = @truncate(color);

    var x = x1;
    var y = y1;

    const dx: i32 = @intCast(@abs(x2 - x1));
    const dy: i32 = -@as(i32, @intCast(@abs(y2 - y1)));
    const sx: i32 = if (x1 < x2) 1 else -1;
    const sy: i32 = if (y1 < y2) 1 else -1;

    var err = dx + dy;
    var drawn: usize = 0;

    while (true) {
        put_pixel(pixels, width, height, @intCast(x), @intCast(y), r, g, b);
        drawn += 1;
        if (x == x2 and y == y2) break;

        const e2 = 2 * err;
        if (e2 >= dy) {
            err += dy;
            x += sx;
        }
        if (e2 <= dx) {
            err += dx;
            y += sy;
        }
    }
}

// gdv_thick_line function is use to draw thick line from one point to another point like
// a(x1,y1) to b(x2, y2)
// pixels - is the frame buffer you declare in your main program
// width - is width of your buffer/screen
// height - is height of your buffer/screen
// x1, y1 - is the first point in space
// x2, y2 - is the second point in space
// thickness - is how thick you want your line to be
// color - is the color of your line. you can pass the hex value eg: 0xFFFF0000
pub fn gdv_thick_line(pixels: []u32, width: usize, height: usize, x1: i32, y1: i32, x2: i32, y2: i32, thickness: i32, color: u32) void {
    const t = @divTrunc(thickness, 2);
    const start = t;
    const end = thickness - start;
    const new_x1 = x1 - start;
    const new_x2 = x2 - end;
    const thick: usize = @intCast(thickness);
    for (0..thick) |i| {
        const j: i32 = @intCast(i);
        gdv_line(pixels, width, height, @intCast(new_x1 + j), y1, @intCast(new_x2 + j), y2, color);
    }
}

// gdv_write_ppm writes the pixelbuffer into an image file in ppm format
// usage example:
// ```
// const filename: []const u8 = "output.ppm";
// try gz.gdv_write_ppm(init, &pixels, width, height, filename);
// ```
// note: init should be passed from main
pub fn gdv_write_ppm(init: std.process.Init, game_pixels: []u32, game_width: usize, game_height: usize, filename: []const u8) !void {
    const io = init.io;
    var safe: std.heap.SafeAllocator = .init(std.heap.page_allocator, .{});
    defer std.debug.assert(safe.deinit() == 0);
    const allocator = safe.allocator();

    var buf: [8192]u8 = undefined;
    var file_writer = std.Io.File.stdout().writerStreaming(init.io, &buf);
    const out = &file_writer.interface;

    var dir = std.Io.Dir.cwd();

    const file = try dir.createFile(io, filename, .{ .read = true });
    defer file.close(io);

    var header_buff: [32]u8 = undefined;
    const header = try std.mem.print(&header_buff, "P6\n {d} {d}\n255\n", .{ game_width, game_height });

    const pixel_len = game_width * game_height;
    const len = pixel_len * 3;
    const img_pixel = try allocator.alloc(u8, len);
    defer allocator.free(img_pixel);
    for (0..pixel_len) |i| {
        const pixel = game_pixels[i];
        const c = channels(pixel);
        img_pixel[i * 3 + 0] = c.r;
        img_pixel[i * 3 + 1] = c.g;
        img_pixel[i * 3 + 2] = c.b;
    }

    try file.writeStreamingAll(io, header);
    try file.writeStreamingAll(io, img_pixel);

    try out.writeAll("header read back:\n");
}

// sets background to one defined color
//example usage
// ```
// gz.gdv_set_background(&pixels, 0x00000000);
// ``
pub fn gdv_set_background(pixels: []u32, color: u32) void {
    for (0..pixels.len) |i| {
        pixels[i] = color;
    }
}

// puts a thin circle for radius r
// example
// ```
// gz.gdv_circle(&pixels, width, height, 700, 100, 100, 0xFFFF0000);
// ```
pub fn gdv_circle(pixels: []u32, canvas_width: usize, canvas_height: usize, cx: i32, cy: i32, r: i32, color: u32) void {
    const outer = r * r;
    const inner = (r - 1) * (r - 1);
    var y = cy - r;
    while (y <= cy + r) : (y += 1) {
        var x = cx - r;
        while (x <= cx + r) : (x += 1) {
            const dx = x - cx;
            const dy = y - cy;
            const d2 = dx * dx + dy * dy;
            const c = channels(color);
            if (d2 <= outer and d2 > inner) {
                put_pixel(pixels, canvas_width, canvas_height, @intCast(x), @intCast(y), c.r, c.g, c.b);
            }
        }
    }
}

// puts a circle with thickness
// example
// ```
// gz.gdv_thick_circle(&pixels, width, height, 200, 200, 100, 10, 0xFFFF0000);
// ```
pub fn gdv_thick_circle(pixels: []u32, canvas_width: usize, canvas_height: usize, cx: i32, cy: i32, r: i32, thickness: i32, color: u32) void {
    const outer = r * r;
    const inner = (r - thickness) * (r - thickness);
    var y = cy - r;
    while (y <= cy + r) : (y += 1) {
        var x = cx - r;
        while (x <= cx + r) : (x += 1) {
            const dx = x - cx;
            const dy = y - cy;
            const d2 = dx * dx + dy * dy;
            const c = channels(color);
            if (d2 <= outer and d2 > inner) {
                put_pixel(pixels, canvas_width, canvas_height, @intCast(x), @intCast(y), c.r, c.g, c.b);
            }
        }
    }
}

// puts entire circle with filled color
// example
// ```
// gz.gdv_fill_circle(&pixels, width, height, 500, 500, 100, 0xFFFF0000);
// ```
pub fn gdv_fill_circle(pixels: []u32, canvas_width: usize, canvas_height: usize, cx: i32, cy: i32, r: i32, color: u32) void {
    const outer = r * r;
    var y = cy - r;
    while (y <= cy + r) : (y += 1) {
        var x = cx - r;
        while (x <= cx + r) : (x += 1) {
            const dx = x - cx;
            const dy = y - cy;
            const d2 = dx * dx + dy * dy;
            const c = channels(color);
            if (d2 <= outer) {
                put_pixel(pixels, canvas_width, canvas_height, @intCast(x), @intCast(y), c.r, c.g, c.b);
            }
        }
    }
}

// square
pub fn gdv_fill_square(pixels: []u32, canvas_width: usize, canvas_height: usize, cx: i32, cy: i32, square_width: usize, square_height: usize, color: u32) void {
    const x1: usize = @intCast(cx);
    const y1: usize = @intCast(cy);
    const x2 = x1 + square_width;
    const y2 = y1 + square_height;
    const c = channels(color);
    for (y1..y2) |y| {
        for (x1..x2) |x| {
            put_pixel(pixels, canvas_width, canvas_height, @intCast(x), @intCast(y), c.r, c.g, c.b);
        }
    }
}
