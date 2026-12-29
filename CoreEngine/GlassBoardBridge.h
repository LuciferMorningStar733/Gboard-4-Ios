#ifndef GLASSBOARD_BRIDGE_H
#define GLASSBOARD_BRIDGE_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#ifdef __OBJC__
#import <Foundation/Foundation.h>
extern id _Nullable GBCurrentProxy(id _Nullable controller);
extern size_t GBMemoryHeadroom(void);
// A single task_info query sampled only from the keyboard extension.
typedef struct { unsigned long long resident; unsigned long long footprint; bool valid; } GBProcessMemory;
extern GBProcessMemory GBReadProcessMemory(void);
typedef struct { unsigned char bytes[16]; bool valid; } GBDocumentIdentity;
extern GBDocumentIdentity GBReadDocumentID(id _Nullable object);
#endif

#ifdef __cplusplus
extern "C" {
#endif

// Bounded, allocation-free GIF container validation; no decoding.
bool gb_gif_plausible(const uint8_t* bytes, size_t size);
// Conservative overlapping online GIF request admission, only on drawer use.
// A zero token means no reservation; release exactly once on every exit.
uint64_t gb_gif_reserve(size_t bytes, size_t headroom, bool unconstrained);
bool gb_gif_can_continue(uint64_t token, size_t bytes, size_t headroom, bool unconstrained);
void gb_gif_release(uint64_t token);

typedef struct GBEngineHandle GBEngineHandle;

typedef struct {
    char word[64];
    float score;
    bool auto_apply;
} GBCandidate;

typedef struct {
    float x;
    float y;
} GBPoint;

GBEngineHandle* gb_engine_create(const char* lexicon_tsv_path);
void gb_engine_destroy(GBEngineHandle* engine);

void gb_engine_set_centers(GBEngineHandle* engine, const GBPoint* points, size_t count);
void gb_engine_set_flags(GBEngineHandle* engine, bool autocorrect, bool swipe, bool learning);
void gb_engine_set_mixed_swipe(GBEngineHandle* engine, bool enabled);
void gb_engine_add_personal_word(GBEngineHandle* engine, const char* word, bool pinned);
void gb_engine_set_personal_word_state(GBEngineHandle* engine, const char* word, bool pinned, int acceptance);
void gb_engine_add_seed_word(GBEngineHandle* engine, const char* word, bool independentCorrection);
void gb_engine_remove_personal_word(GBEngineHandle* engine, const char* word);
void gb_engine_clear_personal_words(GBEngineHandle* engine);
void gb_engine_record_rejection(GBEngineHandle* engine, const char* typed, const char* rejected_correction);
// Complete folded rejection group, NUL-delimited UTF-8. Zero bytes clears.
void gb_engine_replace_rejections(GBEngineHandle* engine, const char* typed,const char* packed,size_t bytes);
void gb_engine_record_acceptance(GBEngineHandle* engine, const char* word);

size_t gb_engine_suggest_taps(GBEngineHandle*, const char*, const char*, const GBPoint*, size_t, GBCandidate*, size_t);
// Canonical width-three auto decision; no manual-only expansion. Writes at most one result.
size_t gb_engine_boundary_candidate(GBEngineHandle*, const char*, const char*, const GBPoint*, size_t, GBCandidate*);
// Separate manual suggestion only. Mask bit i certifies the caller's raw
// touch i was in the letter/Space visual gap, not an exact key rectangle.
size_t gb_engine_gap_seam_suggestion(GBEngineHandle*,const char*,const char*,const GBPoint*,size_t,uint32_t,GBCandidate*);

// Returns number of candidates written (up to max_out).
size_t gb_engine_suggest(
    GBEngineHandle* engine,
    const char* current_token,
    const char* prev_word,
    GBCandidate* out_candidates,
    size_t max_out
);

// Decodes a normalized [0,1]x[0,1] swipe path; returns number of candidates (0 if rejected as tap).
size_t gb_engine_decode_swipe(
    GBEngineHandle* engine,
    const GBPoint* points,
    size_t point_count,
    double duration_ms,
    const char* prev_word,
    GBCandidate* out_candidates,
    size_t max_out
);

float gb_pair_confidence(const char* phrase);
unsigned gb_last_route(void);
void gb_engine_trim_memory(GBEngineHandle*);
size_t gb_engine_decode_timed(GBEngineHandle*,const GBPoint*,size_t,double,const double*,float,const char*,GBCandidate*,size_t);

bool gb_engine_is_protected_token(const char* token);
bool gb_engine_shell_literal_context(const char* before);
bool gb_engine_is_attested_literal(const char* token);

#ifdef __cplusplus
}
#endif
#endif
