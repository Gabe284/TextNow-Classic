#import "TNLoginViewController.h"
#import "TNAPIClient.h"
#import "TNKeychain.h"

@interface TNLoginViewController () <UITextFieldDelegate>
@property (nonatomic, strong) UITextField *usernameField;
@property (nonatomic, strong) UITextField *passwordField;
@property (nonatomic, strong) UISwitch *rememberSwitch;
@property (nonatomic, strong) UIButton *loginButton;
@property (nonatomic, strong) UIActivityIndicatorView *activity;
@property (nonatomic, strong) UILabel *statusLabel;
@end

@implementation TNLoginViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Sign In";
    self.view.backgroundColor = [UIColor colorWithWhite:0.97 alpha:1.0];

    UILabel *brand = [[UILabel alloc] initWithFrame:CGRectZero];
    brand.text = @"TextNow Classic";
    brand.font = [UIFont boldSystemFontOfSize:27.0];
    brand.textAlignment = NSTextAlignmentCenter;
    brand.textColor = [UIColor colorWithRed:0.05 green:0.48 blue:0.64 alpha:1.0];
    brand.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:brand];

    UILabel *subtitle = [[UILabel alloc] initWithFrame:CGRectZero];
    subtitle.text = @"A community-built client for legacy iOS";
    subtitle.font = [UIFont systemFontOfSize:13.0];
    subtitle.textAlignment = NSTextAlignmentCenter;
    subtitle.textColor = [UIColor grayColor];
    subtitle.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:subtitle];

    self.usernameField = [self textFieldWithPlaceholder:@"TextNow username or email" secure:NO];
    self.passwordField = [self textFieldWithPlaceholder:@"Password" secure:YES];
    self.passwordField.returnKeyType = UIReturnKeyGo;
    [self.view addSubview:self.usernameField];
    [self.view addSubview:self.passwordField];

    UILabel *rememberLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    rememberLabel.text = @"Remember password on this device";
    rememberLabel.font = [UIFont systemFontOfSize:13.0];
    rememberLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:rememberLabel];
    self.rememberSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    self.rememberSwitch.on = NO;
    self.rememberSwitch.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.rememberSwitch];

    self.loginButton = [UIButton buttonWithType:UIButtonTypeCustom];
    [self.loginButton setTitle:@"Sign In" forState:UIControlStateNormal];
    [self.loginButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    self.loginButton.backgroundColor = [UIColor colorWithRed:0.05 green:0.48 blue:0.64 alpha:1.0];
    self.loginButton.layer.cornerRadius = 6.0;
    [self.loginButton addTarget:self action:@selector(loginTapped) forControlEvents:UIControlEventTouchUpInside];
    self.loginButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.loginButton];

    self.activity = [[UIActivityIndicatorView alloc] initWithActivityIndicatorStyle:UIActivityIndicatorViewStyleGray];
    self.activity.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.activity];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.statusLabel.textAlignment = NSTextAlignmentCenter;
    self.statusLabel.numberOfLines = 0;
    self.statusLabel.font = [UIFont systemFontOfSize:12.0];
    self.statusLabel.textColor = [UIColor colorWithRed:0.72 green:0.12 blue:0.12 alpha:1.0];
    self.statusLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:self.statusLabel];

    UILabel *note = [[UILabel alloc] initWithFrame:CGRectZero];
    note.text = @"Unofficial client. Your sign-in is sent directly to TextNow over HTTPS. Never enter credentials on a device you do not trust.";
    note.textAlignment = NSTextAlignmentCenter;
    note.numberOfLines = 0;
    note.font = [UIFont systemFontOfSize:11.0];
    note.textColor = [UIColor grayColor];
    note.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:note];

    NSDictionary *views = @{@"brand": brand, @"subtitle": subtitle, @"user": self.usernameField,
                            @"pass": self.passwordField, @"remember": rememberLabel,
                            @"toggle": self.rememberSwitch, @"button": self.loginButton,
                            @"activity": self.activity, @"status": self.statusLabel, @"note": note};
    [self.view addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"V:|-18-[brand(30)]-2-[subtitle(18)]-20-[user(38)]-8-[pass(38)]-10-[remember(30)]-12-[button(40)]-4-[activity(20)]-4-[status(36)]-(>=6)-[note(34)]-10-|" options:0 metrics:nil views:views]];
    [self.view addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"H:|-24-[brand]-24-|" options:0 metrics:nil views:views]];
    [self.view addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"H:|-24-[subtitle]-24-|" options:0 metrics:nil views:views]];
    [self.view addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"H:|-24-[user]-24-|" options:0 metrics:nil views:views]];
    [self.view addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"H:|-24-[pass]-24-|" options:0 metrics:nil views:views]];
    [self.view addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"H:|-28-[remember]-[toggle]-24-|" options:0 metrics:nil views:views]];
    [self.view addConstraint:[NSLayoutConstraint constraintWithItem:self.rememberSwitch attribute:NSLayoutAttributeCenterY relatedBy:NSLayoutRelationEqual toItem:rememberLabel attribute:NSLayoutAttributeCenterY multiplier:1.0 constant:0.0]];
    [self.view addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"H:|-24-[button]-24-|" options:0 metrics:nil views:views]];
    [self.view addConstraint:[NSLayoutConstraint constraintWithItem:self.activity attribute:NSLayoutAttributeCenterX relatedBy:NSLayoutRelationEqual toItem:self.view attribute:NSLayoutAttributeCenterX multiplier:1.0 constant:0.0]];
    [self.view addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"H:|-20-[status]-20-|" options:0 metrics:nil views:views]];
    [self.view addConstraints:[NSLayoutConstraint constraintsWithVisualFormat:@"H:|-20-[note]-20-|" options:0 metrics:nil views:views]];

    self.usernameField.text = [[NSUserDefaults standardUserDefaults] stringForKey:@"TNUsername"];
    self.passwordField.text = [TNKeychain password];
    self.rememberSwitch.on = self.passwordField.text.length > 0;
}

- (UITextField *)textFieldWithPlaceholder:(NSString *)placeholder secure:(BOOL)secure {
    UITextField *field = [[UITextField alloc] initWithFrame:CGRectZero];
    field.placeholder = placeholder;
    field.borderStyle = UITextBorderStyleRoundedRect;
    field.autocapitalizationType = UITextAutocapitalizationTypeNone;
    field.autocorrectionType = UITextAutocorrectionTypeNo;
    field.keyboardType = UIKeyboardTypeEmailAddress;
    field.secureTextEntry = secure;
    field.delegate = self;
    field.returnKeyType = UIReturnKeyNext;
    field.translatesAutoresizingMaskIntoConstraints = NO;
    return field;
}

- (void)setBusy:(BOOL)busy {
    self.loginButton.enabled = !busy;
    self.loginButton.alpha = busy ? 0.55 : 1.0;
    if (busy) [self.activity startAnimating]; else [self.activity stopAnimating];
}

- (void)loginTapped {
    [self.view endEditing:YES];
    self.statusLabel.text = @"";
    [self setBusy:YES];
    [[TNAPIClient sharedClient] loginWithUsername:self.usernameField.text password:self.passwordField.text completion:^(id object, NSError *error) {
        [self setBusy:NO];
        if (error) {
            self.statusLabel.text = error.localizedDescription;
            return;
        }
        if (self.rememberSwitch.on) [TNKeychain setPassword:self.passwordField.text];
        else [TNKeychain deletePassword];
        if (self.loginSucceeded) self.loginSucceeded();
    }];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    if (textField == self.usernameField) [self.passwordField becomeFirstResponder];
    else [self loginTapped];
    return YES;
}

@end
