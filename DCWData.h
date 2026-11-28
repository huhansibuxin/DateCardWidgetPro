//
//  DCWData.h
//  DateCardWidgetPro
//  数据层：农历换算 + 节日倒计时 + 开机时长（纯本地计算，无网络）
//

#import <Foundation/Foundation.h>

#pragma mark - 配置模型

@interface DCWCustomHoliday : NSObject <NSSecureCoding>
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) NSInteger month;
@property (nonatomic, assign) NSInteger day;
@property (nonatomic, strong, nullable) NSNumber *year; // nil = 每年重复
@end

@interface DCWSettings : NSObject <NSSecureCoding>
@property (nonatomic, assign) BOOL showSolarDate;
@property (nonatomic, assign) BOOL showLunar;
@property (nonatomic, assign) BOOL showUptime;
@property (nonatomic, assign) BOOL showWeekday;
@property (nonatomic, assign) NSInteger holidayCount;      // 0-3
@property (nonatomic, strong) NSArray<NSString *> *builtinEnabled;
@property (nonatomic, strong) NSArray<DCWCustomHoliday *> *customHolidays;
@property (nonatomic, assign) double savedAt;
+ (instancetype)defaults;
+ (instancetype)load;
- (void)save;
@end

#pragma mark - 农历

@interface DCLunarDate : NSObject
@property (nonatomic, assign) NSInteger year;
@property (nonatomic, assign) NSInteger month;
@property (nonatomic, assign) NSInteger day;
@property (nonatomic, assign) BOOL isLeap;
@property (nonatomic, copy) NSString *yearGanzhi;
@property (nonatomic, copy) NSString *monthName;   // 正月/闰五月...
@property (nonatomic, copy) NSString *dayName;     // 初一/廿三...
- (NSString *)compact;                             // 十月十九（计算属性）
@end

@interface DCLunarCalendar : NSObject
+ (nullable DCLunarDate *)convert:(NSDate *)date;
+ (nullable NSDate *)solarDateForLunarYear:(NSInteger)year month:(NSInteger)month day:(NSInteger)day;
@end

#pragma mark - 节日引擎

@interface DCHolidayOccurrence : NSObject
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) NSInteger daysLeft;
@property (nonatomic, assign) BOOL isCustom;
@end

@interface DCHolidayEngine : NSObject
/// 取最近的 N 个节日（内置 + 自定义），按天数升序
+ (NSArray<DCHolidayOccurrence *> *)upcomingWithSettings:(DCWSettings *)settings;
@end

#pragma mark - 开机时长

@interface DCBootTime : NSObject
+ (nullable NSDate *)bootDate;
+ (NSString *)uptimeString;
@end

#pragma mark - 内置节日表

@interface DCBuiltinHoliday : NSObject
@property (nonatomic, copy) NSString *hid;
@property (nonatomic, copy) NSString *name;
@property (nonatomic, assign) NSInteger month;
@property (nonatomic, assign) NSInteger day;
@property (nonatomic, assign) BOOL isLunar;
+ (NSArray<DCBuiltinHoliday *> *)all;
+ (NSArray<NSString *> *)defaultEnabledIDs;
+ (nullable DCBuiltinHoliday *)byID:(NSString *)hid;
@end
