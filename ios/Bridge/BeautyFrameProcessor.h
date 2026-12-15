#import <Foundation/Foundation.h>
#import <CoreVideo/CoreVideo.h>

NS_ASSUME_NONNULL_BEGIN
/// Serialized by the caller. Returned buffers are owned independently of SDK render targets.
@interface BeautyFrameProcessor : NSObject
+ (NSString *)sdkVersion;
+ (BOOL)licenseUsable;
@property(nonatomic, readonly) NSInteger faceCount;
@property(nonatomic, readonly) NSInteger activeFaceLimit;
@property(nonatomic, readonly) double costMilliseconds;
@property(nonatomic, readonly, copy) NSString *backendSummary;
@property(nonatomic, readonly, copy) NSString *extraStatus;
- (nullable instancetype)initWithAssets:(NSString *)assets shaders:(NSString *)shaders error:(NSError **)error;
- (nullable CVPixelBufferRef)process:(CVPixelBufferRef)input values:(NSArray<NSNumber *> *)values
    style:(nullable NSString *)style filter:(nullable NSString *)filter maxFaces:(NSInteger)maxFaces
    error:(NSError **)error CF_RETURNS_RETAINED;
- (void)setBackground:(nullable NSString *)background blur:(float)blur;
- (void)setStudioLighting:(nullable NSString *)preset strength:(float)strength;
- (void)setChromaKey:(nullable NSString *)mode similarity:(float)similarity smoothness:(float)smoothness spill:(float)spill;
- (void)setBlush:(nullable NSString *)blushId strength:(float)strength;
- (void)setEyebrow:(nullable NSString *)eyebrowId strength:(float)strength;
- (void)setEyeMakeup:(nullable NSString *)eyeKey strength:(float)strength;
- (void)setSticker:(nullable NSString *)packId;
- (void)setAnchorHudEnabled:(BOOL)enabled;
- (void)setBlendshapeModelPath:(nullable NSString *)path;
- (void)setAvatarPath:(nullable NSString *)path mode:(nullable NSString *)mode;
- (void)setAvatarHudEnabled:(BOOL)enabled;
- (void)setLowLight:(nullable NSString *)preset strength:(float)strength;
- (void)setFrameBudgetMs:(float)budgetMs;
- (void)resetTracking;
@end
NS_ASSUME_NONNULL_END
