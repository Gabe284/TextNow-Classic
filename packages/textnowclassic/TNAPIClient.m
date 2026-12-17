#import "TNAPIClient.h"
#import "TNKeychain.h"

NSString * const TNSessionExpiredNotification = @"TNSessionExpiredNotification";
NSString * const TNLoggedOutNotification = @"TNLoggedOutNotification";

static NSString * const TNBaseURL = @"https://www.textnow.com";
static NSString * const TNCookieAccount = @"textnow-session-cookies";
static NSString * const TNUsernameDefaultsKey = @"TNUsername";
static NSString * const TNUserAgent = @"Mozilla/5.0 (iPhone; CPU iPhone OS 9_3_6 like Mac OS X) AppleWebKit/601.1.46 (KHTML, like Gecko) Version/9.0 Mobile/13G37 Safari/601.1";

@interface TNAPIClient ()
@property (nonatomic, assign, readwrite) BOOL authenticated;
@property (nonatomic, copy, readwrite) NSString *username;
@property (nonatomic, strong) NSURLSession *session;
@property (nonatomic, copy) NSString *csrfToken;
@property (nonatomic, copy) NSString *cookieSignature;
@end

@implementation TNAPIClient

+ (instancetype)sharedClient {
    static TNAPIClient *client = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ client = [[TNAPIClient alloc] init]; });
    return client;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        NSURLSessionConfiguration *configuration = [NSURLSessionConfiguration defaultSessionConfiguration];
        configuration.HTTPCookieStorage = [NSHTTPCookieStorage sharedHTTPCookieStorage];
        configuration.HTTPShouldSetCookies = YES;
        configuration.timeoutIntervalForRequest = 30.0;
        configuration.timeoutIntervalForResource = 60.0;
        configuration.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
        self.session = [NSURLSession sessionWithConfiguration:configuration];
        [NSHTTPCookieStorage sharedHTTPCookieStorage].cookieAcceptPolicy = NSHTTPCookieAcceptPolicyAlways;
        self.username = [[NSUserDefaults standardUserDefaults] stringForKey:TNUsernameDefaultsKey];
        [self restoreCookies];
        self.csrfToken = [[self cookieNamed:@"XSRF-TOKEN"] value];
        self.authenticated = [self hasStoredSession];
    }
    return self;
}

#pragma mark - Cookie persistence

- (NSArray *)textNowCookies {
    NSMutableArray *cookies = [NSMutableArray array];
    for (NSHTTPCookie *cookie in [NSHTTPCookieStorage sharedHTTPCookieStorage].cookies) {
        if ([cookie.domain.lowercaseString rangeOfString:@"textnow.com"].location != NSNotFound) {
            [cookies addObject:cookie];
        }
    }
    return cookies;
}

- (NSHTTPCookie *)cookieNamed:(NSString *)name {
    for (NSHTTPCookie *cookie in [self textNowCookies]) {
        if ([cookie.name caseInsensitiveCompare:name] == NSOrderedSame) return cookie;
    }
    return nil;
}

- (void)refreshCSRFToken {
    NSString *value = [[self cookieNamed:@"XSRF-TOKEN"] value];
    if (value.length) self.csrfToken = value;
}

- (void)persistCookies {
    NSMutableArray *items = [NSMutableArray array];
    NSMutableArray *parts = [NSMutableArray array];
    for (NSHTTPCookie *cookie in [self textNowCookies]) {
        if (!cookie.name.length || !cookie.value.length) continue;
        NSMutableDictionary *item = [NSMutableDictionary dictionaryWithDictionary:@{
            @"Name": cookie.name,
            @"Value": cookie.value,
            @"Domain": cookie.domain ?: @"www.textnow.com",
            @"Path": cookie.path ?: @"/",
            @"Secure": @(cookie.isSecure)
        }];
        if (cookie.expiresDate) item[@"Expires"] = @([cookie.expiresDate timeIntervalSince1970]);
        [items addObject:item];
        [parts addObject:[NSString stringWithFormat:@"%@=%@;%@;%@", cookie.name, cookie.value, cookie.domain ?: @"", cookie.path ?: @""]];
    }
    NSString *signature = [parts componentsJoinedByString:@"|"];
    if ([signature isEqualToString:self.cookieSignature]) return;
    NSData *data = [NSJSONSerialization dataWithJSONObject:items options:0 error:NULL];
    if (data && [TNKeychain setData:data forAccount:TNCookieAccount]) self.cookieSignature = signature;
}

- (void)restoreCookies {
    NSData *data = [TNKeychain dataForAccount:TNCookieAccount];
    if (!data.length) return;
    id object = [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL];
    if (![object isKindOfClass:[NSArray class]]) return;
    NSMutableArray *parts = [NSMutableArray array];
    for (id raw in (NSArray *)object) {
        if (![raw isKindOfClass:[NSDictionary class]]) continue;
        NSDictionary *item = raw;
        NSString *name = item[@"Name"], *value = item[@"Value"];
        if (![name isKindOfClass:[NSString class]] || !name.length || ![value isKindOfClass:[NSString class]] || !value.length) continue;
        NSMutableDictionary *properties = [NSMutableDictionary dictionaryWithDictionary:@{
            NSHTTPCookieName: name,
            NSHTTPCookieValue: value,
            NSHTTPCookieDomain: item[@"Domain"] ?: @"www.textnow.com",
            NSHTTPCookiePath: item[@"Path"] ?: @"/",
            NSHTTPCookieVersion: @0
        }];
        if ([item[@"Secure"] boolValue]) properties[NSHTTPCookieSecure] = @"TRUE";
        NSNumber *expires = item[@"Expires"];
        if ([expires isKindOfClass:[NSNumber class]]) properties[NSHTTPCookieExpires] = [NSDate dateWithTimeIntervalSince1970:expires.doubleValue];
        NSHTTPCookie *cookie = [NSHTTPCookie cookieWithProperties:properties];
        if (cookie) {
            [[NSHTTPCookieStorage sharedHTTPCookieStorage] setCookie:cookie];
            [parts addObject:[NSString stringWithFormat:@"%@=%@;%@;%@", name, value, cookie.domain ?: @"", cookie.path ?: @""]];
        }
    }
    self.cookieSignature = [parts componentsJoinedByString:@"|"];
}

- (void)clearCookies {
    for (NSHTTPCookie *cookie in [self textNowCookies]) {
        [[NSHTTPCookieStorage sharedHTTPCookieStorage] deleteCookie:cookie];
    }
    [TNKeychain deleteAccount:TNCookieAccount];
    self.cookieSignature = nil;
    self.csrfToken = nil;
}

- (BOOL)hasStoredSession {
    return self.username.length > 0 && [self cookieNamed:@"connect.sid"].value.length > 0;
}

#pragma mark - Request helpers

+ (NSString *)encode:(NSString *)value {
    static NSCharacterSet *allowed = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        allowed = [NSCharacterSet characterSetWithCharactersInString:@"abcdefghijklmnopqrstuvwxyzABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789-._~"];
    });
    return [value stringByAddingPercentEncodingWithAllowedCharacters:allowed] ?: value;
}

- (NSString *)queryString:(NSDictionary *)query {
    if (!query.count) return @"";
    NSArray *keys = [[query allKeys] sortedArrayUsingSelector:@selector(compare:)];
    NSMutableArray *parts = [NSMutableArray array];
    for (NSString *key in keys) {
        id value = query[key];
        if (!value || value == [NSNull null]) continue;
        [parts addObject:[NSString stringWithFormat:@"%@=%@", [TNAPIClient encode:key], [TNAPIClient encode:[value description]]]];
    }
    return [parts componentsJoinedByString:@"&"];
}

- (NSMutableURLRequest *)requestWithMethod:(NSString *)method
                                      path:(NSString *)path
                                     query:(NSDictionary *)query
                                      body:(NSData *)body
                               contentType:(NSString *)contentType
                                      api:(BOOL)api {
    NSString *urlString = [TNBaseURL stringByAppendingString:path];
    NSString *queryString = [self queryString:query];
    if (queryString.length) urlString = [urlString stringByAppendingFormat:@"?%@", queryString];
    NSURL *url = [NSURL URLWithString:urlString];
    if (!url) return nil;
    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:url cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:30.0];
    request.HTTPMethod = method;
    [request setValue:TNUserAgent forHTTPHeaderField:@"User-Agent"];
    [request setValue:@"en-US,en;q=0.9" forHTTPHeaderField:@"Accept-Language"];
    [request setValue:@"https://www.textnow.com/login" forHTTPHeaderField:@"Referer"];
    [request setValue:@"https://www.textnow.com" forHTTPHeaderField:@"Origin"];
    if (api) {
        [request setValue:@"application/json, text/javascript, */*; q=0.01" forHTTPHeaderField:@"Accept"];
        [request setValue:@"XMLHttpRequest" forHTTPHeaderField:@"X-Requested-With"];
        if (self.csrfToken.length) [request setValue:self.csrfToken forHTTPHeaderField:@"X-XSRF-TOKEN"];
    } else {
        [request setValue:@"text/html,application/xhtml+xml,application/xml;q=0.9,*/*;q=0.8" forHTTPHeaderField:@"Accept"];
    }
    if (body.length) {
        request.HTTPBody = body;
        [request setValue:contentType ?: @"application/octet-stream" forHTTPHeaderField:@"Content-Type"];
        [request setValue:[NSString stringWithFormat:@"%lu", (unsigned long)body.length] forHTTPHeaderField:@"Content-Length"];
    }
    return request;
}

- (NSError *)errorWithStatus:(NSInteger)status json:(id)json {
    NSString *message = nil;
    if ([json isKindOfClass:[NSDictionary class]]) {
        message = json[@"message"] ?: json[@"error_description"] ?: json[@"error"];
        if (![message isKindOfClass:[NSString class]]) message = nil;
    }
    if (status == 401) message = @"Your TextNow session is not valid. Please sign in again.";
    else if (status == 403 && !message.length) message = @"TextNow rejected this request. The service may require a newer or different client.";
    else if (status == 404 && !message.length) message = @"The requested TextNow resource was not found.";
    else if (status == 429) message = @"TextNow is rate-limiting requests. Wait before retrying.";
    else if (status >= 500) message = @"TextNow's servers returned an error. Try again later.";
    else if (!message.length) message = [NSString stringWithFormat:@"TextNow returned HTTP %ld.", (long)status];
    return [NSError errorWithDomain:@"com.gabe284.textnowclassic" code:status userInfo:@{ NSLocalizedDescriptionKey: message, @"HTTPStatus": @(status) }];
}

- (void)perform:(NSURLRequest *)request loginRequest:(BOOL)isLogin completion:(TNAPICompletion)completion {
    if (!request) {
        NSError *error = [NSError errorWithDomain:@"com.gabe284.textnowclassic" code:400 userInfo:@{NSLocalizedDescriptionKey: @"Could not create the TextNow request."}];
        if (completion) completion(nil, error);
        return;
    }
    NSURLSessionDataTask *task = [self.session dataTaskWithRequest:request completionHandler:^(NSData *data, NSURLResponse *response, NSError *networkError) {
        [self refreshCSRFToken];
        [self persistCookies];
        NSHTTPURLResponse *http = [response isKindOfClass:[NSHTTPURLResponse class]] ? (NSHTTPURLResponse *)response : nil;
        NSInteger status = http.statusCode;
        id json = data.length ? [NSJSONSerialization JSONObjectWithData:data options:0 error:NULL] : nil;
        NSError *finalError = networkError;
        if (!finalError && status >= 400) finalError = [self errorWithStatus:status json:json];
        if (status == 401 && !isLogin) {
            BOOL wasAuthenticated = self.authenticated;
            self.authenticated = NO;
            if (wasAuthenticated) dispatch_async(dispatch_get_main_queue(), ^{
                [[NSNotificationCenter defaultCenter] postNotificationName:TNSessionExpiredNotification object:self];
            });
        }
        dispatch_async(dispatch_get_main_queue(), ^{
            if (completion) completion(json, finalError);
        });
    }];
    [task resume];
}

- (void)seedCSRFWithCompletion:(void (^)(NSError *error))completion {
    NSMutableURLRequest *request = [self requestWithMethod:@"GET" path:@"/login" query:nil body:nil contentType:nil api:NO];
    [self perform:request loginRequest:YES completion:^(id object, NSError *error) {
        [self refreshCSRFToken];
        if (self.csrfToken.length) { completion(nil); return; }
        if (error) { completion(error); return; }
        NSMutableURLRequest *fallback = [self requestWithMethod:@"GET" path:@"/api/init" query:nil body:nil contentType:nil api:YES];
        [self perform:fallback loginRequest:YES completion:^(id fallbackObject, NSError *fallbackError) {
            [self refreshCSRFToken];
            if (self.csrfToken.length) completion(nil);
            else completion(fallbackError ?: [NSError errorWithDomain:@"com.gabe284.textnowclassic" code:400 userInfo:@{NSLocalizedDescriptionKey: @"TextNow did not provide the session security token."}]);
        }];
    }];
}

- (NSString *)usernameFromObject:(id)object {
    if (![object isKindOfClass:[NSDictionary class]]) return nil;
    NSDictionary *dictionary = object;
    id value = dictionary[@"username"];
    if ([value isKindOfClass:[NSString class]] && [value length]) return value;
    for (NSString *key in @[@"user", @"data", @"settings", @"result", @"account"]) {
        id nested = dictionary[key];
        if ([nested isKindOfClass:[NSDictionary class]]) {
            value = nested[@"username"];
            if ([value isKindOfClass:[NSString class]] && [value length]) return value;
        }
    }
    return nil;
}

- (void)loginWithUsername:(NSString *)username password:(NSString *)password completion:(TNAPICompletion)completion {
    NSString *trimmed = [username stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!trimmed.length || !password.length) {
        if (completion) completion(nil, [NSError errorWithDomain:@"com.gabe284.textnowclassic" code:400 userInfo:@{NSLocalizedDescriptionKey: @"Enter your TextNow username and password."}]);
        return;
    }
    [self clearCookies];
    self.username = nil;
    self.authenticated = NO;
    __weak typeof(self) weakSelf = self;
    [self seedCSRFWithCompletion:^(NSError *seedError) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) return;
        if (seedError) { if (completion) completion(nil, seedError); return; }
        NSData *body = [NSJSONSerialization dataWithJSONObject:@{@"username": trimmed, @"password": password} options:0 error:NULL];
        NSMutableURLRequest *request = [self requestWithMethod:@"POST" path:@"/api/sessions" query:nil body:body contentType:@"application/json" api:YES];
        [self perform:request loginRequest:YES completion:^(id object, NSError *error) {
            if (error) { if (completion) completion(nil, error); return; }
            NSString *serverError = nil;
            if ([object isKindOfClass:[NSDictionary class]]) {
                id value = object[@"error_code"] ?: object[@"error"] ?: object[@"code"];
                if ([value isKindOfClass:[NSString class]]) serverError = value;
            }
            if (serverError.length) {
                NSError *loginError = [self errorWithStatus:401 json:object];
                if (completion) completion(nil, loginError);
                return;
            }
            self.username = [self usernameFromObject:object] ?: trimmed;
            self.authenticated = YES;
            NSMutableURLRequest *init = [self requestWithMethod:@"GET" path:@"/api/init" query:nil body:nil contentType:nil api:YES];
            [self perform:init loginRequest:YES completion:^(id initObject, NSError *initError) {
                NSString *canonical = [self usernameFromObject:initObject];
                if (canonical.length) self.username = canonical;
                [[NSUserDefaults standardUserDefaults] setObject:self.username forKey:TNUsernameDefaultsKey];
                [[NSUserDefaults standardUserDefaults] synchronize];
                [self persistCookies];
                if (completion) completion(object ?: @{}, nil);
            }];
        }];
    }];
}

- (void)validateSessionWithCompletion:(TNAPICompletion)completion {
    NSMutableURLRequest *request = [self requestWithMethod:@"GET" path:@"/api/init" query:nil body:nil contentType:nil api:YES];
    [self perform:request loginRequest:NO completion:^(id object, NSError *error) {
        if (!error) {
            self.authenticated = YES;
            NSString *canonical = [self usernameFromObject:object];
            if (canonical.length) {
                self.username = canonical;
                [[NSUserDefaults standardUserDefaults] setObject:canonical forKey:TNUsernameDefaultsKey];
                [[NSUserDefaults standardUserDefaults] synchronize];
            }
        }
        if (completion) completion(object, error);
    }];
}

- (NSArray *)arrayFromObject:(id)object keys:(NSArray *)keys {
    if ([object isKindOfClass:[NSArray class]]) return object;
    if (![object isKindOfClass:[NSDictionary class]]) return nil;
    NSDictionary *dictionary = object;
    for (NSString *key in keys) {
        id value = dictionary[key];
        if ([value isKindOfClass:[NSArray class]]) return value;
        if ([value isKindOfClass:[NSDictionary class]]) {
            for (NSString *nestedKey in keys) {
                id nested = value[nestedKey];
                if ([nested isKindOfClass:[NSArray class]]) return nested;
            }
        }
    }
    return nil;
}

- (NSInteger)statusForError:(NSError *)error {
    return [error.userInfo[@"HTTPStatus"] integerValue];
}

- (void)fetchConversationsWithCompletion:(TNAPICompletion)completion {
    NSMutableURLRequest *request = [self requestWithMethod:@"GET" path:@"/api/v3/contacts" query:@{@"page_size": @"100"} body:nil contentType:nil api:YES];
    [self perform:request loginRequest:NO completion:^(id object, NSError *error) {
        if (error) {
            // Older TextNow deployments expose the user's conversation list at
            // /api/users/{username}/conversations instead of /api/v3/contacts.
            if ([self statusForError:error] == 404 && self.username.length) {
                [self fetchLegacyConversationsWithCompletion:completion];
            } else if (completion) {
                completion(nil, error);
            }
            return;
        }
        NSArray *items = [self arrayFromObject:object keys:@[@"result", @"contacts", @"conversations"]];
        if (!items) {
            NSError *parseError = [NSError errorWithDomain:@"com.gabe284.textnowclassic" code:502 userInfo:@{NSLocalizedDescriptionKey: @"TextNow returned an unrecognized conversation list."}];
            if (completion) completion(nil, parseError);
            return;
        }
        if (completion) completion(items, nil);
    }];
}

- (void)fetchLegacyConversationsWithCompletion:(TNAPICompletion)completion {
    NSString *path = [NSString stringWithFormat:@"/api/users/%@/conversations", [TNAPIClient encode:self.username ?: @""]];
    NSMutableURLRequest *request = [self requestWithMethod:@"GET" path:path query:@{@"page_size": @"100"} body:nil contentType:nil api:YES];
    [self perform:request loginRequest:NO completion:^(id object, NSError *error) {
        if (error) { if (completion) completion(nil, error); return; }
        NSArray *items = [self arrayFromObject:object keys:@[@"result", @"conversations", @"contacts"]];
        if (!items) {
            NSError *parseError = [NSError errorWithDomain:@"com.gabe284.textnowclassic" code:502 userInfo:@{NSLocalizedDescriptionKey: @"TextNow returned an unrecognized legacy conversation list."}];
            if (completion) completion(nil, parseError);
            return;
        }
        if (completion) completion(items, nil);
    }];
}

- (void)fetchMessagesForContact:(NSString *)contact beforeMessageId:(NSString *)messageID completion:(TNAPICompletion)completion {
    if (!contact.length || !self.username.length) {
        if (completion) completion(nil, [NSError errorWithDomain:@"com.gabe284.textnowclassic" code:400 userInfo:@{NSLocalizedDescriptionKey: @"Missing conversation details."}]);
        return;
    }
    NSMutableDictionary *query = [NSMutableDictionary dictionaryWithDictionary:@{
        @"contact_value": contact,
        @"direction": @"past",
        @"page_size": @"30",
        @"get_archived": @"0"
    }];
    if (messageID.length) query[@"start_message_id"] = messageID;
    NSString *path = [NSString stringWithFormat:@"/api/users/%@/messages", [TNAPIClient encode:self.username]];
    NSMutableURLRequest *request = [self requestWithMethod:@"GET" path:path query:query body:nil contentType:nil api:YES];
    [self perform:request loginRequest:NO completion:^(id object, NSError *error) {
        if (error) { if (completion) completion(nil, error); return; }
        NSArray *items = [self arrayFromObject:object keys:@[@"messages", @"result"]];
        if (!items) {
            NSError *parseError = [NSError errorWithDomain:@"com.gabe284.textnowclassic" code:502 userInfo:@{NSLocalizedDescriptionKey: @"TextNow returned an unrecognized message list."}];
            if (completion) completion(nil, parseError);
            return;
        }
        if (completion) completion(items, nil);
    }];
}

- (void)sendMessage:(NSString *)message toContact:(NSString *)contact completion:(TNAPICompletion)completion {
    NSString *trimmed = [message stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!trimmed.length || !contact.length || !self.username.length) {
        if (completion) completion(nil, [NSError errorWithDomain:@"com.gabe284.textnowclassic" code:400 userInfo:@{NSLocalizedDescriptionKey: @"A destination and message are required."}]);
        return;
    }
    NSDictionary *payload = @{
        @"contact_value": contact,
        @"contact_type": @2,
        @"message": trimmed,
        @"read": @1,
        @"message_direction": @2,
        @"message_type": @1,
        @"from_name": self.username,
        @"has_video": @NO,
        @"new": @YES,
        @"date": [self iso8601Now]
    };
    NSData *jsonData = [NSJSONSerialization dataWithJSONObject:payload options:0 error:NULL];
    NSString *jsonString = [[NSString alloc] initWithData:jsonData encoding:NSUTF8StringEncoding];
    NSString *bodyString = [NSString stringWithFormat:@"json=%@", [TNAPIClient encode:jsonString ?: @"{}"]];
    NSData *body = [bodyString dataUsingEncoding:NSUTF8StringEncoding];
    NSString *path = [NSString stringWithFormat:@"/api/users/%@/messages", [TNAPIClient encode:self.username]];
    NSMutableURLRequest *request = [self requestWithMethod:@"POST" path:path query:nil body:body contentType:@"application/x-www-form-urlencoded; charset=UTF-8" api:YES];
    [self perform:request loginRequest:NO completion:^(id object, NSError *error) {
        if (completion) completion(error ? nil : (object ?: @{}), error);
    }];
}

- (NSString *)iso8601Now {
    NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
    formatter.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
    formatter.timeZone = [NSTimeZone timeZoneWithName:@"UTC"];
    formatter.dateFormat = @"yyyy-MM-dd'T'HH:mm:ss.SSS'Z'";
    return [formatter stringFromDate:[NSDate date]];
}

- (void)markConversationRead:(NSString *)contact latestMessageID:(NSString *)messageID completion:(TNAPICompletion)completion {
    if (!contact.length || !messageID.length || !self.username.length) { if (completion) completion(@{}, nil); return; }
    NSString *path = [NSString stringWithFormat:@"/api/users/%@/conversations/%@", [TNAPIClient encode:self.username], [TNAPIClient encode:contact]];
    NSDictionary *query = @{@"latest_message_id": messageID, @"http_method": @"PATCH"};
    NSData *body = [@"read=true" dataUsingEncoding:NSUTF8StringEncoding];
    NSMutableURLRequest *request = [self requestWithMethod:@"POST" path:path query:query body:body contentType:@"application/x-www-form-urlencoded; charset=UTF-8" api:YES];
    [self perform:request loginRequest:NO completion:^(id object, NSError *error) { if (completion) completion(object, error); }];
}

- (void)logout {
    self.authenticated = NO;
    self.username = nil;
    [self clearCookies];
    [TNKeychain deletePassword];
    [[NSUserDefaults standardUserDefaults] removeObjectForKey:TNUsernameDefaultsKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [[NSNotificationCenter defaultCenter] postNotificationName:TNLoggedOutNotification object:self];
}

@end
