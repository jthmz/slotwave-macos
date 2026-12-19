#import <AppKit/AppKit.h>
int main(void) {
    @autoreleasepool {
        NSImage *image = [[NSImage alloc] initWithContentsOfFile:@"ui/slot-icon.svg"];
        if (!image) return 1;
        for (int size=16; size<=512; size*=2) {
            if (size == 64) continue;
            for (int scale=1; scale<=2; ++scale) {
                NSInteger px = size*scale;
                NSBitmapImageRep *bitmap=[[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL pixelsWide:px pixelsHigh:px bitsPerSample:8 samplesPerPixel:4 hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
                NSGraphicsContext.currentContext=[NSGraphicsContext graphicsContextWithBitmapImageRep:bitmap];
                [image drawInRect:NSMakeRect(0,0,px,px)];
                NSGraphicsContext.currentContext=nil;
                NSString *name=[NSString stringWithFormat:@"build_out/Slot.iconset/icon_%dx%d%@.png",size,size,scale==1?@"":@"@2x"];
                if (![[bitmap representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:name atomically:YES]) return 1;
            }
        }
    }
    return 0;
}
