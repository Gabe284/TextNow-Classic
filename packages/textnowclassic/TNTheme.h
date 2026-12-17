#import <UIKit/UIKit.h>

@interface TNTheme : NSObject
+ (BOOL)isDark;
+ (UIColor *)backgroundColor;
+ (UIColor *)primaryTextColor;
+ (UIColor *)secondaryTextColor;
+ (void)applyToWindow:(UIWindow *)window;
@end
