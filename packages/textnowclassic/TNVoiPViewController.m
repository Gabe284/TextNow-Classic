#import "TNVoiPViewController.h"
#import "TNVoiPService.h"

@interface TNVoIPViewController ()
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UIButton *callButton;
@end

@implementation TNVoIPViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Voice Call";
    self.view.backgroundColor = [UIColor whiteColor];

    UILabel *name = [[UILabel alloc] initWithFrame:CGRectZero];
    name.translatesAutoresizingMaskIntoConstraints = NO;
    name.text = self.displayName.length ? self.displayName : self.contactValue;
    name.textAlignment = NSTextAlignmentCenter;
    name.font = [UIFont boldSystemFontOfSize:22.0];
    [self.view addSubview:name];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.statusLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.statusLabel.text = @"VoIP provider not configured";
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    self.statusLabel.numberOfLines = 0;
    self.statusLabel.textColor = [UIColor darkGrayColor];
    [self.view addSubview:self.statusLabel];

    self.callButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.callButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.callButton setTitle:@"Start Audio Call" forState:UIControlStateNormal];
    self.callButton.enabled = [[TNVoIPService sharedService] isAvailable];
    [self.callButton addTarget:self action:@selector(callTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.view addSubview:self.callButton];

    UILabel *detail = [[UILabel alloc] initWithFrame:CGRectZero];
    detail.translatesAutoresizingMaskIntoConstraints = NO;
    detail.numberOfLines = 0;
    detail.textAlignment = NSTextAlignmentCenter;
    detail.font = [UIFont systemFontOfSize:13.0];
    detail.textColor = [UIColor grayColor];
    detail.text = @"TextNow Classic needs a verified SIP/WebSocket signaling provider and native audio media engine before calls can be enabled. SMS session cookies are not SIP credentials. No call is started until a provider is configured.";
    [self.view addSubview:detail];

    UILabel *status = self.statusLabel;
    UIButton *callButton = self.callButton;
    NSDictionary *views = NSDictionaryOfVariableBindings(name, status, callButton, detail);
    [self.view addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"V:|-80-[name(40)]-24-[status(50)]-24-[callButton(44)]-20-[detail(110)]" options:NSLayoutFormatAlignAllCenterX metrics:nil views:views]];
    [self.view addConstraint:[NSLayoutConstraint constraintWithItem:name attribute:NSLayoutAttributeCenterX relatedBy:NSLayoutRelationEqual toItem:self.view attribute:NSLayoutAttributeCenterX multiplier:1.0 constant:0.0]];
    [self.view addConstraint:[NSLayoutConstraint constraintWithItem:self.statusLabel attribute:NSLayoutAttributeWidth relatedBy:NSLayoutRelationEqual toItem:self.view attribute:NSLayoutAttributeWidth multiplier:0.86 constant:0.0]];
    [self.view addConstraint:[NSLayoutConstraint constraintWithItem:detail attribute:NSLayoutAttributeWidth relatedBy:NSLayoutRelationEqual toItem:self.view attribute:NSLayoutAttributeWidth multiplier:0.86 constant:0.0]];
}

- (void)callTapped {
    [[TNVoIPService sharedService] placeAudioCallToContact:self.contactValue completion:^(NSError *error) {
        if (error) {
            UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Calling Unavailable" message:error.localizedDescription delegate:nil cancelButtonTitle:@"OK" otherButtonTitles:nil];
            [alert show];
        }
    }];
}

@end
