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


#ifndef GANDIVA_H
#define GANDIVA_H

#include <stdint.h>
#include <stddef.h>

#ifndef GANDIVACDEF
#define GANDIVACDEF static inline
#endif

typedef struct
{
    uint8_t r, g, b;
} Channels;


static inline uint32_t rgb(uint8_t r, uint8_t g, uint8_t b)
{
    return (uint32_t)((uint32_t)r << 16 | (uint32_t)g << 8 | (uint32_t)b);
}

static inline Channels channels(uint32_t color)
{
    return (Channels){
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

#ifndef GANDIVA_NO_STD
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



#endif // GANDIVA_IMPLEMENTATION

#ifdef GANDIVA_NO_STD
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

#endif // GANDIVA_NO_STD
