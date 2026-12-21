#import <UIKit/UIKit.h>
#import "../CoreEngine/GlassBoardBridge.h"

#import <os/proc.h>

// Never pass an absent UIKit proxy into a non-optional Swift protocol value.
id _Nullable GBCurrentProxy(id _Nullable controller) {
    if (![controller respondsToSelector:@selector(textDocumentProxy)]) return nil;
    return [(UIInputViewController *)controller textDocumentProxy];
}

size_t GBMemoryHeadroom(void) {
    return os_proc_available_memory();
}

// Keep even the valid path out of Swift's nonoptional NSUUID bridge.
// Transient hosts may return nil despite UITextDocumentProxy's contract.
GBDocumentIdentity GBReadDocumentID(id _Nullable object) {
    GBDocumentIdentity result = {0};
    if (![object respondsToSelector:@selector(documentIdentifier)]) return result;
    id value = [(id<UITextDocumentProxy>)object documentIdentifier];
    if ([value isKindOfClass:NSUUID.class]) {
        [(NSUUID *)value getUUIDBytes:result.bytes];
        result.valid = true;
    }
    return result;
}
