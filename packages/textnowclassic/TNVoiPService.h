#import <Foundation/Foundation.h>

extern NSString * const TNVoIPErrorDomain;

@protocol TNVoIPProvider <NSObject>
- (BOOL)isReady;
- (void)placeAudioCallToContact:(NSString *)contact completion:(void (^)(NSError *error))completion;
- (void)endCurrentCall;
@end

@interface TNVoIPService : NSObject
@property (nonatomic, strong) id<TNVoIPProvider> provider;
+ (instancetype)sharedService;
- (BOOL)isAvailable;
- (void)placeAudioCallToContact:(NSString *)contact completion:(void (^)(NSError *error))completion;
- (void)endCurrentCall;
@end
