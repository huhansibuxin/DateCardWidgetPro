//
//  DCWCardView.h
//  DateCardWidgetPro
//  负一屏日期卡片视图（系统原生磨砂材质，仿电池组件质感）
//

#import <UIKit/UIKit.h>
#import "DCWData.h"

@interface DCWCardView : UIView
/// 用当前配置重建内容
- (void)applySettings:(DCWSettings *)settings;
/// 刷新时间相关显示（农历/开机时长/节日天数）
- (void)refreshTime;
@end
