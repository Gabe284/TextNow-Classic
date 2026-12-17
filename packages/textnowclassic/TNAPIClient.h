#import <Foundation/Foundation.h>

extern NSString * const TNSessionExpiredNotification;
extern NSString * const TNLoggedOutNotification;

typedef void (^TNAPICompletion)(id object, NSError *error);

@interface TNAPIClient : NSObject
@property (nonatomic, assign, readonly) BOOL authenticated;
@property (nonatomic, copy, readonly) NSString *username;

+ (instancetype)sharedClient;
- (BOOL)hasStoredSession;
- (void)validateSessionWithCompletion:(TNAPICompletion)completion;
- (void)loginWithUsername:(NSString *)username
                 password:(NSString *)password
         completion:(TNAPICompletion)completion;
- (void)fetchConversationsWithCompletion:(TNAPICompletion)completion;
- (void)fetchMessagesForContact:(NSString *)contact
                beforeMessageId:(NSString *)messageID
                     completion:(TNAPICompletion)completion;
- (void)sendMessage:(NSString *)message
          toContact:(NSString *)contact
         completion:(TNAPICompletion)completion;
- (void)markConversationRead:(NSString *)contact
             latestMessageID:(NSString *)messageID
                  completion:(TNAPICompletion)completion;
- (void)logout;
@end
