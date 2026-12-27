#import <UIKit/UIKit.h>
#import "../CoreEngine/GlassBoardBridge.h"

#import <os/proc.h>
#import <mach/mach.h>
#import <mach/task_info.h>

// Never pass an absent UIKit proxy into a non-optional Swift protocol value.
id _Nullable GBCurrentProxy(id _Nullable controller) {
    if (![controller respondsToSelector:@selector(textDocumentProxy)]) return nil;
    return [(UIInputViewController *)controller textDocumentProxy];
}

size_t GBMemoryHeadroom(void) {
    return os_proc_available_memory();
}

GBProcessMemory GBReadProcessMemory(void) {
    GBProcessMemory result = {0};
    task_vm_info_data_t info = {0};
    mach_msg_type_number_t count = TASK_VM_INFO_COUNT;
    kern_return_t code = task_info(mach_task_self(), TASK_VM_INFO, (task_info_t)&info, &count);
    // Guard the revision containing phys_footprint instead of treating an
    // unsupported/partial structure as a real measurement.
    const size_t required = (offsetof(task_vm_info_data_t, phys_footprint) +
                             sizeof(info.phys_footprint) + sizeof(natural_t) - 1) / sizeof(natural_t);
    if (code != KERN_SUCCESS || count < required || !info.resident_size || !info.phys_footprint) return result;
    result.resident = (unsigned long long)info.resident_size;
    result.footprint = (unsigned long long)info.phys_footprint;
    result.valid = true;
    return result;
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
