#import "TNInboxViewController.h"
#import "TNAPIClient.h"
#import "TNThreadViewController.h"
#import "TNSettingsViewController.h"

@interface TNInboxViewController () <UISearchBarDelegate, UIAlertViewDelegate>
@property (nonatomic, strong) NSArray *conversations;
@property (nonatomic, strong) NSArray *filteredConversations;
@property (nonatomic, strong) UISearchBar *searchBar;
@property (nonatomic, strong) UIRefreshControl *refresh;
@property (nonatomic, strong) NSTimer *pollTimer;
@end

@implementation TNInboxViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Messages";
    self.tableView.backgroundColor = [UIColor whiteColor];
    self.tableView.rowHeight = 68.0;
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithBarButtonSystemItem:UIBarButtonSystemItemCompose target:self action:@selector(composeTapped)];
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"Settings" style:UIBarButtonItemStylePlain target:self action:@selector(settingsTapped)];

    self.searchBar = [[UISearchBar alloc] initWithFrame:CGRectMake(0, 0, self.view.bounds.size.width, 44.0)];
    self.searchBar.delegate = self;
    self.searchBar.placeholder = @"Search conversations";
    self.tableView.tableHeaderView = self.searchBar;

    self.refresh = [[UIRefreshControl alloc] init];
    [self.refresh addTarget:self action:@selector(refreshTapped) forControlEvents:UIControlEventValueChanged];
    [self.tableView addSubview:self.refresh];

    self.conversations = @[];
    self.filteredConversations = @[];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self loadConversations];
    [self startPolling];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.pollTimer invalidate];
    self.pollTimer = nil;
}

- (void)startPolling {
    [self.pollTimer invalidate];
    self.pollTimer = [NSTimer scheduledTimerWithTimeInterval:45.0
                                                      target:self
                                                    selector:@selector(pollConversations)
                                                    userInfo:nil
                                                     repeats:YES];
}

- (void)pollConversations {
    if (self.isViewLoaded && self.view.window && !self.refresh.isRefreshing) {
        [self loadConversations];
    }
}

- (void)refreshTapped { [self loadConversations]; }

- (void)loadConversations {
    [[TNAPIClient sharedClient] fetchConversationsWithCompletion:^(id object, NSError *error) {
        [self.refresh endRefreshing];
        if (error) {
            UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Couldn't Refresh" message:error.localizedDescription delegate:nil cancelButtonTitle:@"OK" otherButtonTitles:nil];
            [alert show];
            return;
        }
        self.conversations = [object isKindOfClass:[NSArray class]] ? object : @[];
        [self applySearch];
    }];
}

- (void)applySearch {
    NSString *query = [self.searchBar.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!query.length) self.filteredConversations = self.conversations;
    else {
        NSPredicate *predicate = [NSPredicate predicateWithBlock:^BOOL(NSDictionary *item, NSDictionary *bindings) {
            NSString *name = [self stringFrom:item keys:@[@"name", @"contact_name", @"display_name", @"full_name"]] ?: @"";
            NSString *number = [self stringFrom:item keys:@[@"contact_value", @"e164_contact_value", @"number", @"phone_number"]] ?: @"";
            return [name rangeOfString:query options:NSCaseInsensitiveSearch].location != NSNotFound || [number rangeOfString:query options:NSCaseInsensitiveSearch].location != NSNotFound;
        }];
        self.filteredConversations = [self.conversations filteredArrayUsingPredicate:predicate];
    }
    [self.tableView reloadData];
}

- (NSString *)stringFrom:(NSDictionary *)dictionary keys:(NSArray *)keys {
    for (NSString *key in keys) {
        id value = dictionary[key];
        if ([value isKindOfClass:[NSString class]] && [value length]) return value;
        if ([value isKindOfClass:[NSNumber class]]) return [value stringValue];
    }
    return nil;
}

- (NSString *)contactForConversation:(NSDictionary *)item {
    return [self stringFrom:item keys:@[@"contact_value", @"e164_contact_value", @"number", @"phone_number"]];
}

- (NSString *)nameForConversation:(NSDictionary *)item {
    NSString *name = [self stringFrom:item keys:@[@"name", @"contact_name", @"display_name", @"full_name"]];
    return name.length ? name : ([self contactForConversation:item] ?: @"Unknown contact");
}

- (NSString *)previewForConversation:(NSDictionary *)item {
    id last = item[@"last_message"] ?: item[@"latest_message"];
    if ([last isKindOfClass:[NSDictionary class]]) last = last[@"message"] ?: last[@"text"] ?: last[@"content"];
    if (![last isKindOfClass:[NSString class]]) last = [self stringFrom:item keys:@[@"message", @"preview"]];
    return [last isKindOfClass:[NSString class]] ? last : @"No messages yet";
}

- (NSInteger)unreadForConversation:(NSDictionary *)item {
    id value = item[@"unread_count"] ?: item[@"unread"] ?: item[@"num_unread"];
    return [value respondsToSelector:@selector(integerValue)] ? [value integerValue] : 0;
}

- (NSString *)normalizedContact:(NSString *)raw {
    NSString *trimmed = [raw stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!trimmed.length) return nil;
    NSMutableString *digits = [NSMutableString string];
    for (NSUInteger i = 0; i < trimmed.length; i++) {
        unichar c = [trimmed characterAtIndex:i];
        if (c >= '0' && c <= '9') [digits appendFormat:@"%C", c];
        else if ([[NSCharacterSet letterCharacterSet] characterIsMember:c]) return trimmed;
    }
    if (!digits.length) return trimmed;
    if ([trimmed hasPrefix:@"+"]) return [@"+" stringByAppendingString:digits];
    if (digits.length == 10) return [@"+1" stringByAppendingString:digits];
    if (digits.length == 11 && [digits hasPrefix:@"1"]) return [@"+" stringByAppendingString:digits];
    return trimmed;
}

- (void)composeTapped {
    UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"New Message" message:@"Enter a phone number or TextNow contact." delegate:self cancelButtonTitle:@"Cancel" otherButtonTitles:@"Continue", nil];
    alert.alertViewStyle = UIAlertViewStylePlainTextInput;
    UITextField *field = [alert textFieldAtIndex:0];
    field.placeholder = @"Phone number or username";
    field.keyboardType = UIKeyboardTypeDefault;
    [alert show];
}

- (void)settingsTapped {
    TNSettingsViewController *settings = [[TNSettingsViewController alloc] initWithStyle:UITableViewStyleGrouped];
    [self.navigationController pushViewController:settings animated:YES];
}

- (void)alertView:(UIAlertView *)alertView clickedButtonAtIndex:(NSInteger)buttonIndex {
    if (buttonIndex != alertView.cancelButtonIndex) {
        NSString *contact = [self normalizedContact:[alertView textFieldAtIndex:0].text];
        if (contact.length) [self openThreadForContact:contact name:contact];
    }
}

- (void)openThreadForContact:(NSString *)contact name:(NSString *)name {
    TNThreadViewController *thread = [[TNThreadViewController alloc] init];
    thread.contactValue = contact;
    thread.displayName = name;
    [self.navigationController pushViewController:thread animated:YES];
}

#pragma mark - Search

- (void)searchBar:(UISearchBar *)searchBar textDidChange:(NSString *)searchText { [self applySearch]; }
- (void)searchBarSearchButtonClicked:(UISearchBar *)searchBar { [searchBar resignFirstResponder]; }

#pragma mark - Table

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.filteredConversations.count; }

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *identifier = @"TNConversationCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:identifier];
    NSDictionary *item = self.filteredConversations[indexPath.row];
    cell.textLabel.text = [self nameForConversation:item];
    cell.detailTextLabel.text = [self previewForConversation:item];
    cell.detailTextLabel.textColor = [UIColor grayColor];
    cell.detailTextLabel.numberOfLines = 1;
    NSInteger unread = [self unreadForConversation:item];
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    cell.textLabel.font = unread > 0 ? [UIFont boldSystemFontOfSize:16.0] : [UIFont systemFontOfSize:16.0];
    if (unread > 0) cell.detailTextLabel.text = [NSString stringWithFormat:@"%@   •   %ld unread", cell.detailTextLabel.text, (long)unread];
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSDictionary *item = self.filteredConversations[indexPath.row];
    NSString *contact = [self contactForConversation:item];
    if (contact.length) [self openThreadForContact:contact name:[self nameForConversation:item]];
}

@end
