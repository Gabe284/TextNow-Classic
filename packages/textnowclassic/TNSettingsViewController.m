#import "TNSettingsViewController.h"
#import "TNAPIClient.h"
#import "TNTheme.h"

@interface TNSettingsViewController () <UIAlertViewDelegate>
@end

@implementation TNSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Settings";
    self.tableView.backgroundColor = [TNTheme backgroundColor];
    [self.tableView reloadData];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [[NSUserDefaults standardUserDefaults] synchronize];
    [TNTheme applyToWindow:self.navigationController.view.window];
    self.tableView.backgroundColor = [TNTheme backgroundColor];
    [self.tableView reloadData];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 3; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    return section == 0 ? 2 : (section == 1 ? 3 : 1);
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return @[@"Account", @"Preferences", @"About"][section];
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 0) return @"Session cookies are stored in the iOS Keychain.";
    if (section == 1) return @"Advanced appearance, stock-app shortcuts, and Home Screen visibility preferences are also available in the device Settings app under TextNow Classic. On iOS 9, System appearance is light.";
    return @"TextNow Classic is an unofficial community project. It is not affiliated with or endorsed by TextNow.";
}

- (UITableViewCell *)cellForSwitch:(UITableView *)tableView title:(NSString *)title key:(NSString *)key {
    static NSString *identifier = @"TNPreferenceSwitch";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleDefault reuseIdentifier:identifier];
    cell.textLabel.text = title;
    UISwitch *toggle = [[UISwitch alloc] initWithFrame:CGRectZero];
    toggle.on = [[NSUserDefaults standardUserDefaults] boolForKey:key];
    toggle.tag = [key isEqualToString:@"TNIntegratePhoneApp"] ? 1 : 2;
    [toggle addTarget:self action:@selector(shortcutSwitchChanged:) forControlEvents:UIControlEventValueChanged];
    cell.accessoryView = toggle;
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    return cell;
}

- (void)shortcutSwitchChanged:(UISwitch *)sender {
    NSString *key = sender.tag == 1 ? @"TNIntegratePhoneApp" : @"TNIntegrateMessagesApp";
    [[NSUserDefaults standardUserDefaults] setBool:sender.on forKey:key];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *identifier = @"TNSettingsRow";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:identifier];
    cell.textLabel.textColor = [TNTheme primaryTextColor];
    cell.detailTextLabel.textColor = [TNTheme secondaryTextColor];
    cell.accessoryView = nil;
    cell.accessoryType = UITableViewCellAccessoryNone;
    cell.selectionStyle = UITableViewCellSelectionStyleNone;

    if (indexPath.section == 0 && indexPath.row == 0) {
        cell.textLabel.text = @"Signed in as";
        cell.detailTextLabel.text = [TNAPIClient sharedClient].username ?: @"Unknown";
    } else if (indexPath.section == 0) {
        cell.textLabel.text = @"Log Out";
        cell.textLabel.textColor = [UIColor colorWithRed:0.78 green:0.12 blue:0.12 alpha:1.0];
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
    } else if (indexPath.section == 1 && indexPath.row == 0) {
        cell.textLabel.text = @"Theme";
        NSString *theme = [[NSUserDefaults standardUserDefaults] stringForKey:@"TNTheme"] ?: @"system";
        cell.detailTextLabel.text = [@{@"system":@"System", @"light":@"Light", @"dark":@"Dark"} objectForKey:theme] ?: @"System";
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    } else if (indexPath.section == 1 && indexPath.row == 1) {
        return [self cellForSwitch:tableView title:@"Phone.app Shortcuts" key:@"TNIntegratePhoneApp"];
    } else if (indexPath.section == 1) {
        return [self cellForSwitch:tableView title:@"Messages.app Shortcuts" key:@"TNIntegrateMessagesApp"];
    } else {
        cell.textLabel.text = @"Version";
        cell.detailTextLabel.text = [[[NSBundle mainBundle] infoDictionary] objectForKey:@"CFBundleShortVersionString"] ?: @"0.1.0";
    }
    return cell;
}

- (void)showThemePicker {
    UIAlertController *picker = [UIAlertController alertControllerWithTitle:@"App Theme" message:@"Choose the appearance used by TextNow Classic." preferredStyle:UIAlertControllerStyleActionSheet];
    NSArray *values = @[@"system", @"light", @"dark"];
    NSArray *titles = @[@"System", @"Light", @"Dark"];
    for (NSUInteger i = 0; i < values.count; i++) {
        NSString *value = values[i];
        [picker addAction:[UIAlertAction actionWithTitle:titles[i] style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            [[NSUserDefaults standardUserDefaults] setObject:value forKey:@"TNTheme"];
            [[NSUserDefaults standardUserDefaults] synchronize];
            [TNTheme applyToWindow:self.navigationController.view.window];
            [self.tableView reloadData];
        }]];
    }
    [picker addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    picker.popoverPresentationController.sourceView = self.view;
    picker.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1);
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    if (indexPath.section == 1 && indexPath.row == 0) { [self showThemePicker]; return; }
    if (indexPath.section != 0 || indexPath.row != 1) return;
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Log Out?" message:@"Remove the saved TextNow session from this device?" delegate:self cancelButtonTitle:@"Cancel" otherButtonTitles:@"Log Out", nil];
    [alert show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
    if (buttonIndex != alertView.cancelButtonIndex) [[TNAPIClient sharedClient] logout];
}

@end
