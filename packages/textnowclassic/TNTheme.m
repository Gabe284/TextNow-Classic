#import "TNTheme.h"

@implementation TNTheme

+ (BOOL)isDark {
    NSString *theme = [[NSUserDefaults standardUserDefaults] stringForKey:@"TNTheme"] ?: @"system";
    // iOS 7-9 has no system-wide dark appearance API. "System" therefore
    // follows the platform's native light appearance on these OS versions.
    return [theme isEqualToString:@"dark"];
}

+ (UIColor *)backgroundColor { return [self isDark] ? [UIColor colorWithWhite:0.10 alpha:1.0] : [UIColor whiteColor]; }
+ (UIColor *)primaryTextColor { return [self isDark] ? [UIColor colorWithWhite:0.94 alpha:1.0] : [UIColor colorWithWhite:0.10 alpha:1.0]; }
+ (UIColor *)secondaryTextColor { return [self isDark] ? [UIColor colorWithWhite:0.68 alpha:1.0] : [UIColor grayColor]; }

+ (void)applyToWindow:(UIWindow *)window {
    BOOL dark = [self isDark];
    UIColor *background = [self backgroundColor];
    UIColor *text = [self primaryTextColor];
    UIColor *bar = dark ? [UIColor colorWithWhite:0.14 alpha:1.0] : [UIColor colorWithWhite:0.97 alpha:1.0];
    [UINavigationBar appearance].barTintColor = bar;
    [UINavigationBar appearance].tintColor = dark ? [UIColor colorWithRed:0.35 green:0.68 blue:1.0 alpha:1.0] : [UIColor colorWithRed:0.0 green:0.38 blue:0.78 alpha:1.0];
    [UINavigationBar appearance].titleTextAttributes = @{NSForegroundColorAttributeName:text};
    [UITableView appearance].backgroundColor = background;
    [UITableViewCell appearance].backgroundColor = background;
    [UILabel appearance].textColor = text;
    if (window) {
        window.backgroundColor = background;
        window.tintColor = [UINavigationBar appearance].tintColor;
        if (window.rootViewController.isViewLoaded) window.rootViewController.view.backgroundColor = background;
    }
}

@end
