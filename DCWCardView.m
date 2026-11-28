//
//  DCWCardView.m
//  DateCardWidgetPro
//  负一屏日期卡片视图：系统原生磨砂材质 + 日期/农历/节日/开机时长
//  自己绘制，点击不会跳任何 App（无 widgetURL / 无手势）
//

#import "DCWCardView.h"

@interface DCWCardView ()
@property (nonatomic, strong) UIVisualEffectView *blurView;
@property (nonatomic, strong) UILabel *solarLabel;
@property (nonatomic, strong) UILabel *weekdayLabel;
@property (nonatomic, strong) UILabel *lunarLabel;
@property (nonatomic, strong) UILabel *uptimeLabel;
@property (nonatomic, strong) UIStackView *holidayStack;
@property (nonatomic, strong) NSArray<UILabel *> *holidayLabels;
@property (nonatomic, strong) DCWSettings *settings;
@property (nonatomic, strong) NSTimer *tickTimer;
@end

@implementation DCWCardView

- (instancetype)initWithFrame:(CGRect)frame {
    if ((self = [super initWithFrame:frame])) {
        [self dcw_setup];
    }
    return self;
}

/// 只在视图挂在窗口上时开低频定时（60s 刷开机时长/跨天），离屏即停，避免空转耗电
- (void)willMoveToWindow:(UIWindow *)newWindow {
    [super willMoveToWindow:newWindow];
    if (newWindow) {
        if (!self.tickTimer) {
            self.tickTimer = [NSTimer scheduledTimerWithTimeInterval:60
                                                              target:self
                                                            selector:@selector(refreshTime)
                                                            userInfo:nil
                                                             repeats:YES];
            [[NSRunLoop mainRunLoop] addTimer:self.tickTimer forMode:NSRunLoopCommonModes];
        }
        [self refreshTime];
    } else {
        [self.tickTimer invalidate];
        self.tickTimer = nil;
    }
}

- (void)dealloc {
    [self.tickTimer invalidate];
}

- (void)dcw_setup {
    self.backgroundColor = [UIColor clearColor];
    self.layer.cornerRadius = 22;
    self.layer.masksToBounds = YES;

    // 系统原生磨砂材质（和电池组件同款）
    UIBlurEffect *effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterial];
    _blurView = [[UIVisualEffectView alloc] initWithEffect:effect];
    _blurView.frame = self.bounds;
    _blurView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [self addSubview:_blurView];

    UIView *content = _blurView.contentView;

    // 公历日期（大号）
    _solarLabel = [UILabel new];
    _solarLabel.font = [UIFont systemFontOfSize:34 weight:UIFontWeightSemibold];
    _solarLabel.textColor = [UIColor labelColor];
    _solarLabel.translatesAutoresizingMaskIntoConstraints = NO;

    // 星期
    _weekdayLabel = [UILabel new];
    _weekdayLabel.font = [UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    _weekdayLabel.textColor = [UIColor secondaryLabelColor];
    _weekdayLabel.translatesAutoresizingMaskIntoConstraints = NO;

    // 农历
    _lunarLabel = [UILabel new];
    _lunarLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightRegular];
    _lunarLabel.textColor = [UIColor labelColor];
    _lunarLabel.translatesAutoresizingMaskIntoConstraints = NO;

    // 开机时长
    _uptimeLabel = [UILabel new];
    _uptimeLabel.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    _uptimeLabel.textColor = [UIColor secondaryLabelColor];
    _uptimeLabel.translatesAutoresizingMaskIntoConstraints = NO;

    // 节日横排容器
    _holidayStack = [[UIStackView alloc] init];
    _holidayStack.axis = UILayoutConstraintAxisHorizontal;
    _holidayStack.distribution = UIStackViewDistributionFillEqually;
    _holidayStack.alignment = UIStackViewAlignmentCenter;
    _holidayStack.spacing = 8;
    _holidayStack.translatesAutoresizingMaskIntoConstraints = NO;

    // 顶部：公历 + 星期（一行）
    UIView *topRow = [UIView new];
    topRow.translatesAutoresizingMaskIntoConstraints = NO;
    [topRow addSubview:_solarLabel];
    [topRow addSubview:_weekdayLabel];
    [NSLayoutConstraint activateConstraints:@[
        [_solarLabel.leadingAnchor constraintEqualToAnchor:topRow.leadingAnchor],
        [_solarLabel.topAnchor constraintEqualToAnchor:topRow.topAnchor],
        [_solarLabel.bottomAnchor constraintEqualToAnchor:topRow.bottomAnchor],
        [_weekdayLabel.leadingAnchor constraintEqualToAnchor:_solarLabel.trailingAnchor constant:8],
        [_weekdayLabel.bottomAnchor constraintEqualToAnchor:_solarLabel.bottomAnchor constant:-4],
        [_weekdayLabel.trailingAnchor constraintLessThanOrEqualToAnchor:topRow.trailingAnchor]
    ]];

    // 整体纵排
    UIStackView *root = [[UIStackView alloc] initWithArrangedSubviews:@[topRow, _lunarLabel, _holidayStack, _uptimeLabel]];
    root.axis = UILayoutConstraintAxisVertical;
    root.spacing = 10;
    root.translatesAutoresizingMaskIntoConstraints = NO;
    [content addSubview:root];
    [NSLayoutConstraint activateConstraints:@[
        [root.leadingAnchor constraintEqualToAnchor:content.leadingAnchor constant:18],
        [root.trailingAnchor constraintEqualToAnchor:content.trailingAnchor constant:-18],
        [root.topAnchor constraintEqualToAnchor:content.topAnchor constant:16],
        [root.bottomAnchor constraintEqualToAnchor:content.bottomAnchor constant:-16]
    ]];

    self.settings = [DCWSettings defaults];
}

#pragma mark - 配置应用

- (void)applySettings:(DCWSettings *)settings {
    self.settings = settings;
    _solarLabel.hidden = !settings.showSolarDate;
    _weekdayLabel.hidden = !settings.showWeekday;
    _lunarLabel.hidden = !settings.showLunar;
    _uptimeLabel.hidden = !settings.showUptime;

    // 重建节日 label（数量 = holidayCount）
    for (UIView *v in [_holidayStack.arrangedSubviews copy]) [_holidayStack removeArrangedSubview:v];
    NSMutableArray *labels = [NSMutableArray array];
    for (int i = 0; i < settings.holidayCount; i++) {
        UILabel *l = [UILabel new];
        l.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
        l.textColor = [UIColor labelColor];
        l.textAlignment = NSTextAlignmentCenter;
        l.numberOfLines = 1;
        l.adjustsFontSizeToFitWidth = YES;
        [_holidayStack addArrangedSubview:l];
        [labels addObject:l];
    }
    self.holidayLabels = labels;
    [self refreshTime];
}

#pragma mark - 时间刷新

- (void)refreshTime {
    DCWSettings *s = self.settings;
    NSDate *now = [NSDate date];
    NSCalendar *cal = [[NSCalendar alloc] initWithCalendarIdentifier:NSCalendarIdentifierGregorian];
    cal.timeZone = [NSTimeZone timeZoneWithName:@"Asia/Shanghai"];
    NSDateComponents *c = [cal components:(NSCalendarUnitMonth|NSCalendarUnitDay|NSCalendarUnitWeekday) fromDate:now];

    if (s.showSolarDate) {
        _solarLabel.text = [NSString stringWithFormat:@"%ld月%ld日", (long)c.month, (long)c.day];
    }
    if (s.showWeekday) {
        NSArray *weekNames = @[@"", @"周日", @"周一", @"周二", @"周三", @"周四", @"周五", @"周六"];
        _weekdayLabel.text = c.weekday >= 1 && c.weekday <= 7 ? weekNames[c.weekday] : @"";
    }
    if (s.showLunar) {
        DCLunarDate *lunar = [DCLunarCalendar convert:now];
        _lunarLabel.text = lunar ? [NSString stringWithFormat:@"农历 %@", lunar.compact] : @"农历 --";
    }
    if (s.showUptime) {
        _uptimeLabel.text = [NSString stringWithFormat:@"已开机 %@", [DCBootTime uptimeString]];
    }

    // 节日倒计时
    NSArray<DCHolidayOccurrence *> *holidays = [DCHolidayEngine upcomingWithSettings:s];
    for (int i = 0; i < self.holidayLabels.count; i++) {
        UILabel *l = self.holidayLabels[i];
        if (i < holidays.count) {
            DCHolidayOccurrence *h = holidays[i];
            l.text = h.daysLeft <= 0
                ? [NSString stringWithFormat:@"%@\n今天", h.name]
                : [NSString stringWithFormat:@"%@\n%ld天", h.name, (long)h.daysLeft];
        } else {
            l.text = @"";
        }
    }
}

@end
