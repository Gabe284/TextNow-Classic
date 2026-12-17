#import "TNKeychain.h"
#import <Security/Security.h>

static NSString * const TNKeychainService = @"com.gabe284.textnowclassic";
static NSString * const TNPasswordAccount = @"remembered-password";

@implementation TNKeychain

+ (NSMutableDictionary *)queryForAccount:(NSString *)account {
    return [@{
        (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecAttrService: TNKeychainService,
        (__bridge id)kSecAttrAccount: account
    } mutableCopy];
}

+ (BOOL)setData:(NSData *)data forAccount:(NSString *)account {
    if (!data || !account.length) return NO;
    NSMutableDictionary *query = [self queryForAccount:account];
    NSDictionary *attributes = @{
        (__bridge id)kSecValueData: data,
        (__bridge id)kSecAttrAccessible: (__bridge id)kSecAttrAccessibleWhenUnlocked
    };
    OSStatus status = SecItemUpdate((__bridge CFDictionaryRef)query,
                                    (__bridge CFDictionaryRef)attributes);
    if (status == errSecItemNotFound) {
        [query addEntriesFromDictionary:attributes];
        status = SecItemAdd((__bridge CFDictionaryRef)query, NULL);
    }
    return status == errSecSuccess;
}

+ (NSData *)dataForAccount:(NSString *)account {
    if (!account.length) return nil;
    NSMutableDictionary *query = [self queryForAccount:account];
    query[(__bridge id)kSecReturnData] = @YES;
    query[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;
    CFTypeRef result = NULL;
    OSStatus status = SecItemCopyMatching((__bridge CFDictionaryRef)query, &result);
    if (status != errSecSuccess || !result) return nil;
    return CFBridgingRelease(result);
}

+ (void)deleteAccount:(NSString *)account {
    if (!account.length) return;
    NSDictionary *query = [self queryForAccount:account];
    SecItemDelete((__bridge CFDictionaryRef)query);
}

+ (BOOL)setPassword:(NSString *)password {
    NSData *data = [password dataUsingEncoding:NSUTF8StringEncoding];
    return [self setData:data forAccount:TNPasswordAccount];
}

+ (NSString *)password {
    NSData *data = [self dataForAccount:TNPasswordAccount];
    return data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : nil;
}

+ (void)deletePassword {
    [self deleteAccount:TNPasswordAccount];
}

@end
