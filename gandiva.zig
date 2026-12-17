// This is a single file dependiency no need to install anything external
// How to use this file
// ```
// const g = @import("gandiva.zig");
// ```

const std = @import("std");

// Refference for all the avaliable function in this file
// pub fn draw_line(x1: i32, y1: i32, x2: i32, y2: i32, color: u32) void;
// pub fn draw_thick_line(x1: i32, y1: i32, x2: i32, y2: i32, thickness: i32, color: u32) void;

// Helper function to put pixels into framebuffer
pub fn put_pixel(pixels: []u8, width: usize, height: usize, x: u32, y: u32, r: u8, g: u8, b: u8) void {
    if (x >= width or y >= height) return;
    const index = (y * width + x) * 3;
    pixels[index + 0] = r;
    pixels[index + 1] = g;
    pixels[index + 2] = b;
}

// draw_line function is use to draw line from one point to another point like
// a(x1,y1) to b(x2, y2)
// pixels - is the frame buffer you declare in your main program
// width - is width of your buffer/screen
// height - is height of your buffer/screen
// x1, y1 - is the first point in space
// x2, y2 - is the second point in space
// color - is the color of your line. you can pass the hex value eg: 0xFFFF0000
pub fn draw_line(pixels: []u8, width: usize, height: usize, x1: i32, y1: i32, x2: i32, y2: i32, color: u32) void {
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

// draw_thick_line function is use to draw thick line from one point to another point like
// a(x1,y1) to b(x2, y2)
// pixels - is the frame buffer you declare in your main program
// width - is width of your buffer/screen
// height - is height of your buffer/screen
// x1, y1 - is the first point in space
// x2, y2 - is the second point in space
// thickness - is how thick you want your line to be
// color - is the color of your line. you can pass the hex value eg: 0xFFFF0000
pub fn draw_thick_line(pixels: []u8, width: usize, height: usize, x1: i32, y1: i32, x2: i32, y2: i32, thickness: i32, color: u32) void {
    const t = @divTrunc(thickness, 2);
    const start = t;
    const end = thickness - start;
    const new_x1 = x1 - start;
    const new_x2 = x2 - end;
    const thick: usize = @intCast(thickness);
    for (0..thick) |i| {
        const j: i32 = @intCast(i);
        draw_line(pixels, width, height, @intCast(new_x1 + j), y1, @intCast(new_x2 + j), y2, color);
    }
}
