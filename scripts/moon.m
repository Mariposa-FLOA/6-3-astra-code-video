// clang -O3 -fobjc-arc -framework Foundation -framework Metal runner.m -o runner
#import <Foundation/Foundation.h>

#import <Metal/Metal.h>
#include <errno.h>
#include <math.h>
#include <time.h>

typedef struct {
    uint32_t w,h;
    float t;
    uint32_t frame, samples;
    float fps;
} Params;
_Static_assert(sizeof(Params)==24,"Metal ABI mismatch");

static void fail(NSString *msg) __attribute__((noreturn));
static void fail(NSString *msg) {
    fprintf(stderr,"runner: %s\n",msg.UTF8String);
    exit(1);
}
static uint32_t number(const char *s) {
    char *end;
    unsigned long long n = strtoull(s,&end,10);
    if (*s=='-' || s==end || *end || n>UINT32_MAX) fail(@"Expected a nonnegative 32-bit integer");
    return (uint32_t)n;
}
static id<MTLComputePipelineState> pipeline(id<MTLDevice> dev,id<MTLLibrary> lib,NSString *name) {
    id<MTLFunction> fn=[lib newFunctionWithName:name];
    if(!fn) fail([@"Missing kernel " stringByAppendingString:name]);
    NSError *err=nil;
    id<MTLComputePipelineState> state=[dev newComputePipelineStateWithFunction:fn error:&err];
    if(!state) fail(err.description);
    return state;
}
static void launch(id<MTLComputeCommandEncoder> enc,id<MTLComputePipelineState> state,Params p) {
    NSUInteger width=state.threadExecutionWidth;
    NSUInteger rows=MIN(8u,state.maxTotalThreadsPerThreadgroup/width);
    [enc dispatchThreads:MTLSizeMake(p.w,p.h,1) threadsPerThreadgroup:MTLSizeMake(width,rows,1)];
}
static double now(void) { return clock_gettime_nsec_np(CLOCK_UPTIME_RAW)*1e-9; }
int main(int argc,char **argv) {
    @autoreleasepool {
        if(argc!=8) fail(@"usage: ./runner main.metal width height fps start end samples >film.rgba");
        char *tail;
        float fps=strtof(argv[4],&tail);
        uint32_t w=number(argv[2]),h=number(argv[3]),start=number(argv[5]),end=number(argv[6]),samples=number(argv[7]);
        if(!w||!h||!samples||*tail||!isfinite(fps)||fps<=0||end<=start) fail(@"Invalid dimensions, fps, frame range or sample count");
        id<MTLDevice> dev=MTLCreateSystemDefaultDevice();
        if(!dev) fail(@"Metal device unavailable");
        size_t pixels=(size_t)w*h;
        if(pixels>dev.maxBufferLength/16) fail(@"Frame exceeds Metal buffer size limit");
        NSError *err=nil;
        NSString *source=[NSString stringWithContentsOfFile:[NSString stringWithUTF8String:argv[1]] encoding:NSUTF8StringEncoding error:&err];
        if(!source) fail(err.description);
        id<MTLLibrary> lib=[dev newLibraryWithSource:source options:nil error:&err];
        if(!lib) fail(err.description);
        id<MTLComputePipelineState> film=pipeline(dev,lib,@"film"),finish=pipeline(dev,lib,@"finish");
        id<MTLComputePipelineState> birds=pipeline(dev,lib,@"flock");
        id<MTLBuffer> flock=[dev newBufferWithLength:pixels*16 options:MTLResourceStorageModePrivate];
        NSData *data=[NSData dataWithContentsOfFile:@"pulse.bin"]; if(data.length!=16*end)fail(@"Unexpected envelope length");
        id<MTLBuffer> field=[dev newBufferWithLength:data.length options:MTLResourceStorageModeShared];
        if(!field || !flock) fail(@"Insufficient GPU memory");
        memcpy(field.contents,data.bytes,data.length);
        id<MTLCommandQueue> queue=[dev newCommandQueue];
        if(!queue) fail(@"Cannot create Metal command queue");
        enum { N=3 };
        id<MTLBuffer> hdr[N]={nil},out[N]={nil};
        id<MTLCommandBuffer> pending[N]={nil};
        NSUInteger count=end-start,depth=MIN(count,N);
        for(NSUInteger i=0;i<depth;i++) {
            hdr[i]=[dev newBufferWithLength:pixels*16 options:MTLResourceStorageModePrivate];
            out[i]=[dev newBufferWithLength:pixels*4 options:MTLResourceStorageModeShared];
            if(!hdr[i]||!out[i]) fail(@"Cannot allocate frame buffers");
        }
        fprintf(stderr,"%s | %ux%u @ %g | frames [%u,%u) | %u spp\n",dev.name.UTF8String,w,h,fps,start,end,samples);
        double begin=now(),last=begin;
        for(NSUInteger k=0;k<count+depth;k++) @autoreleasepool {
            NSUInteger i=k%depth;
            if(k>=depth) {
                [pending[i] waitUntilCompleted];
                if(pending[i].status!=MTLCommandBufferStatusCompleted)
                    fail([NSString stringWithFormat:@"Frame %lu: %@",start+k-depth,pending[i].error]);
                if(fwrite(out[i].contents,1,pixels*4,stdout)!=pixels*4) fail(@"Failed to write RGBA frame");
                pending[i]=nil;
                NSUInteger done=k-depth+1;
                double stamp=now();
                if(done==count||stamp-last>5) {
                    fprintf(stderr,"%lu/%lu | %.2f s | %.2f fps\n",done,count,stamp-begin,done/(stamp-begin));
                    last=stamp;
                }
            }
            if(k>=count) continue;
            uint32_t frame=start+(uint32_t)k;
            Params p={w,h,(float)(frame/(double)fps),frame,samples,fps};
            id<MTLCommandBuffer> cmd=[queue commandBuffer];
            if((p.t>15.f && p.t<20.31f)||(p.t>24.67f && p.t<28.f)){
              id<MTLBlitCommandEncoder> clear=[cmd blitCommandEncoder];
              [clear fillBuffer:flock range:NSMakeRange(0,pixels*16) value:0];[clear endEncoding];
              id<MTLComputeCommandEncoder> start=[cmd computeCommandEncoder];
              [start setComputePipelineState:birds];[start setBuffer:flock offset:0 atIndex:0];
              [start setBytes:&p length:sizeof(p) atIndex:1];
              [start dispatchThreads:MTLSizeMake(94,94,1) threadsPerThreadgroup:MTLSizeMake(16,8,1)];
              [start endEncoding];
            }
            id<MTLComputeCommandEncoder> enc=[cmd computeCommandEncoder];
            [enc setBuffer:flock offset:0 atIndex:4];
            [enc setBuffer:field offset:0 atIndex:3];
            if(!enc) fail(@"Cannot create compute encoder");
            [enc setComputePipelineState:film];
            [enc setBuffer:hdr[i] offset:0 atIndex:0];
            [enc setBytes:&p length:sizeof(p) atIndex:1];
            launch(enc,film,p);
            [enc setComputePipelineState:finish];
            [enc setBuffer:out[i] offset:0 atIndex:1];
            [enc setBytes:&p length:sizeof(p) atIndex:2];
            launch(enc,finish,p);
            [enc endEncoding];
            pending[i]=cmd;
            [cmd commit];
        }
        if(fflush(stdout)) fail(@"Cannot flush RGBA stream");
    }
    return 0;
}
