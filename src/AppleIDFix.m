#import <Foundation/Foundation.h>
#import <substrate.h>

// gsa.apple.com, Apple's login server, answers random requests with a 503 when
// they carry the exact default User-Agent of iOS 10.3.4's login service:
//   akd/1.0 CFNetwork/811.5.4 Darwin/16.7.0
// A login needs several good answers in a row, so it nearly always fails.
static NSString *const kLoginHost = @"gsa.apple.com";
static NSString *const kUserAgent = @"akd/1.0";

@interface AIASRequest : NSObject
- (NSMutableURLRequest *)URLRequest;
@end

typedef void (^AKDataHandler)(NSData *, NSURLResponse *, NSError *);

// CFNetwork adds its default only when no User-Agent is set.
static BOOL UsesDefaultUserAgent(NSURLRequest *request) {
    return [request.URL.host isEqualToString:kLoginHost] && ![request valueForHTTPHeaderField:@"User-Agent"];
}

// AppleIDAuthSupport: the password exchange and app tokens.
// The attributes give ARC the ownership rules of an init method.
static id (*origInitRequest)(__attribute__((ns_consumed)) id, SEL, id, id, id, id, id)
    __attribute__((ns_returns_retained));
static id InitRequest(__attribute__((ns_consumed)) id self, SEL _cmd, id url, id data, id clientInfo, id proxiedInfo,
                      id companionInfo) __attribute__((ns_returns_retained)) {
    AIASRequest *result = origInitRequest(self, _cmd, url, data, clientInfo, proxiedInfo, companionInfo);
    NSMutableURLRequest *request = [result URLRequest];
    if (UsesDefaultUserAgent(request)) {
        [request setValue:kUserAgent forHTTPHeaderField:@"User-Agent"];
    }
    return result;
}

// AuthKit: everything else akd asks the server, such as two-factor codes.
static id (*origBeginDataTask)(id, SEL, NSURLRequest *, AKDataHandler);
static id BeginDataTask(id self, SEL _cmd, NSURLRequest *request, AKDataHandler handler) {
    if (UsesDefaultUserAgent(request)) {
        NSMutableURLRequest *changed = [request mutableCopy];
        [changed setValue:kUserAgent forHTTPHeaderField:@"User-Agent"];
        request = changed;
    }
    return origBeginDataTask(self, _cmd, request, handler);
}

static void Hook(NSString *className, SEL selector, IMP replacement, IMP *original) {
    Class cls = NSClassFromString(className);
    if ([cls instancesRespondToSelector:selector]) {
        MSHookMessageEx(cls, selector, replacement, original);
    } else {
        NSLog(@"[AppleIDFix] -[%@ %@] not found", className, NSStringFromSelector(selector));
    }
}

__attribute__((constructor)) static void Init(void) {
    @autoreleasepool {
        Hook(@"AIASRequest", @selector(initWithURL:data:clientInfo:proxiedClientInfo:companionClientInfo:),
             (IMP)InitRequest, (IMP *)&origInitRequest);
        Hook(@"AKURLSession", @selector(beginDataTaskWithRequest:completionHandler:), (IMP)BeginDataTask,
             (IMP *)&origBeginDataTask);
    }
}
