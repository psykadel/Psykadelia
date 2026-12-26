#pragma once
#include <CoreAudio/CoreAudio.h>
#include <stddef.h>
#include <stdint.h>
typedef struct Input Input;
typedef struct {
    double stamp;
    uint64_t frames, dropped;
    float left, right, bass, mid, treble, onset, energy, analysis_us;
} Meter;
Input *tide_input(void);
void tide_free(Input *);
typedef struct HueController HueController;
// Only non-secret preferences cross this boundary. The callback runs on the Hue worker.
HueController *tide_hue_open(const Input *, const char *preferences, uint8_t resume,
                             void (*savePreferences)(const char *));
char *tide_hue_poll(HueController *);
void tide_hue_release(char *);
void tide_hue_choose(HueController *, size_t index);
void tide_hue_suspend(HueController *);
void tide_hue_close(HueController *);
Meter tide_meter(const Input *);
void tide_push(const Input *, const float *lr, size_t frames, uint32_t rate, double end);
typedef struct {
    Input *input;
    AudioStreamBasicDescription format;
    double secondsPerTick;
} TapContext;
OSStatus captureIO(AudioObjectID, const AudioTimeStamp *, const AudioBufferList *,
                   const AudioTimeStamp *, AudioBufferList *, const AudioTimeStamp *, void *);
bool supportedPCM(AudioStreamBasicDescription);
OSStatus attachMeter(AudioObjectID, TapContext *, AudioDeviceIOProcID *);
typedef struct Renderer Renderer;
typedef struct { float motion, curl, hue, bloom, trails; uint32_t waves; } TideStyle;
Renderer *tide_renderer(void *layer);
// Nonblocking poll on the layer's thread. 0 preparing, 1 ready, -1 failed.
int32_t tide_ready(Renderer *);
double tide_draw(Renderer *, const Input *, uint32_t width, uint32_t height, float seconds, TideStyle);
void tide_close(Renderer *);
void tide_fixture(const Input *, uint64_t start, uint32_t frames, double end);
Input *createMeter(void);
