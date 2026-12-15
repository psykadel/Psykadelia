// Drives the same callback, buffer conversion, worker notification and FFT
// as a real device. Does not create a tap or play anything.
#include "Bridge.h"
#include <assert.h>
#include <math.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

static void verify(unsigned bits, bool floating, bool planar, bool mono) {
    Input *input = createMeter();
    enum { count=800 };
    const unsigned bytes = bits/8;
    const unsigned stride = bytes*(planar || mono ? 1 : 2);
    uint8_t l[count * 16] = {0}, r[count * 8] = {0};
    for (unsigned i=0; i<count; ++i) {
        for (unsigned c=0; c < (mono?1:2); ++c) {
            double x = (c==0 ? .5 : -.25)*sin(i*2*M_PI/32.0);
            uint8_t *dest = planar && c ? r+i*stride : l+i*stride+c*bytes;
            if (floating && bits==32) { float f=x; memcpy(dest,&f,4); }
            else if (floating) memcpy(dest,&x,8);
            else { int32_t s=(int32_t)(x*2147483647.); memcpy(dest,(uint8_t *)&s+4-bytes,bytes); }
        }
    }
    AudioStreamBasicDescription fmt = {.mFormatID=kAudioFormatLinearPCM,.mBitsPerChannel=bits,
        .mFormatFlags=(floating?kAudioFormatFlagIsFloat:kAudioFormatFlagIsSignedInteger)|
                       (planar?kAudioFormatFlagIsNonInterleaved:0),
        .mBytesPerFrame=stride,.mChannelsPerFrame=mono?1:2,.mSampleRate=48000};
    assert(supportedPCM(fmt));
    TapContext ctx={input,fmt,1.e-9};
    AudioTimeStamp ts={.mHostTime=1000000000,.mFlags=kAudioTimeStampHostTimeValid};
    struct {UInt32 n; AudioBuffer b[2];} buffers = {planar?2:1,
        {{planar||mono?1:2,count*stride,l},{1,count*stride,r}}};
    assert(captureIO(0,&ts,(const AudioBufferList *)&buffers,&ts,NULL,NULL,&ctx)==0);
    Meter m={0};
    for (unsigned k=0; k<50 && m.frames<768; ++k) { usleep(1000);m=tide_meter(input); }
    assert(m.frames==768 && m.dropped==0 && fabs(m.stamp-1.016)<1.e-7);
    assert(m.left>0.3 && m.left<0.36);
    assert(fabs(m.left/m.right-(mono?1:2))<.001);
    tide_free(input);
}
int main(void) {
    for (int layout=0; layout<3; ++layout) {
        bool planar=layout==1, mono=layout==2;
        verify(32,true,planar,mono);
        verify(64,true,planar,mono);
        verify(16,false,planar,mono);
        verify(24,false,planar,mono);
        verify(32,false,planar,mono);
    }
    assert(!supportedPCM((AudioStreamBasicDescription){0}));
    puts("PASS 15 PCM conversions, frame timestamps, partial hop, stereo levels and invalid format");
}
