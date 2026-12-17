#import "TNAppDelegate.h"
#import "TNAPIClient.h"
#import "TNLoginViewController.h"
#import "TNInboxViewController.h"
#import "TNTheme.h"

@implementation TNAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    self.window = [[UIWindow alloc] initWithFrame:[[UIScreen mainScreen] bounds]];
    self.window.backgroundColor = [UIColor whiteColor];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(sessionEnded:) name:TNSessionExpiredNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(sessionEnded:) name:TNLoggedOutNotification object:nil];
    [self showLogin];
    if ([[TNAPIClient sharedClient] hasStoredSession]) {
        [[TNAPIClient sharedClient] validateSessionWithCompletion:^(id object, NSError *error) {
            if (!error) [self showInbox];
            else [self showLogin];
        }];
    }
    [self.window makeKeyAndVisible];
    [TNTheme applyToWindow:self.window];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applicationDidBecomeActive:) name:UIApplicationDidBecomeActiveNotification object:nil];
    return YES;
}

- (void)applicationDidBecomeActive:(NSNotification *)notification {
    [[NSUserDefaults standardUserDefaults] synchronize];
    [TNTheme applyToWindow:self.window];
}

- (void)sessionEnded:(NSNotification *)notification {
    dispatch_async(dispatch_get_main_queue(), ^{ [self showLogin]; });
}

- (void)showLogin {
    TNLoginViewController *login = [[TNLoginViewController alloc] init];
    __weak typeof(self) weakSelf = self;
    login.loginSucceeded = ^{ [weakSelf showInbox]; };
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:login];
    self.window.rootViewController = navigation;
    [TNTheme applyToWindow:self.window];
}

- (void)showInbox {
    TNInboxViewController *inbox = [[TNInboxViewController alloc] initWithStyle:UITableViewStylePlain];
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:inbox];
    self.window.rootViewController = navigation;
    [TNTheme applyToWindow:self.window];
}

@end
