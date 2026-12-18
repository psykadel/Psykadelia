#include "Bridge.h"
#include <math.h>
#include <string.h>

bool supportedPCM(AudioStreamBasicDescription f) {
    if (f.mFormatID != kAudioFormatLinearPCM || (f.mFormatFlags & kAudioFormatFlagIsBigEndian)
        || !f.mChannelsPerFrame || f.mSampleRate < 8000 || f.mSampleRate > 384000) return false;
    UInt32 n = f.mBitsPerChannel;
    bool valid = f.mFormatFlags & kAudioFormatFlagIsFloat ? (n == 32 || n == 64)
        : ((f.mFormatFlags & kAudioFormatFlagIsSignedInteger) && (n == 16 || n == 24 || n == 32));
    UInt32 channels = (f.mFormatFlags & kAudioFormatFlagIsNonInterleaved) ? 1 : f.mChannelsPerFrame;
    return valid && f.mBytesPerFrame == channels * (n / 8);
}

static inline float sample(const uint8_t *p, unsigned bytes, bool fp) {
    if (fp) {
        float x;
        if (bytes == 4) memcpy(&x, p, 4);
        else { double v; memcpy(&v,p,8); x = (float)v; }
        return isfinite(x) ? fmaxf(-4, fminf(x,4)) : 0;
    }
    int32_t x = 0;
    memcpy((uint8_t *)&x + 4 - bytes,p,bytes);
    return x * (1.f/2147483648.f);
}

// Both the private tap and the room microphone provide input buffers here.
// No input is copied to the device's output.
// This path never allocates, locks, logs, or calls Swift.
OSStatus captureIO(AudioObjectID id, const AudioTimeStamp *now, const AudioBufferList *list,
                   const AudioTimeStamp *time, AudioBufferList *output, const AudioTimeStamp *outTime, void *client) {
    TapContext *ctx = client;
    if (!list || !list->mNumberBuffers) return noErr;
    const AudioBuffer *a = list->mBuffers;
    const AudioBuffer *b = a->mNumberChannels == 1 && list->mNumberBuffers > 1 ? a + 1 : a;
    if (!a->mData || !b->mData || !a->mNumberChannels || !b->mNumberChannels) return noErr;
    unsigned bytes = ctx->format.mBitsPerChannel / 8;
    unsigned ls = bytes * a->mNumberChannels, rs = bytes * b->mNumberChannels;
    unsigned count = a->mDataByteSize / ls;
    if (count > b->mDataByteSize / rs) count = b->mDataByteSize / rs;
    const uint8_t *l = a->mData, *r = (uint8_t *)b->mData + (a->mNumberChannels > 1 ? bytes : 0);
    bool fp = ctx->format.mFormatFlags & kAudioFormatFlagIsFloat;
    double rate = ctx->format.mSampleRate;
    double start = time && (time->mFlags & kAudioTimeStampHostTimeValid)
        ? time->mHostTime * ctx->secondsPerTick : now->mHostTime * ctx->secondsPerTick - count/rate;
    for (unsigned offset=0; offset<count;) {
        float lr[256][2];
        unsigned n = count-offset > 256 ? 256 : count-offset;
        for (unsigned j=0; j<n; j++, l+=ls, r+=rs) {
            lr[j][0] = sample(l,bytes,fp);
            lr[j][1] = sample(r,bytes,fp);
        }
        offset += n;
        tide_push(ctx->input, &lr[0][0], n, (uint32_t)rate, start+offset/rate);
    }
    return noErr;
}
OSStatus attachMeter(AudioObjectID device, TapContext *ctx, AudioDeviceIOProcID *proc) {
    return AudioDeviceCreateIOProcID(device, captureIO, ctx, proc);
}

#include <dispatch/dispatch.h>
#include <pthread.h>
extern Input *tide_input_with_wake(void *, void (*)(void *), void (*)(void *, bool), void (*)(void *));
static void wakeWorker(void *s) { dispatch_semaphore_signal((dispatch_semaphore_t)s); }
static void waitForAudio(void *s, bool idle) {
    dispatch_semaphore_wait((dispatch_semaphore_t)s, dispatch_time(DISPATCH_TIME_NOW, idle ? 100*NSEC_PER_MSEC : 5*NSEC_PER_MSEC));
}
static void releaseWake(void *s) { dispatch_release((dispatch_semaphore_t)s); }

Input *createMeter(void) {
    return tide_input_with_wake(dispatch_semaphore_create(0), wakeWorker, waitForAudio, releaseWake);
}
