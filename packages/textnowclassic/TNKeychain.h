#import <Foundation/Foundation.h>

@interface TNKeychain : NSObject
+ (BOOL)setData:(NSData *)data forAccount:(NSString *)account;
+ (NSData *)dataForAccount:(NSString *)account;
+ (void)deleteAccount:(NSString *)account;
+ (BOOL)setPassword:(NSString *)password;
+ (NSString *)password;
+ (void)deletePassword;
@end
