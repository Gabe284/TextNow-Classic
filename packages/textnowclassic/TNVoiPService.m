#import "TNVoiPService.h"

NSString * const TNVoIPErrorDomain = @"com.gabe284.textnowclassic.voip";

@implementation TNVoIPService

+ (instancetype)sharedService {
    static TNVoIPService *service = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ service = [[TNVoIPService alloc] init]; });
    return service;
}

- (BOOL)isAvailable {
    return self.provider != nil && [self.provider isReady];
}

- (void)placeAudioCallToContact:(NSString *)contact completion:(void (^)(NSError *))completion {
    if (!contact.length || ![self isAvailable]) {
        NSError *error = [NSError errorWithDomain:TNVoIPErrorDomain code:501 userInfo:@{
            NSLocalizedDescriptionKey: @"TextNow VoIP is not configured in this build. The legacy web login does not provide a verified SIP signaling contract or call credential flow."
        }];
        if (completion) completion(error);
        return;
    }
    [self.provider placeAudioCallToContact:contact completion:completion];
}

- (void)endCurrentCall {
    [self.provider endCurrentCall];
}

@end
