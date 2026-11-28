#import <UIKit/UIKit.h>
#import <stdarg.h>
#import "DCWData.h"
#import "DCWCardView.h"

// ============================================================================
//  DateCardWidgetPro
//  纯 SpringBoard tweak：往 iOS 16 负一屏（SBTodayViewController）注入日期卡片
//  - 视图自己绘制（UIBlurEffect 系统磨砂），点击不跳任何 App
//  - 配置从 /var/mobile/Media/DateCardWidget/settings.json 读（系统设置页写）
//  - hook 点来自 springboard-dump 的 iOS16 runtime 头文件：
//      SBTodayViewController (SpringBoard.framework)
//        -viewDidLoad / -stackView / -scrollView
// ============================================================================

static NSString * const kDCWNotify = @"com.huhansibuxin.datecardwidgetpro/settingsChanged";
static NSString * const kDCWLog = @"/var/mobile/Media/DateCardWidget/tweak.log";

static void DCWLog(NSString *fmt, ...) {
    va_list args; va_start(args, fmt);
    NSString *msg = [[NSString alloc] initWithFormat:fmt arguments:args];
    va_end(args);
    NSString *line = [NSString stringWithFormat:@"%@ %@\n", [NSDate date], msg];
    NSFileHandle *fh = [NSFileHandle fileHandleForWritingAtPath:kDCWLog];
    if (fh) { [fh seekToEndOfFile]; [fh writeData:[line dataUsingEncoding:NSUTF8StringEncoding]]; [fh closeFile]; }
    else { [line writeToFile:kDCWLog atomically:NO encoding:NSUTF8StringEncoding error:nil]; }
}

static DCWCardView *dcwCard = nil;

// 注入卡片到负一屏容器
static void DCWInject(id host) {
    if (![host isKindOfClass:[UIView class]]) return;
    UIView *hostView = (UIView *)host;
    if (dcwCard && dcwCard.superview == hostView) {
        DCWLog(@"already injected");
        return;
    }
    if (dcwCard) [dcwCard removeFromSuperview];

    dcwCard = [[DCWCardView alloc] initWithFrame:CGRectZero];
    dcwCard.translatesAutoresizingMaskIntoConstraints = NO;
    [dcwCard applySettings:[DCWSettings load]];
    [hostView addSubview:dcwCard];

    // 固定在容器顶部（避开系统 widget 区），宽 300、高 176
    CGFloat topInset = 60;
    [NSLayoutConstraint activateConstraints:@[
        [dcwCard.topAnchor constraintEqualToAnchor:hostView.topAnchor constant:topInset],
        [dcwCard.centerXAnchor constraintEqualToAnchor:hostView.centerXAnchor],
        [dcwCard.widthAnchor constraintEqualToConstant:300],
        [dcwCard.heightAnchor constraintEqualToConstant:176]
    ]];
    DCWLog(@"injected into %@ frame=%@", NSStringFromClass(hostView.class), NSStringFromCGRect(dcwCard.frame));
}

// 偏好变化：重建配置 + 刷新卡片
static void DCWOnSettingsChanged(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    DCWSettings *s = [DCWSettings load];
    if (dcwCard) [dcwCard applySettings:s];
    DCWLog(@"settings reloaded, holidays=%ld", (long)s.holidayCount);
}

%hook SBTodayViewController

- (void)viewDidLoad {
    %orig;
    // 延迟到下一轮 runloop，等系统 subview 布局完再插
    __weak UIView *weakSelf = self.view;
    dispatch_async(dispatch_get_main_queue(), ^{
        UIView *v = weakSelf;
        if (v) DCWInject(v);
    });
}

%end

%ctor {
    NSString *bid = [[NSBundle mainBundle] bundleIdentifier];
    if (![bid isEqualToString:@"com.apple.springboard"]) return;

    DCWLog(@"ctor in SpringBoard");

    // 监听设置页保存通知
    CFNotificationCenterAddObserver(
        CFNotificationCenterGetDarwinNotifyCenter(),
        NULL,
        (CFNotificationCallback)DCWOnSettingsChanged,
        (__bridge CFStringRef)kDCWNotify,
        NULL,
        CFNotificationSuspensionBehaviorCoalesce
    );

    %init;
}
