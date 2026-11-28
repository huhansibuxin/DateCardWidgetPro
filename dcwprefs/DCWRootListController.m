//
//  DCWRootListController.m
//  DateCardWidgetPro 设置页（自包含：不依赖 tweak 的 DCWData，避免跨 target 链接）
//  配置写 /var/mobile/Media/DateCardWidget/settings.json，并发 Darwin 通知让 SpringBoard 刷新卡片
//

#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <UIKit/UIKit.h>
#import <notify.h>

static NSString * const kDCWNotify = @"com.huhansibuxin.datecardwidgetpro/settingsChanged";
static NSString * const kDCWPath = @"/var/mobile/Media/DateCardWidget/settings.json";

@interface DCWRootListController : PSListController
@property (nonatomic, strong) NSMutableDictionary *cfg;
@end

@implementation DCWRootListController

- (instancetype)init {
    if ((self = [super init])) {
        NSString *dir = [kDCWPath stringByDeletingLastPathComponent];
        [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
        NSData *data = [NSData dataWithContentsOfFile:kDCWPath];
        NSDictionary *d = data ? [NSJSONSerialization JSONObjectWithData:data options:0 error:nil] : nil;
        self.cfg = [d mutableCopy] ?: [NSMutableDictionary dictionary];
        if (!self.cfg[@"showSolarDate"]) self.cfg[@"showSolarDate"] = @YES;
        if (!self.cfg[@"showLunar"]) self.cfg[@"showLunar"] = @YES;
        if (!self.cfg[@"showWeekday"]) self.cfg[@"showWeekday"] = @YES;
        if (!self.cfg[@"showUptime"]) self.cfg[@"showUptime"] = @YES;
        if (!self.cfg[@"holidayCount"]) self.cfg[@"holidayCount"] = @2;
        if (!self.cfg[@"customHolidays"]) self.cfg[@"customHolidays"] = @[];
    }
    return self;
}

- (NSArray *)specifiers {
    NSArray *s = [super specifiers];
    if (s.count == 0) {
        s = [self loadSpecifiersFromPlistName:@"Root" target:self bundle:[NSBundle bundleForClass:[self class]]];
        if (s.count) [self setValue:s forKey:@"specifiers"];
    }
    return s;
}

- (void)commit {
    self.cfg[@"savedAt"] = @([[NSDate date] timeIntervalSince1970]);
    [[NSJSONSerialization dataWithJSONObject:self.cfg options:0 error:nil] writeToFile:kDCWPath atomically:YES];
    notify_post([kDCWNotify UTF8String]);
}

#pragma mark - 开关

- (id)readSetting:(PSSpecifier *)spec {
    NSString *key = [spec propertyForKey:@"key"];
    return @([self.cfg[key] boolValue]);
}

- (void)writeSetting:(id)value forSpecifier:(PSSpecifier *)spec {
    NSString *key = [spec propertyForKey:@"key"];
    self.cfg[key] = @([value boolValue]);
    [self commit];
}

#pragma mark - 节日数量

- (id)readHolidayCount:(PSSpecifier *)spec {
    NSInteger n = [self.cfg[@"holidayCount"] integerValue];
    return @(MAX(0, MIN(3, n)));
}

- (void)setHolidayCount:(id)value forSpecifier:(PSSpecifier *)spec {
    NSInteger n = [value integerValue];
    // PSSegmentCell 的 value 是段索引 0..3，正好对应 关/1/2/3
    self.cfg[@"holidayCount"] = @(MAX(0, MIN(3, n)));
    [self commit];
}

#pragma mark - 自定义节日

- (void)addCustomHoliday:(PSSpecifier *)spec {
    __weak DCWRootListController *weakSelf = self;
    UIAlertController *ac = [UIAlertController alertControllerWithTitle:@"添加节日"
                                                                message:@"生日/纪念日，留空年份=每年重复"
                                                         preferredStyle:UIAlertControllerStyleAlert];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"名称，如生日"; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"月 1-12"; tf.keyboardType = UIKeyboardTypeNumberPad; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"日 1-31"; tf.keyboardType = UIKeyboardTypeNumberPad; }];
    [ac addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"年份(可空)"; tf.keyboardType = UIKeyboardTypeNumberPad; }];
    UIAlertAction *ok = [UIAlertAction actionWithTitle:@"添加" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a) {
        DCWRootListController *self = weakSelf; if (!self) return;
        NSString *name = ac.textFields[0].text;
        NSInteger month = [ac.textFields[1].text integerValue];
        NSInteger day = [ac.textFields[2].text integerValue];
        NSString *yearStr = ac.textFields[3].text;
        if (name.length == 0 || month < 1 || month > 12 || day < 1 || day > 31) return;
        NSMutableDictionary *h = [NSMutableDictionary dictionary];
        h[@"name"] = name; h[@"month"] = @(month); h[@"day"] = @(day);
        if (yearStr.length > 0) h[@"year"] = @([yearStr integerValue]);
        NSMutableArray *arr = [self.cfg[@"customHolidays"] mutableCopy] ?: [NSMutableArray array];
        [arr addObject:h];
        self.cfg[@"customHolidays"] = arr;
        [self commit];
    }];
    [ac addAction:ok];
    [ac addAction:[UIAlertAction actionWithTitle:@"取消" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:ac animated:YES completion:nil];
}

- (void)clearCustomHolidays:(PSSpecifier *)spec {
    self.cfg[@"customHolidays"] = @[];
    [self commit];
}

@end
