#import "TNSettingsViewController.h"
#import "TNAPIClient.h"

@interface TNSettingsViewController () <UIAlertViewDelegate>
@end

@implementation TNSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Settings";
    self.tableView.backgroundColor = [UIColor colorWithWhite:0.95 alpha:1.0];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return 2; }
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return section == 0 ? 2 : 1; }

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    return section == 0 ? @"Account" : @"About";
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    if (section == 0) return @"Session cookies are stored in the iOS Keychain. Password storage is optional and disabled unless enabled during sign-in.";
    return @"TextNow Classic is an unofficial community project. It is not affiliated with or endorsed by TextNow. It uses TextNow web endpoints that may change without notice.";
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *identifier = @"TNSettingsRow";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleValue1 reuseIdentifier:identifier];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    if (indexPath.section == 0 && indexPath.row == 0) {
        cell.textLabel.text = @"Signed in as";
        cell.detailTextLabel.text = [TNAPIClient sharedClient].username ?: @"Unknown";
    } else if (indexPath.section == 0) {
        cell.textLabel.text = @"Log Out";
        cell.textLabel.textColor = [UIColor colorWithRed:0.78 green:0.12 blue:0.12 alpha:1.0];
        cell.textLabel.textAlignment = NSTextAlignmentCenter;
        cell.accessoryType = UITableViewCellAccessoryNone;
    } else {
        cell.textLabel.text = @"Version";
        cell.detailTextLabel.text = [[[NSBundle mainBundle] infoDictionary] objectForKey:@"CFBundleShortVersionString"] ?: @"0.1.0";
    }
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    if (indexPath.section != 0 || indexPath.row != 1) return;
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Log Out?" message:@"Remove the saved TextNow session from this device?" delegate:self cancelButtonTitle:@"Cancel" otherButtonTitles:@"Log Out", nil];
    [alert show];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
    if (buttonIndex != alertView.cancelButtonIndex) [[TNAPIClient sharedClient] logout];
}

@end
