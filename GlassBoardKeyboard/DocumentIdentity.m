#import <UIKit/UIKit.h>

// Some transient proxies violate the Swift nonnull contract. Test nil in
// Objective-C before Swift has an opportunity to bridge NSUUID to UUID.
NSUUID * _Nullable GBReadDocumentID(id _Nullable object) {
    if (![object respondsToSelector:@selector(documentIdentifier)]) return nil;
    NSUUID *identifier = [(id<UITextDocumentProxy>)object documentIdentifier];
    return [identifier isKindOfClass:NSUUID.class] ? identifier : nil;
}
