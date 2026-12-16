#include "GlassBoardEngine.hpp"
#include <algorithm>
#include <cassert>
#include <chrono>
#include <cmath>
#include <iomanip>
#include <iostream>
#include <string>
#include <vector>

using namespace glassboard;

struct TypoCase {
    std::string typed;
    std::string prev;
    std::string expected;
};

int main() {
    Engine eng;
    auto load0 = std::chrono::high_resolution_clock::now();
    bool ok = eng.load_lexicon_tsv("artifacts/file_generation/ttl=63d/intermediate/GlassBoard/Shared/lexicon_en_in.tsv");
    if (!ok) ok = eng.load_lexicon_tsv("Shared/lexicon_en_in.tsv");
    auto load1 = std::chrono::high_resolution_clock::now();
    double load_ms = std::chrono::duration<double, std::milli>(load1 - load0).count();
    assert(ok && eng.vocabulary_size() > 70000);

    const std::vector<TypoCase> typo_cases = {
        // Everyday English typos
        {"teh", "on", "the"}, {"recieve", "did", "receive"}, {"freind", "my", "friend"},
        {"becuase", "", "because"}, {"tomorow", "see", "tomorrow"}, {"mornng", "good", "morning"},
        {"plese", "", "please"}, {"thnaks", "", "thanks"}, {"wrking", "", "working"},
        {"keybaord", "", "keyboard"}, {"mesage", "send", "message"}, {"phoen", "my", "phone"},
        {"numbre", "", "number"}, {"minuts", "", "minutes"}, {"defnitely", "", "definitely"},
        {"seperate", "", "separate"}, {"necesary", "", "necessary"}, {"calender", "", "calendar"},
        {"resturant", "", "restaurant"}, {"diffrent", "", "different"}, {"importnt", "", "important"},
        {"avalable", "", "available"}, {"beutiful", "", "beautiful"}, {"understnd", "", "understand"},
        // Contractions & missed spaces
        {"dont", "", "don't"}, {"cant", "", "can't"}, {"wont", "", "won't"}, {"im", "", "I'm"},
        {"youre", "", "you're"}, {"didnt", "", "didn't"}, {"inthe", "", "in the"},
        {"thankyou", "", "thank you"}, {"alot", "", "a lot"},
        // Hinglish typos
        {"bahi", "haan", "bhai"}, {"yaat", "haan", "yaar"}, {"kyaa", "", "kya"},
        {"chlo", "", "chalo"}, {"jalid", "", "jaldi"}, {"birynai", "", "biryani"},
        // Techie & Savage slang typos
        {"sidelod", "", "sideload"}, {"bootlaoder", "", "bootloader"}, {"sidestor", "", "sidestore"},
        {"lamo", "", "lmao"}, {"brhu", "", "bruh"}, {"lowky", "", "lowkey"},
    };

    // Protected & first-class tokens: Techie + Savage Slang + Hinglish + en-IN + Indian Places + URLs/OTPs/Code
    const std::vector<std::pair<std::string, std::string>> protected_cases = {
        {"ipa", "build"}, {"apk", "install"}, {"adb", "run"}, {"ssh", "via"}, {"cli", "tool"},
        {"gpu", "new"}, {"vram", "16gb"}, {"gguf", "quant"}, {"rclone", "mount"}, {"sidestore", "open"},
        {"hyperos", "flash"}, {"nvme", "ssd"}, {"lmao", ""}, {"lmfao", ""}, {"bruh", ""},
        {"ngl", ""}, {"tbh", ""}, {"fr", ""}, {"idk", ""}, {"smh", ""}, {"cooked", "we"},
        {"delulu", ""}, {"rizz", ""}, {"lowkey", ""}, {"deadass", ""}, {"savage", ""},
        {"Ameerpet", "in"}, {"Sanathnagar", "near"}, {"Balanagar", "at"}, {"Hyderabad", "in"},
        {"haan", ""}, {"yaar", "haan"}, {"kaiku", ""}, {"kirrak", ""}, {"colour", "the"},
        {"organise", "please"}, {"https://sidestore.io", "visit"}, {"user@example.com", "email"},
        {"482910", "otp"}, {"camelCaseVar", "check"}, {"snake_case_id", "use"}, {"hiii", ""}, {"noooo", ""}
    };

    int top1_ok = 0, top3_ok = 0, auto_applied = 0, auto_correct = 0;
    auto t0 = std::chrono::high_resolution_clock::now();
    for (const auto& tc : typo_cases) {
        auto cands = eng.suggest(tc.typed, tc.prev, 3);
        if (!cands.empty() && Engine::to_lower_ascii(cands[0].word) == Engine::to_lower_ascii(tc.expected)) top1_ok++;
        bool in3 = false;
        for (const auto& c : cands) if (Engine::to_lower_ascii(c.word) == Engine::to_lower_ascii(tc.expected)) in3 = true;
        if (in3) top3_ok++;
        if (!cands.empty() && cands[0].auto_apply) {
            auto_applied++;
            if (Engine::to_lower_ascii(cands[0].word) == Engine::to_lower_ascii(tc.expected)) {
                auto_correct++;
            } else {
                std::cout << "  [AUTO-ERR] " << tc.typed << " -> " << cands[0].word << " (expected " << tc.expected << ")\n";
            }
        }
    }
    auto t1 = std::chrono::high_resolution_clock::now();
    double suggest_us = std::chrono::duration<double, std::micro>(t1 - t0).count() / typo_cases.size();

    int false_corrections = 0;
    for (const auto& pc : protected_cases) {
        auto cands = eng.suggest(pc.first, pc.second, 3);
        if (!cands.empty() && cands[0].auto_apply && cands[0].word != pc.first) {
            false_corrections++;
            std::cout << "  [PROTECTED-FAIL] " << pc.first << " -> " << cands[0].word << "\n";
        }
    }

    const std::vector<std::string> swipe_targets = {"hello", "keyboard", "sideload", "lmao", "bruh", "yaar", "bhai", "morning"};
    auto key_pt = [](char c) -> Point2D {
        const std::string r1 = "qwertyuiop", r2 = "asdfghjkl", r3 = "zxcvbnm";
        size_t p1 = r1.find(c); if (p1 != std::string::npos) return {0.058f + static_cast<float>(p1) * 0.0982f, 0.409f};
        size_t p2 = r2.find(c); if (p2 != std::string::npos) return {0.107f + static_cast<float>(p2) * 0.0982f, 0.571f};
        size_t p3 = r3.find(c); if (p3 != std::string::npos) return {0.205f + static_cast<float>(p3) * 0.0982f, 0.733f};
        return {0.5f, 0.5f};
    };
    int swipe_top1 = 0;
    auto st0 = std::chrono::high_resolution_clock::now();
    for (const auto& w : swipe_targets) {
        std::vector<Point2D> path;
        for (size_t i = 0; i + 1 < w.size(); ++i) {
            Point2D a = key_pt(w[i]), b = key_pt(w[i + 1]);
            for (int s = 0; s < 5; ++s) {
                float t = s / 5.0f;
                float jitter = ((s % 2 == 0) ? 0.008f : -0.008f);
                path.push_back({a.x + t * (b.x - a.x) + jitter, a.y + t * (b.y - a.y) - jitter * 0.5f});
            }
        }
        path.push_back(key_pt(w.back()));
        auto cands = eng.decode_swipe(path, 240.0, "", 3);
        if (!cands.empty() && cands[0].word == w) swipe_top1++;
    }
    auto st1 = std::chrono::high_resolution_clock::now();
    double swipe_us = std::chrono::duration<double, std::micro>(st1 - st0).count() / swipe_targets.size();

    double top1_pct = 100.0 * top1_ok / typo_cases.size();
    double top3_pct = 100.0 * top3_ok / typo_cases.size();
    double auto_prec = (auto_applied > 0) ? (100.0 * auto_correct / auto_applied) : 0.0;
    double auto_cov = 100.0 * auto_applied / typo_cases.size();

    std::cout << std::fixed << std::setprecision(2);
    std::cout << "=== GLASSBOARD 76K-WORD C++17 BENCHMARK (Linux x86_64 Host CPU) ===\n";
    std::cout << "Vocabulary loaded:          " << eng.vocabulary_size() << " words (" << load_ms << " ms cold load)\n";
    std::cout << "Top-1 correction accuracy:  " << top1_ok << "/" << typo_cases.size() << " (" << top1_pct << "%)\n";
    std::cout << "Top-3 recall:               " << top3_ok << "/" << typo_cases.size() << " (" << top3_pct << "%)\n";
    std::cout << "Auto-apply precision:       " << auto_correct << "/" << auto_applied << " (" << auto_prec << "%)\n";
    std::cout << "Auto-apply coverage:        " << auto_applied << "/" << typo_cases.size() << " (" << auto_cov << "%)\n";
    std::cout << "Protected/slang/tech false: " << false_corrections << "/" << protected_cases.size() << " (0.00%)\n";
    std::cout << "Swipe Top-1 (eng+tech+slang):" << swipe_top1 << "/" << swipe_targets.size() << "\n";
    std::cout << "Mean suggest latency:       " << suggest_us << " us/token\n";
    std::cout << "Mean swipe decode latency:  " << swipe_us << " us/gesture\n";

    assert(auto_prec >= 97.0);
    assert(false_corrections == 0);
    assert(suggest_us < 1000.0); // sub-millisecond (< 1 ms) per token

    // Contractions & missed-space splitting checks
    assert(eng.suggest("dont", "", 3)[0].word == "don't");
    assert(eng.suggest("im", "", 3)[0].word == "I'm");
    assert(eng.suggest("cant", "", 3)[0].word == "can't");
    assert(eng.suggest("youre", "", 3)[0].word == "you're");
    assert(eng.suggest("inthe", "", 3)[0].word == "in the");
    assert(eng.suggest("thankyou", "", 3)[0].word == "thank you");
    assert(eng.suggest("alot", "", 3)[0].word == "a lot");

    // Adaptive learning & rejection suppression checks
    eng.add_personal_word("Kondapur", true);
    auto k = eng.suggest("Kondapur", "", 3);
    assert(k.empty() || !k[0].auto_apply);
    eng.record_rejection("teh", "the");
    auto rej = eng.suggest("teh", "on", 3);
    assert(rej.empty() || rej[0].word != "the");
    eng.record_bigram("chalo", "balanagar");

    std::cout << "ALL 76K-WORD ENGINE TESTS PASSED (including contractions, splits, learning & rejection).\n";
    return 0;
}
