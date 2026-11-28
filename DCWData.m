//
//  DCWData.m
//  DateCardWidgetPro
//  数据层 ObjC 实现（移植自 DateCardWidget/Shared 的 Swift 版）
//

#import "DCWData.h"
#import <sys/sysctl.h>

static NSString * const kDCWPrefsDomain = @"com.huhansibuxin.datecardwidgetpro";
static NSString * const kDCWMediaSettings = @"/var/mobile/Media/DateCardWidget/settings.json";

#pragma mark - DCWCustomHoliday

@implementation DCWCustomHoliday
+ (BOOL)supportsSecureCoding { return YES; }
- (instancetype)init {
    if ((self = [super init])) { _name = @""; _month = 1; _day = 1; }
    return self;
}
- (void)encodeWithCoder:(NSCoder *)c {
    [c encodeObject:self.name forKey:@"name"];
    [c encodeInteger:self.month forKey:@"month"];
    [c encodeInteger:self.day forKey:@"day"];
    [c encodeObject:self.year forKey:@"year"];
}
- (instancetype)initWithCoder:(NSCoder *)c {
    if ((self = [super init])) {
        _name = [c decodeObjectOfClass:[NSString class] forKey:@"name"] ?: @"";
        _month = [c decodeIntegerForKey:@"month"]; if (_month <= 0) _month = 1;
        _day = [c decodeIntegerForKey:@"day"]; if (_day <= 0) _day = 1;
        _year = [c decodeObjectOfClass:[NSNumber class] forKey:@"year"];
    }
    return self;
}
@end

#pragma mark - DCWSettings

@implementation DCWSettings
+ (BOOL)supportsSecureCoding { return YES; }

+ (instancetype)defaults {
    DCWSettings *s = [[DCWSettings alloc] init];
    s.showSolarDate = YES; s.showLunar = YES; s.showUptime = YES; s.showWeekday = YES;
    s.holidayCount = 2;
    s.builtinEnabled = [DCBuiltinHoliday defaultEnabledIDs];
    s.customHolidays = @[];
    return s;
}

// 从 JSON 读（系统设置页写 kDCWMediaSettings），兼容旧 plist 域
+ (instancetype)load {
    NSData *data = nil;

    // 通道 1：Media JSON（系统设置页写这里）
    NSString *dir = [kDCWMediaSettings stringByDeletingLastPathComponent];
    [[NSFileManager defaultManager] createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:nil];
    data = [NSData dataWithContentsOfFile:kDCWMediaSettings];

    // 通道 2：系统偏好域里的 NSData（兼容）
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:
        [NSString stringWithFormat:@"/var/mobile/Library/Preferences/%@.plist", kDCWPrefsDomain]];
    if (!data && prefs[@"settingsData"]) data = prefs[@"settingsData"];

    if (!data) return [self defaults];

    NSError *err = nil;
    NSDictionary *dict = [NSJSONSerialization JSONObjectWithData:data options:0 error:&err];
    if (err || ![dict isKindOfClass:[NSDictionary class]]) return [self defaults];

    DCWSettings *s = [[DCWSettings alloc] init];
    s.showSolarDate = dict[@"showSolarDate"] ? [dict[@"showSolarDate"] boolValue] : YES;
    s.showLunar = dict[@"showLunar"] ? [dict[@"showLunar"] boolValue] : YES;
    s.showUptime = dict[@"showUptime"] ? [dict[@"showUptime"] boolValue] : YES;
    s.showWeekday = dict[@"showWeekday"] ? [dict[@"showWeekday"] boolValue] : YES;
    s.holidayCount = dict[@"holidayCount"] ? [dict[@"holidayCount"] integerValue] : 2;
    s.builtinEnabled = dict[@"builtinEnabled"] ?: [DCBuiltinHoliday defaultEnabledIDs];
    s.savedAt = dict[@"savedAt"] ? [dict[@"savedAt"] doubleValue] : 0;

    NSMutableArray *customs = [NSMutableArray array];
    for (NSDictionary *cd in (dict[@"customHolidays"] ?: @[])) {
        DCWCustomHoliday *h = [[DCWCustomHoliday alloc] init];
        h.name = cd[@"name"] ?: @"";
        h.month = cd[@"month"] ? [cd[@"month"] integerValue] : 1;
        h.day = cd[@"day"] ? [cd[@"day"] integerValue] : 1;
        h.year = cd[@"year"];
        [customs addObject:h];
    }
    s.customHolidays = customs;
    return s;
}

- (void)save {
    self.savedAt = [[NSDate date] timeIntervalSince1970];
    NSMutableArray *customs = [NSMutableArray array];
    for (DCWCustomHoliday *h in self.customHolidays) {
        NSMutableDictionary *d = [NSMutableDictionary dictionary];
        d[@"name"] = h.name ?: @"";
        d[@"month"] = @(h.month);
        d[@"day"] = @(h.day);
        if (h.year) d[@"year"] = h.year;
        [customs addObject:d];
    }
    NSDictionary *dict = @{
        @"showSolarDate": @(self.showSolarDate),
        @"showLunar": @(self.showLunar),
        @"showUptime": @(self.showUptime),
        @"showWeekday": @(self.showWeekday),
        @"holidayCount": @(self.holidayCount),
        @"builtinEnabled": self.builtinEnabled ?: @[],
        @"customHolidays": customs,
        @"savedAt": @(self.savedAt)
    };
    NSData *data = [NSJSONSerialization dataWithJSONObject:dict options:0 error:nil];
    [data writeToFile:kDCWMediaSettings atomically:YES];
}

- (void)encodeWithCoder:(NSCoder *)c {
    [c encodeBool:self.showSolarDate forKey:@"showSolarDate"];
    [c encodeBool:self.showLunar forKey:@"showLunar"];
    [c encodeBool:self.showUptime forKey:@"showUptime"];
    [c encodeBool:self.showWeekday forKey:@"showWeekday"];
    [c encodeInteger:self.holidayCount forKey:@"holidayCount"];
    [c encodeObject:self.builtinEnabled forKey:@"builtinEnabled"];
    [c encodeObject:self.customHolidays forKey:@"customHolidays"];
    [c encodeDouble:self.savedAt forKey:@"savedAt"];
}
- (instancetype)initWithCoder:(NSCoder *)c {
    if ((self = [super init])) {
        _showSolarDate = [c decodeBoolForKey:@"showSolarDate"];
        _showLunar = [c decodeBoolForKey:@"showLunar"];
        _showUptime = [c decodeBoolForKey:@"showUptime"];
        _showWeekday = [c decodeBoolForKey:@"showWeekday"];
        _holidayCount = [c decodeIntegerForKey:@"holidayCount"];
        _builtinEnabled = [c decodeObjectOfClasses:[NSSet setWithObjects:[NSArray class], [NSString class], nil] forKey:@"builtinEnabled"];
        _customHolidays = [c decodeObjectOfClasses:[NSSet setWithObjects:[NSArray class], [DCWCustomHoliday class], nil] forKey:@"customHolidays"];
        _savedAt = [c decodeDoubleForKey:@"savedAt"];
    }
    return self;
}
@end

#pragma mark - 农历

@implementation DCLunarDate
- (NSString *)compact {
    return [NSString stringWithFormat:@"%@%@", self.monthName, self.dayName];
}
@end

@implementation DCLunarCalendar

// 1900-2100 农历数据表（与 Swift 版一致）
static int dcLunarInfo[] = {
    0x04bd8, 0x04ae0, 0x0a570, 0x054d5, 0x0d260, 0x0d950, 0x16554, 0x056a0, 0x09ad0, 0x055d2,
    0x04ae0, 0x0a5b6, 0x0a4d0, 0x0d250, 0x1d255, 0x0b540, 0x0d6a0, 0x0ada2, 0x095b0, 0x14977,
    0x04970, 0x0a4b0, 0x0b4b5, 0x06a50, 0x06d40, 0x1ab54, 0x02b60, 0x09570, 0x052f2, 0x04970,
    0x06566, 0x0d4a0, 0x0ea50, 0x06e95, 0x05ad0, 0x02b60, 0x186e3, 0x092e0, 0x1c8d7, 0x0c950,
    0x0d4a0, 0x1d8a6, 0x0b550, 0x056a0, 0x1a5b4, 0x025d0, 0x092d0, 0x0d2b2, 0x0a950, 0x0b557,
    0x06ca0, 0x0b550, 0x15355, 0x04da0, 0x0a5b0, 0x14573, 0x052b0, 0x0a9a8, 0x0e950, 0x06aa0,
    0x0aea6, 0x0ab50, 0x04b60, 0x0aae4, 0x0a570, 0x05260, 0x0f263, 0x0d950, 0x05b57, 0x056a0,
    0x096d0, 0x04dd5, 0x04ad0, 0x0a4d0, 0x0d4d4, 0x0d250, 0x0d558, 0x0b540, 0x0b5a0, 0x195a6,
    0x095b0, 0x049b0, 0x0a974, 0x0a4b0, 0x0b27a, 0x06a50, 0x06d40, 0x0af46, 0x0ab60, 0x09570,
    0x04af5, 0x04970, 0x064b0, 0x074a3, 0x0ea50, 0x06b58, 0x055c0, 0x0ab60, 0x096d5, 0x092e0,
    0x0c960, 0x0d954, 0x0d4a0, 0x0da50, 0x07552, 0x056a0, 0x0abb7, 0x025d0, 0x092d0, 0x0cab5,
    0x0a950, 0x0b4a0, 0x0baa4, 0x0ad50, 0x055d9, 0x04ba0, 0x0a5b0, 0x15176, 0x052b0, 0x0a930,
    0x07954, 0x06aa0, 0x0ad50, 0x05b52, 0x04b60, 0x0a6e6, 0x0a4e0, 0x0d260, 0x0ea65, 0x0d530,
    0x05aa0, 0x076a3, 0x096d0, 0x04afb, 0x04ad0, 0x0a4d0, 0x1d0b6, 0x0d250, 0x0d520, 0x0dd45,
    0x0b5a0, 0x056d0, 0x055b2, 0x049b0, 0x0a577, 0x0a4b0, 0x0aa50, 0x1b255, 0x06d20, 0x0ada0,
    0x14b63, 0x09370, 0x049f8, 0x04970, 0x064b0, 0x168a6, 0x0ea50, 0x06b20, 0x1a6c4, 0x0aae0,
    0x0a2e0, 0x0d2e3, 0x0c960, 0x0d557, 0x0d4a0, 0x0da50, 0x05d55, 0x056a0, 0x0a6d0, 0x055d4,
    0x052d0, 0x0a9b8, 0x0a950, 0x0b4a0, 0x0b6a6, 0x0ad50, 0x055a0, 0x0aba4, 0x0a5b0, 0x052b0,
    0x0b273, 0x06930, 0x07337, 0x06aa0, 0x0ad50, 0x14b55, 0x04b60, 0x0a570, 0x054e4, 0x0d160,
    0x0e968, 0x0d520, 0x0daa0, 0x16aa6, 0x056d0, 0x04ae0, 0x0a9d4, 0x0a2d0, 0x0d150, 0x0f252,
    0x0d520
};

static int dcInfo(int year) {
    if (year < 1900 || year > 2100) return 0;
    return dcLunarInfo[year - 1900];
}
static int dcLeapMonth(int year) { return dcInfo(year) & 0xf; }
static int dcLeapDays(int year) { return (dcInfo(year) & 0x10000) ? 30 : 29; }
static int dcMonthDays(int year, int month) { return (dcInfo(year) & (0x10000 >> month)) ? 30 : 29; }
static int dcYearDays(int year) {
    int sum = 348;
    int i = dcInfo(year);
    for (int m = 1; m <= 12; m++) if (i & (0x10000 >> m)) sum += 1;
    return sum + (dcLeapMonth(year) > 0 ? dcLeapDays(year) : 0);
}

static NSString *dcMonthNames[12] = {@"正月",@"二月",@"三月",@"四月",@"五月",@"六月",@"七月",@"八月",@"九月",@"十月",@"冬月",@"腊月"};
static NSString *dcNum[11] = {@"零",@"一",@"二",@"三",@"四",@"五",@"六",@"七",@"八",@"九",@"十"};
static NSString *dcGan[10] = {@"甲",@"乙",@"丙",@"丁",@"戊",@"己",@"庚",@"辛",@"壬",@"癸"};
static NSString *dcZhi[12] = {@"子",@"丑",@"寅",@"卯",@"辰",@"巳",@"午",@"未",@"申",@"酉",@"戌",@"亥"};

static NSString *dcDayName(int day) {
    if (day <= 0 || day > 30) return @"";
    if (day == 1) return @"初一";
    if (day == 10) return @"初十";
    if (day >= 11 && day < 20) return [NSString stringWithFormat:@"十%@", dcNum[day-10]];
    if (day == 20) return @"二十";
    if (day >= 21 && day < 30) return [NSString stringWithFormat:@"廿%@", dcNum[day-20]];
    if (day == 30) return @"三十";
    return [NSString stringWithFormat:@"初%@", dcNum[day]];
}

static NSCalendar *dcCalendar(void) {
    NSCalendar *cal = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
    cal.timeZone = [NSTimeZone timeZoneWithName:@"Asia/Shanghai"];
    cal.locale = [NSLocale localeWithLocaleIdentifier:@"zh_CN"];
    return cal;
}

+ (DCLunarDate *)convert:(NSDate *)date {
    NSCalendar *cal = dcCalendar();
    NSDateComponents *comps = [cal components:(NSCalendarUnitYear|NSCalendarUnitMonth|NSCalendarUnitDay) fromDate:date];

    // 基准日 1900-01-31 = 农历正月初一
    NSDateComponents *baseComps = [[NSDateComponents alloc] init];
    baseComps.year = 1900; baseComps.month = 1; baseComps.day = 31;
    NSDate *base = [cal dateFromComponents:baseComps];
    NSDateComponents *targetComps = [[NSDateComponents alloc] init];
    targetComps.year = comps.year; targetComps.month = comps.month; targetComps.day = comps.day;
    NSDate *target = [cal dateFromComponents:targetComps];
    NSInteger offset = [[cal components:NSCalendarUnitDay fromDate:base toDate:target options:0] day];
    if (offset < 0) return nil;

    int ly = 1900;
    while (ly <= 2100) {
        int yd = dcYearDays(ly);
        if (offset < yd) break;
        offset -= yd; ly++;
    }
    if (ly > 2100) return nil;

    int leap = dcLeapMonth(ly);
    BOOL isLeap = NO;
    int lm = 1;
    while (lm <= 12) {
        int md = dcMonthDays(ly, lm);
        if (offset < md) break;
        offset -= md;
        if (leap > 0 && lm == leap) {
            int ld = dcLeapDays(ly);
            if (offset < ld) { isLeap = YES; break; }
            offset -= ld;
        }
        lm++;
    }
    if (lm > 12) return nil;

    DCLunarDate *r = [[DCLunarDate alloc] init];
    r.year = ly; r.month = lm; r.day = (int)offset + 1; r.isLeap = isLeap;
    r.yearGanzhi = [NSString stringWithFormat:@"%@%@", dcGan[(ly-4)%10], dcZhi[(ly-4)%12]];
    NSString *mn = dcMonthNames[MAX(0, MIN(11, lm-1))];
    r.monthName = isLeap ? [@"闰" stringByAppendingString:mn] : mn;
    r.dayName = dcDayName((int)offset + 1);
    return r;
}

+ (NSDate *)solarDateForLunarYear:(NSInteger)year month:(NSInteger)month day:(NSInteger)day {
    NSCalendar *cal = dcCalendar();
    NSDateComponents *baseComps = [[NSDateComponents alloc] init];
    baseComps.year = 1900; baseComps.month = 1; baseComps.day = 31;
    NSDate *base = [cal dateFromComponents:baseComps];

    NSInteger offset = 0;
    for (int y = 1900; y < year; y++) offset += dcYearDays(y);
    int leap = dcLeapMonth((int)year);
    for (int m = 1; m < month; m++) {
        offset += dcMonthDays((int)year, m);
        if (leap > 0 && m == leap) offset += dcLeapDays((int)year);
    }
    offset += day - 1;
    NSDateComponents *add = [[NSDateComponents alloc] init];
    add.day = offset;
    return [cal dateByAddingComponents:add toDate:base options:0];
}

@end

#pragma mark - 内置节日表

@implementation DCBuiltinHoliday
+ (NSArray<DCBuiltinHoliday *> *)all {
    static NSArray *arr = nil;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSArray *defs = @[
            @[@"yuandan", @"元旦", @1, @1, @NO],
            @[@"chunjie", @"春节", @1, @1, @YES],
            @[@"yuanxiao", @"元宵", @1, @15, @YES],
            @[@"qingming", @"清明", @4, @5, @NO],
            @[@"laodong", @"劳动节", @5, @1, @NO],
            @[@"duanwu", @"端午", @5, @5, @YES],
            @[@"qixi", @"七夕", @7, @7, @YES],
            @[@"zhongqiu", @"中秋", @8, @15, @YES],
            @[@"chongyang", @"重阳", @9, @9, @YES],
            @[@"guoqing", @"国庆", @10, @1, @NO],
            @[@"shengdan", @"圣诞", @12, @25, @NO]
        ];
        NSMutableArray *out = [NSMutableArray array];
        for (NSArray *d in defs) {
            DCBuiltinHoliday *h = [[DCBuiltinHoliday alloc] init];
            h.hid = d[0]; h.name = d[1]; h.month = [d[2] integerValue]; h.day = [d[3] integerValue]; h.isLunar = [d[4] boolValue];
            [out addObject:h];
        }
        arr = [out copy];
    });
    return arr;
}
+ (NSArray<NSString *> *)defaultEnabledIDs {
    return @[@"yuandan", @"chunjie", @"qingming", @"laodong", @"duanwu", @"zhongqiu", @"guoqing"];
}
+ (DCBuiltinHoliday *)byID:(NSString *)hid {
    for (DCBuiltinHoliday *h in [self all]) if ([h.hid isEqualToString:hid]) return h;
    return nil;
}
@end

#pragma mark - 节日引擎

@implementation DCHolidayOccurrence
@end

@implementation DCHolidayEngine

+ (NSArray<DCHolidayOccurrence *> *)upcomingWithSettings:(DCWSettings *)settings {
    NSInteger maxCount = MIN(3, MAX(0, settings.holidayCount));
    if (maxCount <= 0) return @[];

    NSCalendar *cal = dcCalendar();
    NSDate *now = [NSDate date];
    NSDate *todayStart = [cal startOfDayForDate:now];
    NSInteger yearNow = [cal component:NSCalendarUnitYear fromDate:now];
    NSMutableArray *results = [NSMutableArray array];

    // 内置节日
    for (NSString *hid in settings.builtinEnabled) {
        DCBuiltinHoliday *h = [DCBuiltinHoliday byID:hid];
        if (!h) continue;
        NSDate *target = nil;
        for (int y = (int)yearNow; y <= yearNow + 1; y++) {
            NSDate *candidate = nil;
            if (h.isLunar) {
                candidate = [DCLunarCalendar solarDateForLunarYear:y month:h.month day:h.day];
            } else {
                NSDateComponents *c = [[NSDateComponents alloc] init];
                c.year = y; c.month = h.month; c.day = h.day; c.hour = 0; c.minute = 0; c.second = 0;
                candidate = [cal dateFromComponents:c];
            }
            if ([candidate compare:todayStart] != NSOrderedAscending) { target = candidate; break; }
        }
        if (!target) continue;
        NSInteger days = [[cal components:NSCalendarUnitDay fromDate:todayStart toDate:[cal startOfDayForDate:target] options:0] day];
        DCHolidayOccurrence *o = [[DCHolidayOccurrence alloc] init];
        o.name = h.name; o.daysLeft = days; o.isCustom = NO;
        [results addObject:o];
    }

    // 自定义节日
    for (DCWCustomHoliday *h in settings.customHolidays) {
        if (h.name.length == 0) continue;
        NSDate *target = nil;
        if (h.year) {
            NSDateComponents *c = [[NSDateComponents alloc] init];
            c.year = [h.year integerValue]; c.month = h.month; c.day = h.day; c.hour = 0; c.minute = 0; c.second = 0;
            NSDate *d = [cal dateFromComponents:c];
            if ([d compare:todayStart] != NSOrderedAscending) target = d;
        } else {
            for (int y = (int)yearNow; y <= yearNow + 1; y++) {
                NSDateComponents *c = [[NSDateComponents alloc] init];
                c.year = y; c.month = h.month; c.day = h.day; c.hour = 0; c.minute = 0; c.second = 0;
                NSDate *d = [cal dateFromComponents:c];
                if ([d compare:todayStart] != NSOrderedAscending) { target = d; break; }
            }
        }
        if (!target) continue;
        NSInteger days = [[cal components:NSCalendarUnitDay fromDate:todayStart toDate:[cal startOfDayForDate:target] options:0] day];
        DCHolidayOccurrence *o = [[DCHolidayOccurrence alloc] init];
        o.name = h.name; o.daysLeft = days; o.isCustom = YES;
        [results addObject:o];
    }

    [results sortUsingComparator:^NSComparisonResult(DCHolidayOccurrence *a, DCHolidayOccurrence *b) {
        if (a.daysLeft != b.daysLeft) return a.daysLeft < b.daysLeft ? NSOrderedAscending : NSOrderedDescending;
        return [a.name compare:b.name];
    }];
    if (results.count > maxCount) return [results subarrayWithRange:NSMakeRange(0, maxCount)];
    return results;
}

@end

#pragma mark - 开机时长

@implementation DCBootTime
+ (NSDate *)bootDate {
    struct timeval boottime;
    int mib[2] = {CTL_KERN, KERN_BOOTTIME};
    size_t size = sizeof(boottime);
    if (sysctl(mib, 2, &boottime, &size, NULL, 0) == -1) return nil;
    return [NSDate dateWithTimeIntervalSince1970:boottime.tv_sec];
}
+ (NSString *)uptimeString {
    NSDate *boot = [self bootDate];
    if (!boot) return @"--";
    NSTimeInterval up = [[NSDate date] timeIntervalSinceDate:boot];
    if (up < 0) up = 0;
    int days = (int)(up / 86400);
    int hours = (int)(((int)up % 86400) / 3600);
    int mins = (int)(((int)up % 3600) / 60);
    if (days > 0) return [NSString stringWithFormat:@"%d天%d小时", days, hours];
    if (hours > 0) return [NSString stringWithFormat:@"%d小时%d分", hours, mins];
    return [NSString stringWithFormat:@"%d分钟", mins];
}
@end
