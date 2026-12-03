#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <UIKit/UIKit.h>

// 1 = 打印 5G 相关的本地化查表，最多 200 条
// 排查 CarPlay 时打开，Console.app 过滤 [FiveA]
#define DEBUG_LOG 1

static NSString *const kFrom = @"5G+";
static NSString *const kTo   = @"5Gᴀ";

static int gLogCount = 0;

static void dbg(NSString *fmt, ...) {
#if DEBUG_LOG
    if (gLogCount >= 500) return;
    gLogCount++;
    va_list ap;
    va_start(ap, fmt);
    NSString *line = [[NSString alloc] initWithFormat:fmt arguments:ap];
    va_end(ap);
    NSLog(@"[FiveA] %@", line);
#else
    (void)fmt;
#endif
}

static NSString *remap(NSString *s) {
    if (![s isKindOfClass:[NSString class]]) return s;
    if ([s isEqualToString:kFrom]) return kTo;
    return s;
}

// ---------------------------------------------------------------
// 路径 1：旧状态栏条目（Data Logo Switcher 走的同一条）
// ---------------------------------------------------------------
%group GStatusItem
%hook _UIStatusBarCellularItem
- (NSString *)_stringForCellularType:(int)type {
    NSString *s = %orig;
    if ([s isEqualToString:kFrom]) dbg(@"path1 hit type=%d", type);
    return remap(s);
}
%end
%end

// ---------------------------------------------------------------
// 路径 2：iOS 13+ 的 STStatusBarData 对象模型
// ---------------------------------------------------------------
%group GDataEntry
%hook STStatusBarDataCellularEntry
- (NSString *)string {
    NSString *s = %orig;
    if ([s isEqualToString:kFrom]) dbg(@"path2 hit string");
    return remap(s);
}
- (NSString *)crossfadeString {
    NSString *s = %orig;
    if ([s isEqualToString:kFrom]) dbg(@"path2 hit crossfade");
    return remap(s);
}
%end
%end

// ---------------------------------------------------------------
// 路径 3：本地化查表
//
// v1.1.0 起不再按 bundle 前缀过滤。CarPlay 的界面虽然跑在
// SpringBoard 里，但 CarPlayUI.framework 有自己的 bundle，
// 按前缀过滤会把它的查表请求漏掉。
//
// 改成：返回值或 key 等于 "5G+" 就换。这个字符串除了状态栏
// 没有别的地方在用，全局替换的风险可以接受。
// ---------------------------------------------------------------
%group GLocalize
%hook NSBundle
- (NSString *)localizedStringForKey:(NSString *)key
                              value:(NSString *)value
                              table:(NSString *)tableName {
    NSString *r = %orig;

    if ([r isEqualToString:kFrom] || [key isEqualToString:kFrom]) {
        dbg(@"path3 hit bundle=%@ key=%@ table=%@", [self bundleIdentifier], key, tableName);
        return kTo;
    }

    if ([key rangeOfString:@"5G"].location != NSNotFound &&
        [r rangeOfString:@"5G"].location != NSNotFound) {
        // 日常的 plain "5G" 会刷屏，跳过；CarPlay 的 bundle 一律记
        BOOL noisy = [r isEqualToString:@"5G"];
        BOOL isCarPlay = ([[self bundleIdentifier] rangeOfString:@"CarPlay"].location != NSNotFound);
        if (!noisy || isCarPlay) {
            dbg(@"probe bundle=%@ key=%@ table=%@ val=%@", [self bundleIdentifier], key, tableName, r);
        }
    }

    return r;
}
%end
%end

%ctor {
    if (objc_getClass("_UIStatusBarCellularItem")) {
        %init(GStatusItem);
    }
    if (objc_getClass("STStatusBarDataCellularEntry")) {
        %init(GDataEntry);
    }
    %init(GLocalize);
}
