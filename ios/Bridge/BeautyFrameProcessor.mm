#import "BeautyFrameProcessor.h"
#import "SnapBeauty.h"
#if __has_include(<SnapBeautyGPU/SnapBeautyGPU.h>)
#import <SnapBeautyGPU/SnapBeautyGPU.h>
#endif
#import <Accelerate/Accelerate.h>
#import <Metal/Metal.h>
#import <QuartzCore/QuartzCore.h>
#import <math.h>
#import <vector>

// The app only maps its normalized controls and owns the returned video buffers.
// Tracking, models, resources and rendering belong to the released SDK.
@implementation BeautyFrameProcessor {
    SnapBeautyEngine *_engine;
    NSString *_assets;
    NSString *_shaders;
    double _cost;
    double _startTime;
    int64_t _timestamp;
    NSString *_bgKey;
    float _bgBlur;
    BOOL _bgApplied;
    id<MTLTexture> _dynBgTex;
    std::vector<uint8_t> _dynBytes;
    NSString *_studioKey;
    float _studioStrength;
    BOOL _studioApplied;
    NSString *_chromaMode;
    float _chromaSimilarity;
    float _chromaSmoothness;
    float _chromaSpill;
    BOOL _chromaApplied;
    NSString *_blushId;
    float _blushStrength;
    NSString *_eyebrowId;
    float _eyebrowStrength;
    NSString *_eyeKey;
    float _eyeStrength;
    NSString *_stickerId;
    BOOL _stickerApplied;
    BOOL _anchorHudEnabled;
    BOOL _anchorApplied;
    NSString *_anchorSummary;
    NSString *_handSummary;
    NSString *_blendshapeModelPath;
    BOOL _blendshapeModelApplied;
    NSString *_avatarPath;
    NSString *_avatarMode;
    BOOL _avatarApplied;
    BOOL _avatarHudEnabled;
    BOOL _avatarHudApplied;
    NSString *_avatarSummary;
    NSString *_lowLightKey;
    float _lowLightStrength;
    BOOL _lowLightApplied;
    float _frameBudgetMs;
    CVPixelBufferPoolRef _pixelPool;
    size_t _poolWidth;
    size_t _poolHeight;
}
- (void)dealloc {
    if (_pixelPool) {
        CVPixelBufferPoolRelease(_pixelPool);
        _pixelPool = nil;
    }
}
+ (NSString *)sdkVersion { return [SnapBeautyEngine version]; }
// Registers the CC BY-SA host filters (Assets/host-filters/luts/*.png) shipped with this app; see host-filters/NOTICE.md.
+ (BOOL)registerHostFilters:(SnapBeautyEngine *)engine assets:(NSString *)assets error:(NSError **)error {
    NSString *folder = [assets stringByAppendingPathComponent:@"host-filters/luts"];
    for (NSString *name in [[NSFileManager defaultManager] contentsOfDirectoryAtPath:folder error:nil]) {
        if (![name.pathExtension isEqualToString:@"png"]) continue;
        NSData *png = [NSData dataWithContentsOfFile:[folder stringByAppendingPathComponent:name]];
        if (!png || ![engine registerFilter:name.stringByDeletingPathExtension png:png error:error]) return NO;
    }
    return YES;
}
+ (BOOL)licenseUsable { return [SnapBeauty licenseStatus].usable; }
- (instancetype)initWithAssets:(NSString *)assets shaders:(NSString *)shaders error:(NSError **)error {
    if ((self = [super init])) {
#if __has_include(<SnapBeautyGPU/SnapBeautyGPU.h>)
        (void)[SnapBeautyGPU isSupported];
#endif
        _assets = [assets copy]; _shaders = [shaders copy];
        _startTime = CACurrentMediaTime();
        _chromaSimilarity = 0.40f;
        _chromaSmoothness = 0.10f;
        _chromaSpill = 0.35f;
        _engine = [[SnapBeautyEngine alloc] initWithAssetsPath:_assets shadersPath:_shaders error:error];
        if (!_engine || ![BeautyFrameProcessor registerHostFilters:_engine assets:_assets error:error]) { _engine = nil; return nil; }
    }
    return self;
}
- (NSInteger)faceCount { return _engine.faceCount; }
- (NSInteger)activeFaceLimit { return _engine ? _engine.activeFaceLimit : 1; }
- (double)costMilliseconds { return _cost; }
- (NSString *)extraStatus {
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    if (_anchorHudEnabled && _handSummary.length > 0) [parts addObject:_handSummary];
    if (_anchorHudEnabled && _anchorSummary.length > 0) [parts addObject:_anchorSummary];
    if (_avatarHudEnabled && _avatarSummary.length > 0) [parts addObject:_avatarSummary];
    if ([_chromaMode isEqualToString:@"green"]) [parts addObject:@"绿幕"];
    else if ([_chromaMode isEqualToString:@"blue"]) [parts addObject:@"蓝幕"];
    if ([_lowLightKey isEqualToString:@"auto"] && _lowLightStrength > 0.001f) [parts addObject:@"暗光"];
    else if ([_lowLightKey isEqualToString:@"night"] && _lowLightStrength > 0.001f) [parts addObject:@"夜播"];
    else if ([_lowLightKey isEqualToString:@"backlit"] && _lowLightStrength > 0.001f) [parts addObject:@"逆光"];
    return [parts componentsJoinedByString:@" · "];
}
- (NSString *)backendSummary {
    if (!_engine) return @"CPU";
    NSString *lmk = _engine.activeInferenceBackend == SnapBeautyInferenceBackendGPU ? @"GPU" : @"CPU";
    const float segMs = _engine.lastSegmentationMs;
    if (segMs > 0.f && segMs < 900.f) {
        NSString *seg = _engine.segmentationGpuActive ? @"ANE" : @"CPU";
        NSString *tag = (_bgKey.length > 0 && _studioKey.length > 0) ? @"背景+追光"
            : (_studioKey.length > 0 ? @"追光" : @"背景");
        return [NSString stringWithFormat:@"%@·%@%@ %.0fms", lmk, tag, seg, segMs];
    }
    return lmk;
}
- (void)setFrameBudgetMs:(float)budgetMs {
    _frameBudgetMs = isfinite(budgetMs) && budgetMs >= 0.f ? budgetMs : 0.f;
    if (_engine) _engine.frameBudgetMs = _frameBudgetMs;
}
- (CVPixelBufferRef)process:(CVPixelBufferRef)input values:(NSArray<NSNumber *> *)values style:(NSString *)style filter:(NSString *)filter maxFaces:(NSInteger)maxFaces error:(NSError **)error {
    if ((values.count != 40 && values.count != 45) || maxFaces < 1 || maxFaces > 4) {
        if (error) *error = [NSError errorWithDomain:@"ai.snapbeauty.samples.processing" code:1
            userInfo:@{NSLocalizedDescriptionKey: @"人脸上限仅支持 1–4 人，且需要完整的效果参数。"}];
        return nil;
    }
    if (!_engine) {
        _engine = [[SnapBeautyEngine alloc] initWithAssetsPath:_assets shadersPath:_shaders error:error];
        if (!_engine || ![BeautyFrameProcessor registerHostFilters:_engine assets:_assets error:error]) { _engine = nil; return nil; }
        _engine.frameBudgetMs = _frameBudgetMs;
        _dynBgTex = nil;
        _bgApplied = NO;
        _studioApplied = NO;
        _chromaApplied = NO;
        _stickerApplied = NO;
        _anchorApplied = NO;
        _blendshapeModelApplied = NO;
        _avatarApplied = NO;
        _avatarHudApplied = NO;
        _lowLightApplied = NO;
        [self applyBackgroundToEngine];
        [self applyStudioLightingToEngine];
        [self applyChromaKeyToEngine];
        [self applyStickerToEngine];
        [self applyAnchorListenerToEngine];
        [self applyBlendshapeModelToEngine];
        [self applyAvatarToEngine];
        [self applyAvatarHudToEngine];
        [self applyLowLightToEngine];
    }
    _engine.maxFaces = maxFaces;
    _engine.frameBudgetMs = _frameBudgetMs;
    if ([_bgKey isEqualToString:@"dynamic"]) {
        [self updateDynamicBackgroundTexture];
    }
    const double start = CACurrentMediaTime();
    SnapBeautySkinParams *skin = [SnapBeautySkinParams new];
    skin.smoothing = values[0].floatValue;
    skin.brightening = values[1].floatValue;
    skin.rosiness = values[2].floatValue;
    skin.sharpness = values[28].floatValue;
    skin.texture = values[29].floatValue;
    skin.blemishRemoval = values[30].floatValue;
    skin.eyeBrightening = values[31].floatValue;
    skin.teethWhitening = values[32].floatValue;
    skin.undereyeBags = values[33].floatValue;
    skin.smileLines = values[34].floatValue;
    skin.faceContour = values[35].floatValue;
    skin.aegyoSal = values[38].floatValue;
    SnapBeautyFaceParams *face = [SnapBeautyFaceParams new];
    face.faceSlimming = values[3].floatValue;
    face.faceVTaper = values[4].floatValue;
    face.faceNarrowing = values[5].floatValue;
    face.faceShortening = values[6].floatValue;
    face.faceShrinking = values[7].floatValue;
    face.cheekboneWidth = values[8].floatValue;
    face.jawWidth = values[9].floatValue;
    face.eyeScale = values[10].floatValue;
    face.eyeRoundness = values[11].floatValue;
    face.chinLength = values[12].floatValue;
    face.foreheadHeight = values[13].floatValue;
    face.noseWidth = values[14].floatValue;
    face.mouthSize = values[15].floatValue;
    face.lipFullness = values[16].floatValue;
    face.eyePosition = values[17].floatValue;
    face.eyeCornerOpening = values[18].floatValue;
    face.eyelidFold = values[19].floatValue;
    face.eyeDistance = values[20].floatValue;
    face.eyeTilt = values[21].floatValue;
    face.noseLength = values[22].floatValue;
    face.philtrumLength = values[23].floatValue;
    face.mouthCorners = values[24].floatValue;
    face.browPosition = values[25].floatValue;
    face.browDistance = values[26].floatValue;
    face.browThickness = values[27].floatValue;
    _engine.skin = skin; _engine.face = face;
    [_engine setMakeup:style strength:values[36].floatValue];
    [_engine setFilter:filter strength:values[37].floatValue];
    [_engine setLipstick:values.count == 45 && values[44].floatValue > 0 ? [values subarrayWithRange:NSMakeRange(40, 4)] : nil strength:values.count == 45 ? values[44].floatValue : 0];
    [_engine setBlush:(_blushId.length > 0 && _blushStrength > 0.001f) ? _blushId : nil strength:_blushStrength];
    [_engine setEyebrow:(_eyebrowId.length > 0 && _eyebrowStrength > 0.001f) ? _eyebrowId : nil strength:_eyebrowStrength];
    if (_eyeKey.length == 0 || _eyeStrength <= 0.001f) {
        _engine.eyeMakeup = [SnapBeautyEyeMakeupParams off];
    } else if ([_eyeKey hasPrefix:@"lens:"]) {
        _engine.eyeMakeup = [SnapBeautyEyeMakeupParams contactLensOnly:[_eyeKey substringFromIndex:5] strength:_eyeStrength];
    } else {
        SnapBeautyEyeMakeupParams *eye = [SnapBeautyEyeMakeupParams new];
        eye.styleId = _eyeKey;
        eye.strength = _eyeStrength;
        eye.eyeshadowScale = 1.0f;
        eye.aegyoSalScale = 1.0f;
        eye.contactLensId = @"auto";
        eye.contactLensScale = 1.0f;
        _engine.eyeMakeup = eye;
    }
    _timestamp = MAX(_timestamp + 1, (int64_t)(CACurrentMediaTime() * 1e9));
    id<MTLTexture> texture = [_engine processPixelBuffer:input frontCamera:NO timestamp:_timestamp showOriginal:NO error:error];
    if (!texture) return nil;
    CVPixelBufferRef output = nil;
    if (!_pixelPool || _poolWidth != texture.width || _poolHeight != texture.height) {
        if (_pixelPool) {
            CVPixelBufferPoolRelease(_pixelPool);
            _pixelPool = nil;
        }
        NSDictionary *poolAttrs = @{(id)kCVPixelBufferPoolMinimumBufferCountKey: @3};
        NSDictionary *bufAttrs = @{
            (id)kCVPixelBufferPixelFormatTypeKey: @(kCVPixelFormatType_32BGRA),
            (id)kCVPixelBufferWidthKey: @(texture.width),
            (id)kCVPixelBufferHeightKey: @(texture.height),
            (id)kCVPixelBufferIOSurfacePropertiesKey: @{},
            (id)kCVPixelBufferMetalCompatibilityKey: @YES,
        };
        if (CVPixelBufferPoolCreate(kCFAllocatorDefault, (__bridge CFDictionaryRef)poolAttrs,
                                    (__bridge CFDictionaryRef)bufAttrs, &_pixelPool) == kCVReturnSuccess) {
            _poolWidth = texture.width;
            _poolHeight = texture.height;
        }
    }
    CVReturn result = _pixelPool
        ? CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, _pixelPool, &output)
        : CVPixelBufferCreate(kCFAllocatorDefault, texture.width, texture.height,
            kCVPixelFormatType_32BGRA,
            (__bridge CFDictionaryRef)@{(id)kCVPixelBufferIOSurfacePropertiesKey: @{}, (id)kCVPixelBufferMetalCompatibilityKey: @YES},
            &output);
    if (result != kCVReturnSuccess) {
        if (error) *error = [NSError errorWithDomain:NSOSStatusErrorDomain code:result userInfo:nil];
        return nil;
    }
    result = CVPixelBufferLockBaseAddress(output, 0);
    if (result != kCVReturnSuccess) {
        CFRelease(output);
        if (error) *error = [NSError errorWithDomain:NSOSStatusErrorDomain code:result userInfo:nil];
        return nil;
    }
    [texture getBytes:CVPixelBufferGetBaseAddress(output) bytesPerRow:CVPixelBufferGetBytesPerRow(output)
        fromRegion:MTLRegionMake2D(0, 0, texture.width, texture.height) mipmapLevel:0];
    // The release can return RGBA render targets despite documenting BGRA output.
    // Convert according to the actual Metal format before handing frames to RTC.
    if (texture.pixelFormat == MTLPixelFormatRGBA8Unorm) {
        vImage_Buffer buf = {
            .data = CVPixelBufferGetBaseAddress(output),
            .height = (vImagePixelCount)texture.height,
            .width = (vImagePixelCount)texture.width,
            .rowBytes = CVPixelBufferGetBytesPerRow(output)
        };
        const uint8_t permute[4] = {2, 1, 0, 3};
        vImagePermuteChannels_ARGB8888(&buf, &buf, permute, kvImageNoFlags);
    }
    CVPixelBufferUnlockBaseAddress(output, 0);
    _cost = (CACurrentMediaTime() - start) * 1000;
    return output;
}
- (void)updateDynamicBackgroundTexture {
    if (!_engine || !_engine.device) return;
    static const NSUInteger kSide = 64;
    if (_dynBytes.size() != kSide * kSide * 4) _dynBytes.resize(kSide * kSide * 4);
    const float t = (float)(CACurrentMediaTime() - _startTime);
    const float s = (float)kSide;
    size_t p = 0;
    for (NSUInteger y = 0; y < kSide; ++y) {
        const float fy = (float)y / s;
        for (NSUInteger x = 0; x < kSide; ++x) {
            const float fx = (float)x / s;
            const float w1 = 0.5f + 0.5f * sinf(fx * 4.2f + t * 1.3f + cosf(fy * 3.1f - t * 0.9f));
            const float w2 = 0.5f + 0.5f * cosf(fy * 4.5f - t * 1.1f + sinf(fx * 2.7f + t * 0.7f));
            const int r = (int)fminf(255.f, fmaxf(0.f, 24.f + 150.f * w1 + 55.f * (1.f - w2)));
            const int g = (int)fminf(255.f, fmaxf(0.f, 32.f + 135.f * w2 + 40.f * w1));
            const int b = (int)fminf(255.f, fmaxf(0.f, 92.f + 145.f * (0.5f * w1 + 0.5f * (1.f - fy))));
            _dynBytes[p++] = (uint8_t)r;
            _dynBytes[p++] = (uint8_t)g;
            _dynBytes[p++] = (uint8_t)b;
            _dynBytes[p++] = 255;
        }
    }
    if (!_dynBgTex) {
        MTLTextureDescriptor *desc = [MTLTextureDescriptor texture2DDescriptorWithPixelFormat:MTLPixelFormatRGBA8Unorm
                                                                                        width:kSide
                                                                                       height:kSide
                                                                                    mipmapped:NO];
        desc.usage = MTLTextureUsageShaderRead;
        desc.storageMode = MTLStorageModeShared;
        _dynBgTex = [_engine.device newTextureWithDescriptor:desc];
    }
    if (_dynBgTex) {
        [_dynBgTex replaceRegion:MTLRegionMake2D(0, 0, kSide, kSide)
                     mipmapLevel:0
                       withBytes:_dynBytes.data()
                     bytesPerRow:kSide * 4];
        [_engine setVirtualBackgroundTexture:_dynBgTex];
    }
}
- (void)applyBackgroundToEngine {
    if (!_engine) return;
    if (_bgKey.length == 0) {
        [_engine clearVirtualBackground];
    } else if ([_bgKey isEqualToString:@"blur"]) {
        [_engine setVirtualBackgroundBlur:_bgBlur];
    } else if ([_bgKey isEqualToString:@"dynamic"]) {
        [self updateDynamicBackgroundTexture];
    } else {
        NSString *path = [[_assets stringByAppendingPathComponent:@"vbg"] stringByAppendingPathComponent:[_bgKey stringByAppendingString:@".jpg"]];
        NSData *data = [NSData dataWithContentsOfFile:path];
        if (data.length > 0) {
            NSError *bgErr = nil;
            if (![_engine setVirtualBackgroundImageData:data error:&bgErr]) {
                NSLog(@"SnapBeautySamples: setVirtualBackgroundImageData failed (%@): %@", path, bgErr);
            }
        } else {
            NSLog(@"SnapBeautySamples: missing background image at %@", path);
            [_engine clearVirtualBackground];
        }
    }
    _bgApplied = YES;
}
- (void)setBackground:(nullable NSString *)background blur:(float)blur {
    NSString *normalized = background.length > 0 ? background : @"";
    const float clamped = isfinite(blur) ? fminf(1.0f, fmaxf(0.0f, blur)) : 0.0f;
    const BOOL keyChanged = !(_bgKey == normalized || [_bgKey isEqualToString:normalized]);
    const BOOL blurChanged = [normalized isEqualToString:@"blur"] && fabsf(clamped - _bgBlur) > 0.001f;
    if (_bgApplied && !keyChanged && !blurChanged) return;
    _bgKey = [normalized copy];
    _bgBlur = clamped;
    [self applyBackgroundToEngine];
}
- (void)applyStudioLightingToEngine {
    if (!_engine) return;
    SnapBeautyStudioLightingParams *params = nil;
    if ([_studioKey isEqualToString:@"studio_key"]) {
        params = [SnapBeautyStudioLightingParams studioKey];
    } else if ([_studioKey isEqualToString:@"cinematic_cool"]) {
        params = [SnapBeautyStudioLightingParams cinematicCool];
    } else if ([_studioKey isEqualToString:@"color_pop"]) {
        params = [SnapBeautyStudioLightingParams colorPop];
    } else {
        params = [SnapBeautyStudioLightingParams off];
    }
    const float s = isfinite(_studioStrength) ? fminf(1.0f, fmaxf(0.0f, _studioStrength)) : 0.0f;
    if (_studioKey.length > 0 && s > 0.001f) {
        params.bgDim *= s;
        params.bgDesaturate *= s;
        params.bgWarmth *= s;
        params.fgLift *= s;
        params.rimLight *= s;
    } else {
        params = [SnapBeautyStudioLightingParams off];
    }
    _engine.studioLighting = params;
    _studioApplied = YES;
}
- (void)setStudioLighting:(nullable NSString *)preset strength:(float)strength {
    NSString *normalized = preset.length > 0 ? preset : @"";
    const float clamped = isfinite(strength) ? fminf(1.0f, fmaxf(0.0f, strength)) : 0.0f;
    const BOOL keyChanged = !(_studioKey == normalized || [_studioKey isEqualToString:normalized]);
    const BOOL strengthChanged = normalized.length > 0 && fabsf(clamped - _studioStrength) > 0.001f;
    if (_studioApplied && !keyChanged && !strengthChanged) return;
    _studioKey = [normalized copy];
    _studioStrength = clamped;
    [self applyStudioLightingToEngine];
}
- (void)applyChromaKeyToEngine {
    if (!_engine) return;
    SnapBeautyChromaKeyParams *params = nil;
    if ([_chromaMode isEqualToString:@"green"]) {
        params = [SnapBeautyChromaKeyParams greenScreen];
        params.similarity = _chromaSimilarity;
        params.smoothness = _chromaSmoothness;
        params.spill = _chromaSpill;
    } else if ([_chromaMode isEqualToString:@"blue"]) {
        params = [SnapBeautyChromaKeyParams blueScreen];
        params.similarity = _chromaSimilarity;
        params.smoothness = _chromaSmoothness;
        params.spill = _chromaSpill;
    } else {
        params = [SnapBeautyChromaKeyParams off];
    }
    _engine.chromaKey = params;
    _chromaApplied = YES;
}
- (void)setChromaKey:(nullable NSString *)mode similarity:(float)similarity smoothness:(float)smoothness spill:(float)spill {
    NSString *normalized = mode.length > 0 ? mode : @"";
    const float sim = isfinite(similarity) ? fminf(1.0f, fmaxf(0.0f, similarity)) : 0.40f;
    const float sm = isfinite(smoothness) ? fminf(1.0f, fmaxf(0.0f, smoothness)) : 0.10f;
    const float sp = isfinite(spill) ? fminf(1.0f, fmaxf(0.0f, spill)) : 0.35f;
    const BOOL changed = !(_chromaMode == normalized || [_chromaMode isEqualToString:normalized]) ||
        fabsf(sim - _chromaSimilarity) > 0.001f || fabsf(sm - _chromaSmoothness) > 0.001f || fabsf(sp - _chromaSpill) > 0.001f;
    if (_chromaApplied && !changed) return;
    _chromaMode = [normalized copy];
    _chromaSimilarity = sim;
    _chromaSmoothness = sm;
    _chromaSpill = sp;
    [self applyChromaKeyToEngine];
}
- (void)setBlush:(nullable NSString *)blushId strength:(float)strength {
    _blushId = blushId.length > 0 ? [blushId copy] : @"";
    _blushStrength = isfinite(strength) ? fminf(1.0f, fmaxf(0.0f, strength)) : 0.0f;
}
- (void)setEyebrow:(nullable NSString *)eyebrowId strength:(float)strength {
    _eyebrowId = eyebrowId.length > 0 ? [eyebrowId copy] : @"";
    _eyebrowStrength = isfinite(strength) ? fminf(1.0f, fmaxf(0.0f, strength)) : 0.0f;
}
- (void)setEyeMakeup:(nullable NSString *)eyeKey strength:(float)strength {
    _eyeKey = eyeKey.length > 0 ? [eyeKey copy] : @"";
    _eyeStrength = isfinite(strength) ? fminf(1.0f, fmaxf(0.0f, strength)) : 0.0f;
}
- (void)applyStickerToEngine {
    if (!_engine) return;
    if (_stickerId.length == 0) {
        [_engine clearSticker];
    } else {
        NSString *path = [_stickerId hasPrefix:@"/"]
            ? _stickerId
            : [[_assets stringByAppendingPathComponent:@"stickers"] stringByAppendingPathComponent:_stickerId];
        NSError *err = nil;
        if (![_engine setStickerPath:path error:&err]) {
            NSLog(@"SnapBeautySamples: setStickerPath failed (%@): %@", path, err);
        }
    }
    _stickerApplied = YES;
}
- (void)setSticker:(nullable NSString *)packId {
    NSString *normalized = packId.length > 0 ? packId : @"";
    if (_stickerApplied && (_stickerId == normalized || [_stickerId isEqualToString:normalized])) return;
    _stickerId = [normalized copy];
    [self applyStickerToEngine];
}
static NSString *SBHandGestureLabel(SnapBeautyHandGesture g) {
    switch (g) {
        case SnapBeautyHandGestureFingerHeart: return @"单手比心";
        case SnapBeautyHandGestureTwoHandHeart: return @"双手大心";
        case SnapBeautyHandGestureVictory: return @"比耶";
        case SnapBeautyHandGestureThumbsUp: return @"点赞";
        case SnapBeautyHandGestureOk: return @"OK";
        case SnapBeautyHandGestureOpenPalm: return @"张手";
        case SnapBeautyHandGestureFist: return @"握拳";
        case SnapBeautyHandGesturePointUp: return @"单指";
        case SnapBeautyHandGestureLoveYou: return @"爱你";
        case SnapBeautyHandGestureSixSixSix: return @"666";
        case SnapBeautyHandGesturePistol: return @"比枪";
        case SnapBeautyHandGestureFistPalm: return @"抱拳";
        case SnapBeautyHandGestureNamaste: return @"合十";
        case SnapBeautyHandGestureNone:
        default: return @"常态";
    }
}
- (void)applyAnchorListenerToEngine {
    if (!_engine) return;
    if (!_anchorHudEnabled) {
        _anchorSummary = @"";
        _handSummary = @"";
        [_engine setFaceAnchorListener:nil];
        [_engine setHandAnchorListener:nil];
    } else {
        __weak BeautyFrameProcessor *weakSelf = self;
        [_engine setFaceAnchorListener:^(NSArray<SnapBeautyFaceAnchor *> *anchors) {
            BeautyFrameProcessor *strongSelf = weakSelf;
            if (!strongSelf) return;
            if (anchors.count == 0) {
                strongSelf->_anchorSummary = @"锚点:无脸";
                return;
            }
            SnapBeautyFaceAnchor *f = anchors.firstObject;
            NSMutableArray<NSString *> *flags = [NSMutableArray array];
            if (f.mouthOpen) [flags addObject:@"张嘴"];
            if (f.eyeBlink) [flags addObject:@"眨眼"];
            if (f.headNod) [flags addObject:@"点头"];
            NSString *flagText = flags.count > 0 ? [flags componentsJoinedByString:@"/"] : @"常态";
            strongSelf->_anchorSummary = [NSString stringWithFormat:@"Y%.0f° P%.0f° R%.0f° %@",
                                          roundf(f.yaw), roundf(f.pitch), roundf(f.roll), flagText];
        }];
        [_engine setHandAnchorListener:^(NSArray<SnapBeautyHandAnchor *> *hands) {
            BeautyFrameProcessor *strongSelf = weakSelf;
            if (!strongSelf) return;
            if (hands.count == 0) {
                strongSelf->_handSummary = @"手势:无";
                return;
            }
            NSMutableArray<NSString *> *items = [NSMutableArray arrayWithCapacity:hands.count];
            for (SnapBeautyHandAnchor *h in hands) {
                NSString *side = h.handedness == SnapBeautyHandednessLeft ? @"L"
                    : (h.handedness == SnapBeautyHandednessRight ? @"R" : @"?");
                if (h.gesture != SnapBeautyHandGestureNone) {
                    [items addObject:[NSString stringWithFormat:@"%@:%@%.0f%%",
                                      side, SBHandGestureLabel(h.gesture), roundf(h.gestureConfidence * 100.f)]];
                } else {
                    [items addObject:[NSString stringWithFormat:@"%@:手", side]];
                }
            }
            strongSelf->_handSummary = [NSString stringWithFormat:@"手(%lu) %@",
                                        (unsigned long)hands.count, [items componentsJoinedByString:@"/"]];
        }];
    }
    _anchorApplied = YES;
}
- (void)setAnchorHudEnabled:(BOOL)enabled {
    if (_anchorApplied && _anchorHudEnabled == enabled) return;
    _anchorHudEnabled = enabled;
    [self applyAnchorListenerToEngine];
}
- (void)applyBlendshapeModelToEngine {
    if (!_engine) return;
    [_engine setBlendshapeModelPath:_blendshapeModelPath.length > 0 ? _blendshapeModelPath : nil];
    _blendshapeModelApplied = YES;
}
- (void)setBlendshapeModelPath:(nullable NSString *)path {
    NSString *normalized = path.length > 0 ? path : @"";
    if (_blendshapeModelApplied && (_blendshapeModelPath == normalized || [_blendshapeModelPath isEqualToString:normalized])) return;
    _blendshapeModelPath = [normalized copy];
    [self applyBlendshapeModelToEngine];
}
- (void)applyAvatarToEngine {
    if (!_engine) return;
    if (_avatarPath.length == 0) {
        [_engine clearAvatar];
    } else {
        SnapBeautyAvatarMode mode = [_avatarMode isEqualToString:@"head_overlay"]
            ? SnapBeautyAvatarModeHeadOverlay
            : SnapBeautyAvatarModeReplaceBg;
        NSError *err = nil;
        if (![_engine setAvatarAsset:_avatarPath mode:mode error:&err]) {
            NSLog(@"SnapBeautySamples: setAvatarAsset failed (%@): %@", _avatarPath, err);
            [_engine clearAvatar];
        }
    }
    _avatarApplied = YES;
}
- (void)setAvatarPath:(nullable NSString *)path mode:(nullable NSString *)mode {
    NSString *normPath = path.length > 0 ? path : @"";
    NSString *normMode = [mode isEqualToString:@"head_overlay"] ? @"head_overlay" : @"replace_bg";
    const BOOL samePath = (_avatarPath == normPath || [_avatarPath isEqualToString:normPath]);
    const BOOL sameMode = (_avatarMode == normMode || [_avatarMode isEqualToString:normMode]);
    if (_avatarApplied && samePath && (normPath.length == 0 || sameMode)) return;
    _avatarPath = [normPath copy];
    _avatarMode = [normMode copy];
    [self applyAvatarToEngine];
}
- (void)applyAvatarHudToEngine {
    if (!_engine) return;
    if (!_avatarHudEnabled) {
        _avatarSummary = @"";
        [_engine setFaceBlendshapeListener:nil];
    } else {
        __weak BeautyFrameProcessor *weakSelf = self;
        [_engine setFaceBlendshapeListener:^(NSArray<SnapBeautyFaceBlendshape *> *frames) {
            BeautyFrameProcessor *strongSelf = weakSelf;
            if (!strongSelf) return;
            if (frames.count == 0) {
                strongSelf->_avatarSummary = @"3D 无脸";
                return;
            }
            SnapBeautyFaceBlendshape *f = frames.firstObject;
            const float smile = 0.5f * ([f weightForName:@"mouthSmileLeft"] + [f weightForName:@"mouthSmileRight"]);
            const float blink = 0.5f * ([f weightForName:@"eyeBlinkLeft"] + [f weightForName:@"eyeBlinkRight"]);
            const float jaw = [f weightForName:@"jawOpen"];
            strongSelf->_avatarSummary = [NSString stringWithFormat:@"3D 笑%02.0f 眨%02.0f 嘴%02.0f",
                                          fminf(99.f, fmaxf(0.f, smile * 100.f)),
                                          fminf(99.f, fmaxf(0.f, blink * 100.f)),
                                          fminf(99.f, fmaxf(0.f, jaw * 100.f))];
        }];
    }
    _avatarHudApplied = YES;
}
- (void)setAvatarHudEnabled:(BOOL)enabled {
    if (_avatarHudApplied && _avatarHudEnabled == enabled) return;
    _avatarHudEnabled = enabled;
    [self applyAvatarHudToEngine];
}
- (void)applyLowLightToEngine {
    if (!_engine) return;
    SnapBeautyLowLightParams *params = nil;
    if ([_lowLightKey isEqualToString:@"auto"]) {
        params = [SnapBeautyLowLightParams autoEnhance];
    } else if ([_lowLightKey isEqualToString:@"night"]) {
        params = [SnapBeautyLowLightParams night];
    } else if ([_lowLightKey isEqualToString:@"backlit"]) {
        params = [SnapBeautyLowLightParams backlit];
    } else {
        params = [SnapBeautyLowLightParams off];
    }
    const float s = isfinite(_lowLightStrength) ? fminf(1.0f, fmaxf(0.0f, _lowLightStrength)) : 0.0f;
    if (_lowLightKey.length > 0 && params.enabled && s > 0.001f) {
        params.strength = fminf(1.0f, fmaxf(0.0f, params.strength * s));
        params.denoise = fminf(1.0f, fmaxf(0.0f, params.denoise * s));
        params.exposure = fminf(1.0f, fmaxf(-1.0f, params.exposure * s));
        params.temperature = fminf(1.0f, fmaxf(-1.0f, params.temperature * s));
    } else {
        params = [SnapBeautyLowLightParams off];
    }
    _engine.lowLightEnhance = params;
    _lowLightApplied = YES;
}
- (void)setLowLight:(nullable NSString *)preset strength:(float)strength {
    NSString *normalized = preset.length > 0 ? preset : @"";
    const float clamped = isfinite(strength) ? fminf(1.0f, fmaxf(0.0f, strength)) : 0.0f;
    const BOOL keyChanged = !(_lowLightKey == normalized || [_lowLightKey isEqualToString:normalized]);
    const BOOL strengthChanged = normalized.length > 0 && fabsf(clamped - _lowLightStrength) > 0.001f;
    if (_lowLightApplied && !keyChanged && !strengthChanged) return;
    _lowLightKey = [normalized copy];
    _lowLightStrength = clamped;
    [self applyLowLightToEngine];
}
- (void)resetTracking {
    _engine = nil;
    _dynBgTex = nil;
    _bgApplied = NO;
    _studioApplied = NO;
    _chromaApplied = NO;
    _stickerApplied = NO;
    _anchorApplied = NO;
    _blendshapeModelApplied = NO;
    _avatarApplied = NO;
    _avatarHudApplied = NO;
    _lowLightApplied = NO;
}
@end
