#import <UIKit/UIKit.h>

@interface TNLoginViewController : UIViewController
@property (nonatomic, copy) void (^loginSucceeded)(void);
@end
