#include <lhdcv5BT.h>
#include <lhdcv5_api.h>
#include <stdio.h>

#define CHECK(expr) do { if (!(expr)) { fprintf(stderr, "Failed: %s\n", #expr); return 1; } } while (0)

int main(void) {
    HANDLE_LHDC_BT handle = NULL;
    uint32_t samples = 0, bytes = 0, frames = 0;
    int16_t pcm[240 * 2];
    uint8_t output[4096];
    for (unsigned i = 0; i < 240; ++i)
        pcm[2*i] = pcm[2*i+1] = ((int)(i % 48) - 24) * 512;

    CHECK(lhdcv5BT_get_handle(LHDC_VERSION_1, &handle) == 0 && handle);
    CHECK(lhdcv5BT_init_encoder(handle, 48000, LHDCBT_SMPL_FMT_S16,
          LHDC_QUALITY_MID, LHDC_MTU_3MBPS, LHDC_ENC_INTERVAL_10MS, 0) == 0);
    CHECK(lhdcv5BT_get_block_Size(handle, &samples) == 0 && samples == 240);
    CHECK(lhdcv5BT_encode(handle, pcm, sizeof(pcm), output, sizeof(output),
                           &bytes, &frames) == 0);
    CHECK(frames == 0 && bytes == 0);
    CHECK(lhdcv5BT_encode(handle, pcm, sizeof(pcm), output, sizeof(output),
                           &bytes, &frames) == 0);
    CHECK(frames == 2 && bytes > 0 && bytes <= sizeof(output));
    CHECK(lhdcv5BT_free_handle(handle) == 0);
    printf("Encoded %u frames, %u bytes\n", frames, bytes);
    return 0;
}
