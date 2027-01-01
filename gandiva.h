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


// To get started you can use the following example
// ```
// #define GANDIVA_IMPLEMENTATION
// #include "gandiva.h"
// ```
// This build was suppose to be  platform independent and mainly targeted for wasm projects
// If you are looking for native build than make sure to add this in your header
// ```
// #define GANDIVA_STD_BUILD
// ```


#ifndef GANDIVA_H
#define GANDIVA_H

#include <stdint.h>
#include <stddef.h>

#ifndef GANDIVACDEF
#define GANDIVACDEF static inline
#endif


typedef struct
{
    uint8_t a, r, g, b;
} Channels;


static inline uint32_t rgb(uint8_t a, uint8_t r, uint8_t g, uint8_t b)
{
    return (uint32_t)((uint32_t) a << 24 | (uint32_t)r << 16 | (uint32_t)g << 8 | (uint32_t)b);
}

static inline Channels channels(uint32_t color)
{
    return (Channels){
	.a = (uint8_t) ((color >> 8*3) &0xFF),
	.r = (uint8_t) ((color >> 8*2) &0xFF),
	.g = (uint8_t) ((color >> 8*1) &0xFF),
	.b = (uint8_t) ((color >> 8*0) &0xFF),
    };
}


// Helper function to put pixels into framebuffer
static inline void put_pixel(uint32_t *pixels, size_t width, size_t height, int32_t x, int32_t y, uint8_t r, uint8_t g, uint8_t b)
{
    const int32_t w = (int32_t)width;
    const int32_t h = (int32_t)height;
    if (x >= w || y >= h) return;
    const int32_t index = (y * w + x);
    const uint32_t color = rgb(r, g, b);
    const size_t i = (size_t)index;
    pixels[i] = color;
}

GANDIVACDEF void gdv_set_background(uint32_t *pixels, size_t width, size_t height, uint32_t color);
				    
GANDIVACDEF void gdv_fill_square(uint32_t *pixels, size_t canvas_width, size_t canvas_height, int32_t cx, int32_t cy, size_t square_width, size_t square_height, uint32_t color);
				 
GANDIVACDEF void gdv_line(uint32_t *pixels, size_t width, size_t height, int32_t x1, int32_t y1, int32_t x2, int32_t y2, uint32_t color);

GANDIVACDEF void gdv_thick_line(uint32_t *pixels, size_t width, size_t height, int32_t x1, int32_t y1, int32_t x2, int32_t y2, int32_t thickness, uint32_t color);

GANDIVACDEF int32_t gdv_square_collision(float a_tempx, float a_tempy, float a_scalex, float a_scaley, float b_tempx, float b_tempy, float b_scalex, float b_scaley);


#ifndef GANDIVA_STD_BUILD
GANDIVACDEF int gdv_write_ppm(uint32_t *pixels, size_t game_width, size_t game_height, const char *filename);
#endif

#endif //GANDIVA_H

#ifdef GANDIVA_IMPLEMENTATION

GANDIVACDEF void gdv_set_background(uint32_t *pixels, size_t width, size_t height, uint32_t color)
{
    int len = width * height;
    for(int i = 0; i < len; i++)
    {
        pixels[i] = color;
    }
}

GANDIVACDEF void gdv_fill_square(uint32_t *pixels, size_t canvas_width, size_t canvas_height, int32_t cx, int32_t cy, size_t square_width, size_t square_height, uint32_t color)
{
    size_t x1 = (size_t)cx;
    size_t y1 = (size_t)cy;
    size_t x2 = x1 + square_width;
    size_t y2 = y1 + square_height;
    Channels c = channels(color);
    for(size_t y = y1; y < y2; y++)
    {
	for(size_t x = x1; x < x2; x++)
	{
            put_pixel(pixels, canvas_width, canvas_height, x, y, c.r, c.g, c.b);
        }
    }
}

GANDIVACDEF void gdv_line(uint32_t *pixels, size_t width, size_t height, int32_t x1, int32_t y1, int32_t x2, int32_t y2, uint32_t color)
{
    Channels c = channels(color);

    int32_t x = x1;
    int32_t y = y1;


    int32_t dx = (x2 > x1) ? (x2 - x1) : (x1 - x2);
    int32_t sx = (x1 < x2) ? 1 : -1;
    int32_t dy = -((y2 > y1) ? (y2 - y1) : (y1 - y2));
    int32_t sy = (y1 < y2) ? 1 : -1;
    int32_t err = dx + dy;
    
    while (true) {
        put_pixel(pixels, width, height, x, y, c.r, c.g, c.b);
        if (x == x2 && y == y2) break;

        const int32_t e2 = 2 * err;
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

// TODO: Titing is not proper fix it
GANDIVACDEF void gdv_thick_line(uint32_t *pixels, size_t width, size_t height, int32_t x1, int32_t y1, int32_t x2, int32_t y2, int32_t thickness, uint32_t color)
{
    uint32_t t = thickness/2;
    uint32_t start = t;
    uint32_t end = thickness - start;
    // TODO: fix casting
    int32_t new_x1 = x1 - (int32_t)start;
    int32_t new_x2 = x2 - (int32_t)end;
    for(int32_t i = 0; i < thickness; i++)
    {
        gdv_line(pixels, width, height, (new_x1 + i), y1, (new_x2 + i), y2, color);
    }
}

GANDIVACDEF int32_t gdv_square_collision(float a_tempx, float a_tempy, float a_scalex, float a_scaley, float b_tempx, float b_tempy, float b_scalex, float b_scaley)
{
    float a_left = a_tempx;
    float a_right = a_tempx + a_scalex;
    float a_up = a_tempy;
    float a_down = a_tempy + a_scaley;

    
    float b_left = b_tempx;
    float b_right = b_tempx + b_scalex;
    float b_up = b_tempy;
    float b_down = b_tempy + b_scaley;

    if(a_right > b_left && a_left < b_right && a_down > b_up && a_up < b_down){
	float from_right = a_right - b_left;
	float from_left  = b_right - a_left;
	float from_down  = a_down - b_up;
	float from_up    = b_down - a_up;

	float best = from_right;
	if(from_left < best) { return 2; }
	if(from_down < best) { return 3; }
	if(from_up   < best) { return 4; }
	return 1;
	
    }

    return 0;
}


#endif // GANDIVA_IMPLEMENTATION

#ifdef GANDIVA_STD_BUILD
#include <stdio.h>

GANDIVACDEF int gdv_write_ppm(uint32_t *pixels, size_t game_width, size_t game_height, const char *filename)
{
    FILE *f = fopen(filename, "wb");
    if(f == 0) return -1;

    fprintf(f, "P6\n %zu %zu\n255\n", game_width, game_height);

    const size_t pixel_len = game_width * game_height;

    for(size_t i = 0; i < pixel_len; i++)
    {
        const Channels c = channels(pixels[i]);
	fputc(c.r, f);
	fputc(c.g, f);
	fputc(c.b, f);
    }
    fclose(f);
    printf("output image is %s is generated\n", filename);
    return 1;
}

#endif // GANDIVA_STD_BUILD
