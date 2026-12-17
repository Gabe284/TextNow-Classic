#import "TNThreadViewController.h"
#import "TNAPIClient.h"
#import "TNVoiPViewController.h"
#import "TNTheme.h"

@interface TNThreadViewController () <UITableViewDataSource, UITableViewDelegate, UITextFieldDelegate>
@property (nonatomic, strong) UITableView *tableView;
@property (nonatomic, strong) UIView *inputBar;
@property (nonatomic, strong) UITextField *messageField;
@property (nonatomic, strong) UIButton *sendButton;
@property (nonatomic, strong) UIRefreshControl *refresh;
@property (nonatomic, strong) NSMutableArray *messages;
@property (nonatomic, strong) NSTimer *pollTimer;
@property (nonatomic, assign) CGFloat keyboardHeight;
@property (nonatomic, assign) BOOL loading;
@property (nonatomic, assign) BOOL sending;
@property (nonatomic, assign) BOOL loadingEarlier;
@property (nonatomic, assign) BOOL hasMoreHistory;
@end

@implementation TNThreadViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = self.displayName.length ? self.displayName : self.contactValue;
    self.view.backgroundColor = [TNTheme backgroundColor];
    self.messages = [NSMutableArray array];
    self.hasMoreHistory = YES;

    self.tableView = [[UITableView alloc] initWithFrame:CGRectZero style:UITableViewStylePlain];
    self.tableView.dataSource = self;
    self.tableView.delegate = self;
    self.tableView.separatorStyle = UITableViewCellSeparatorStyleNone;
    self.tableView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:self.tableView];

    self.refresh = [[UIRefreshControl alloc] init];
    [self.refresh addTarget:self action:@selector(loadEarlierMessages) forControlEvents:UIControlEventValueChanged];
    [self.tableView addSubview:self.refresh];

    self.inputBar = [[UIView alloc] initWithFrame:CGRectZero];
    self.inputBar.backgroundColor = [UIColor colorWithWhite:0.96 alpha:1.0];
    self.inputBar.layer.borderColor = [UIColor colorWithWhite:0.85 alpha:1.0].CGColor;
    self.inputBar.layer.borderWidth = 0.5;
    [self.view addSubview:self.inputBar];

    self.messageField = [[UITextField alloc] initWithFrame:CGRectZero];
    self.messageField.borderStyle = UITextBorderStyleRoundedRect;
    self.messageField.placeholder = @"Type a message";
    self.messageField.returnKeyType = UIReturnKeySend;
    self.messageField.delegate = self;
    [self.inputBar addSubview:self.messageField];

    self.sendButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.sendButton setTitle:@"Send" forState:UIControlStateNormal];
    [self.sendButton addTarget:self action:@selector(sendTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.inputBar addSubview:self.sendButton];

    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillShow:) name:UIKeyboardWillShowNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(keyboardWillHide:) name:UIKeyboardWillHideNotification object:nil];
    [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(applicationDidBecomeActive:) name:UIApplicationDidBecomeActiveNotification object:nil];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc] initWithTitle:@"More" style:UIBarButtonItemStylePlain target:self action:@selector(showCallMenu)];
    [self layoutControls];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self loadMessagesBefore:nil];
    [self startPolling];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    [self.pollTimer invalidate];
    self.pollTimer = nil;
    [self.messageField resignFirstResponder];
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    [self.pollTimer invalidate];
}

- (void)layoutControls {
    CGFloat width = self.view.bounds.size.width;
    CGFloat height = self.view.bounds.size.height;
    CGFloat barHeight = 52.0;
    CGFloat bottom = self.keyboardHeight;
    self.inputBar.frame = CGRectMake(0, height - bottom - barHeight, width, barHeight);
    self.messageField.frame = CGRectMake(8, 7, width - 76, 38);
    self.sendButton.frame = CGRectMake(width - 66, 5, 60, 42);
    self.tableView.frame = CGRectMake(0, 0, width, height - bottom - barHeight);
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self layoutControls];
}

- (void)startPolling {
    [self.pollTimer invalidate];
    self.pollTimer = [NSTimer scheduledTimerWithTimeInterval:35.0 target:self selector:@selector(pollMessages) userInfo:nil repeats:YES];
}

- (void)applicationDidBecomeActive:(NSNotification *)notification { [self pollMessages]; }
- (void)pollMessages { if (!self.loading && self.contactValue.length) [self loadMessagesBefore:nil]; }

- (NSString *)stringForDictionary:(NSDictionary *)dictionary keys:(NSArray *)keys {
    for (NSString *key in keys) {
        id value = dictionary[key];
        if ([value isKindOfClass:[NSString class]] && [value length]) return value;
        if ([value isKindOfClass:[NSNumber class]]) return [value stringValue];
    }
    return nil;
}

- (NSDate *)dateForMessage:(NSDictionary *)message {
    id value = message[@"date"] ?: message[@"created_at"] ?: message[@"timestamp"];
    if ([value isKindOfClass:[NSNumber class]]) {
        double timestamp = [value doubleValue];
        if (timestamp > 100000000000.0) timestamp /= 1000.0;
        return [NSDate dateWithTimeIntervalSince1970:timestamp];
    }
    if ([value isKindOfClass:[NSString class]]) {
        NSDateFormatter *formatter = [[NSDateFormatter alloc] init];
        formatter.locale = [[NSLocale alloc] initWithLocaleIdentifier:@"en_US_POSIX"];
        formatter.timeZone = [NSTimeZone timeZoneWithName:@"UTC"];
        for (NSString *format in @[@"yyyy-MM-dd'T'HH:mm:ss.SSSXXXXX", @"yyyy-MM-dd'T'HH:mm:ssXXXXX", @"yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", @"yyyy-MM-dd'T'HH:mm:ss'Z'"]) {
            formatter.dateFormat = format;
            NSDate *date = [formatter dateFromString:value];
            if (date) return date;
        }
    }
    return nil;
}

- (void)loadMessagesBefore:(NSString *)messageID {
    BOOL isHistoryPage = messageID.length > 0;
    if (self.loading || (isHistoryPage && (!self.hasMoreHistory || self.loadingEarlier))) {
        [self.refresh endRefreshing];
        return;
    }

    self.loading = YES;
    if (isHistoryPage) self.loadingEarlier = YES;

    // Preserve the first visible message while older rows are inserted above it.
    CGFloat previousContentHeight = self.tableView.contentSize.height;
    CGFloat previousOffset = self.tableView.contentOffset.y;

    [[TNAPIClient sharedClient] fetchMessagesForContact:self.contactValue beforeMessageId:messageID completion:^(id object, NSError *error) {
        self.loading = NO;
        if (isHistoryPage) self.loadingEarlier = NO;
        [self.refresh endRefreshing];

        if (error) {
            if (self.messages.count == 0 || isHistoryPage) {
                UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Couldn't Load Messages" message:error.localizedDescription delegate:nil cancelButtonTitle:@"OK" otherButtonTitles:nil];
                [alert show];
            }
            return;
        }
        if (![object isKindOfClass:[NSArray class]]) return;

        NSArray *page = (NSArray *)object;
        if (isHistoryPage && page.count == 0) self.hasMoreHistory = NO;
        if (isHistoryPage && page.count < 30) self.hasMoreHistory = NO;
        if (!isHistoryPage && page.count < 30 && self.messages.count == 0) self.hasMoreHistory = NO;

        // Merge by server message ID. For older API responses without an ID,
        // use a stable content/date/direction key instead of silently dropping
        // those rows when at least one message in the page has an ID.
        NSMutableDictionary *mergedByKey = [NSMutableDictionary dictionary];
        NSMutableArray *unkeyedMessages = [NSMutableArray array];
        for (NSDictionary *message in self.messages) {
            if (![message isKindOfClass:[NSDictionary class]]) continue;
            NSString *identifier = [self stringForDictionary:message keys:@[@"id", @"message_id"]];
            NSString *key = identifier.length ? [@"id:" stringByAppendingString:identifier] : [self fallbackKeyForMessage:message];
            if (key.length) mergedByKey[key] = message;
            else [unkeyedMessages addObject:message];
        }
        for (NSDictionary *message in page) {
            if (![message isKindOfClass:[NSDictionary class]]) continue;
            NSString *identifier = [self stringForDictionary:message keys:@[@"id", @"message_id"]];
            NSString *key = identifier.length ? [@"id:" stringByAppendingString:identifier] : [self fallbackKeyForMessage:message];
            if (key.length) mergedByKey[key] = message;
            else [unkeyedMessages addObject:message];
        }

        NSMutableArray *merged = [NSMutableArray arrayWithArray:[mergedByKey allValues]];
        [merged addObjectsFromArray:unkeyedMessages];
        [merged sortUsingComparator:^NSComparisonResult(NSDictionary *a, NSDictionary *b) {
            NSDate *da = [self dateForMessage:a], *db = [self dateForMessage:b];
            if (!da && !db) return NSOrderedSame;
            if (!da) return NSOrderedAscending;
            if (!db) return NSOrderedDescending;
            return [da compare:db];
        }];
        [self.messages removeAllObjects];
        [self.messages addObjectsFromArray:merged];

        [self.tableView reloadData];
        [self.tableView layoutIfNeeded];
        if (isHistoryPage) {
            CGFloat heightAdded = self.tableView.contentSize.height - previousContentHeight;
            self.tableView.contentOffset = CGPointMake(0.0, MAX(0.0, previousOffset + heightAdded));
        } else {
            [self scrollToBottom:NO];
        }
        [self markReadIfNeeded];
    }];
}

- (NSString *)fallbackKeyForMessage:(NSDictionary *)message {
    NSString *body = [self stringForDictionary:message keys:@[@"message", @"text", @"content"]] ?: @"";
    NSString *date = [self stringForDictionary:message keys:@[@"date", @"created_at", @"timestamp"]] ?: @"";
    NSString *direction = [self stringForDictionary:message keys:@[@"message_direction", @"direction"]] ?: @"";
    NSString *contact = [self stringForDictionary:message keys:@[@"contact_value", @"e164_contact_value", @"number"]] ?: self.contactValue ?: @"";
    if (!body.length && !date.length) return nil;
    return [NSString stringWithFormat:@"fallback:%@|%@|%@|%@", contact, date, direction, body];
}

- (void)markReadIfNeeded {
    NSDictionary *latest = self.messages.lastObject;
    NSString *identifier = [self stringForDictionary:latest keys:@[@"id", @"message_id"]];
    if (identifier.length) {
        [[TNAPIClient sharedClient] markConversationRead:self.contactValue latestMessageID:identifier completion:^(id object, NSError *error) {}];
    }
}

- (void)scrollToBottom:(BOOL)animated {
    if (self.messages.count == 0) return;
    dispatch_async(dispatch_get_main_queue(), ^{
        NSInteger row = (NSInteger)self.messages.count - 1;
        [self.tableView scrollToRowAtIndexPath:[NSIndexPath indexPathForRow:row inSection:0] atScrollPosition:UITableViewScrollPositionBottom animated:animated];
    });
}

- (void)sendTapped {
    if (self.sending) return;
    NSString *text = [self.messageField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (!text.length) return;
    self.sending = YES;
    self.sendButton.enabled = NO;
    [[TNAPIClient sharedClient] sendMessage:text toContact:self.contactValue completion:^(id object, NSError *error) {
        self.sending = NO;
        self.sendButton.enabled = YES;
        if (error) {
            UIAlertView *alert = [[UIAlertView alloc] initWithTitle:@"Message Not Sent" message:error.localizedDescription delegate:nil cancelButtonTitle:@"OK" otherButtonTitles:nil];
            [alert show];
            return;
        }
        self.messageField.text = @"";
        [self loadMessagesBefore:nil];
    }];
}

- (void)showCallMenu {
    UIAlertController *menu = [UIAlertController alertControllerWithTitle:self.displayName ?: self.contactValue message:nil preferredStyle:UIAlertControllerStyleActionSheet];
    [menu addAction:[UIAlertAction actionWithTitle:@"TextNow Voice Call" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) { [self callTapped]; }]];

    NSUserDefaults *preferences = [NSUserDefaults standardUserDefaults];
    if ([preferences boolForKey:@"TNIntegratePhoneApp"]) {
        [menu addAction:[UIAlertAction actionWithTitle:@"Call with Phone.app (carrier)" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            NSString *number = [self.contactValue stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
            NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"tel://%@", number ?: @""]];
            if (url && [[UIApplication sharedApplication] canOpenURL:url]) [[UIApplication sharedApplication] openURL:url];
        }]];
    }
    if ([preferences boolForKey:@"TNIntegrateMessagesApp"]) {
        [menu addAction:[UIAlertAction actionWithTitle:@"Compose in Messages.app (SMS)" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action) {
            NSString *number = [self.contactValue stringByAddingPercentEscapesUsingEncoding:NSUTF8StringEncoding];
            NSURL *url = [NSURL URLWithString:[NSString stringWithFormat:@"sms:%@", number ?: @""]];
            if (url && [[UIApplication sharedApplication] canOpenURL:url]) [[UIApplication sharedApplication] openURL:url];
        }]];
    }
    [menu addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    menu.popoverPresentationController.barButtonItem = self.navigationItem.rightBarButtonItem;
    [self presentViewController:menu animated:YES completion:nil];
}

- (void)callTapped {
    TNVoIPViewController *controller = [[TNVoIPViewController alloc] init];
    controller.contactValue = self.contactValue;
    controller.displayName = self.displayName;
    [self.navigationController pushViewController:controller animated:YES];
}

- (void)keyboardWillShow:(NSNotification *)notification {
    CGRect frame = [notification.userInfo[UIKeyboardFrameEndUserInfoKey] CGRectValue];
    frame = [self.view convertRect:frame fromView:nil];
    self.keyboardHeight = MAX(0.0, CGRectGetMaxY(self.view.bounds) - CGRectGetMinY(frame));
    [UIView animateWithDuration:[notification.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue] animations:^{ [self layoutControls]; }];
}

- (void)keyboardWillHide:(NSNotification *)notification {
    self.keyboardHeight = 0.0;
    [UIView animateWithDuration:[notification.userInfo[UIKeyboardAnimationDurationUserInfoKey] doubleValue] animations:^{ [self layoutControls]; }];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField { [self sendTapped]; return YES; }

#pragma mark - UITableView

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return self.messages.count; }

- (NSString *)displayTextForMessage:(NSDictionary *)message {
    NSInteger type = [[message objectForKey:@"message_type"] integerValue];
    if (type == 2) return @"[Photo]";
    if (type == 4) return @"[Video]";
    NSString *text = [self stringForDictionary:message keys:@[@"message", @"text", @"content"]];
    return text.length ? text : @"[Message]";
}

- (CGFloat)tableView:(UITableView *)tableView heightForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSDictionary *message = self.messages[indexPath.row];
    NSString *text = [self displayTextForMessage:message];
    CGSize size = [text boundingRectWithSize:CGSizeMake(tableView.bounds.size.width - 42.0, CGFLOAT_MAX)
                                     options:NSStringDrawingUsesLineFragmentOrigin
                                  attributes:@{NSFontAttributeName: [UIFont systemFontOfSize:15.0]}
                                     context:nil].size;
    return MAX(54.0, size.height + 32.0);
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString *identifier = @"TNMessageRow";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:identifier];
    if (!cell) cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:identifier];
    NSDictionary *message = self.messages[indexPath.row];
    NSInteger direction = [[message objectForKey:@"message_direction"] integerValue];
    cell.textLabel.text = [self displayTextForMessage:message];
    cell.textLabel.numberOfLines = 0;
    cell.textLabel.font = [UIFont systemFontOfSize:15.0];
    cell.textLabel.textAlignment = direction == 2 ? NSTextAlignmentRight : NSTextAlignmentLeft;
    cell.textLabel.textColor = [TNTheme primaryTextColor];
    id date = message[@"date"] ?: message[@"created_at"];
    cell.detailTextLabel.text = [date isKindOfClass:[NSString class]] ? date : @"";
    cell.detailTextLabel.textAlignment = direction == 2 ? NSTextAlignmentRight : NSTextAlignmentLeft;
    cell.detailTextLabel.font = [UIFont systemFontOfSize:10.0];
    cell.detailTextLabel.textColor = [TNTheme secondaryTextColor];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    return cell;
}

@end
