#import <UIKit/UIKit.h>
#import "../CoreEngine/GlassBoardBridge.h"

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
