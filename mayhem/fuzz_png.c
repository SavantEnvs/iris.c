#define PNG_IMPLEMENTATION
#include "../png.h"

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
    png_image *img = png_load_mem(data, size);
    if (!img) return -1;
    volatile uint8_t sum = 0;
    size_t total = (size_t)img->width * img->height * img->channels;
    for (size_t i = 0; i < total; i += 61) sum += img->data[i];
    (void)sum;
    png_free(img);
    return 0;
}
