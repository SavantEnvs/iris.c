#define JPEG_IMPLEMENTATION
#include "../jpeg.h"

int LLVMFuzzerTestOneInput(const uint8_t *data, size_t size) {
    jpeg_image *img = jpeg_load_mem(data, size);
    if (!img) return -1;
    volatile uint8_t sum = 0;
    size_t total = (size_t)img->width * img->height * img->channels;
    for (size_t i = 0; i < total; i += 61) sum += img->data[i];
    (void)sum;
    jpeg_free(img);
    return 0;
}
