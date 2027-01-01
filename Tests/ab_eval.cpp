#include "GlassBoardEngine.hpp"
#include <algorithm>
#include <chrono>
#include <cmath>
#include <iostream>
#include <string>
#include <vector>

extern "C" unsigned gb_last_route(void);

using namespace glassboard;

static Point2D keyCenter(char c) {
    const std::string rows[] = {"qwertyuiop", "asdfghjkl", "zxcvbnm"};
    for (int r = 0; r < 3; ++r) {
        if (auto j = rows[r].find(c); j != std::string::npos) {
            return Point2D{.058f + (j + (r == 0 ? 0.f : r == 1 ? .5f : 1.5f)) * .0982f, .409f + r * .162f};
        }
    }
    return Point2D{.5f, .5f};
}

static std::vector<Point2D> synthSwipe(
    const std::string& word, int nPts, float jitterScale,
    std::vector<double>& times, double durMs,
    float shiftX = 0.f, float shiftY = 0.f
) {
    std::vector<Point2D> pts;
    times.clear();
    for (int i = 0; i < nPts; ++i) {
        double t = i * (word.size() - 1.0) / std::max(1, nPts - 1);
        size_t j = size_t(t);
        auto a = keyCenter(word[j]);
        auto b = keyCenter(word[std::min(j + 1, word.size() - 1)]);
        float f = float(t - j);
        float jx = jitterScale * ((i % 3 == 0) ? 0.008f : -0.006f);
        float jy = jitterScale * ((i % 2 == 0) ? 0.009f : -0.007f);
        pts.push_back({a.x + f * (b.x - a.x) + jx + shiftX, a.y + f * (b.y - a.y) + jy + shiftY});
        times.push_back(durMs * i / std::max(1, nPts - 1));
    }
    return pts;
}

int main(int argc, char** argv) {
    const char* label = argc > 1 ? argv[1] : "ENGINE";
    const bool verboseMisses = argc > 2 && std::string(argv[2]) == "--verbose";
    Engine eng;
    if (!eng.load_lexicon_tsv("Shared/lexicon_en_in.tsv")) {
        std::cerr << "Failed to load lexicon\n";
        return 1;
    }

    struct SwipeCase { std::string word; std::string prev; int nPts; double durMs; float jitter; float sx; float sy; std::string group; };
    std::vector<SwipeCase> cases = {
        // Original 25 isolated cases (fast/slow, sparse/dense, repeated letters, proper-noun traps)
        {"balloon", "red", 10, 220, 1.0f, 0, 0, "orig25"}, {"balloon", "red", 28, 350, 1.2f, 0, 0, "orig25"}, {"balloon", "red", 28, 720, 1.0f, 0, 0, "orig25"},
        {"letter", "the", 10, 220, 1.0f, 0, 0, "orig25"}, {"letter", "the", 28, 350, 1.2f, 0, 0, "orig25"},
        {"better", "much", 10, 220, 1.0f, 0, 0, "orig25"}, {"better", "much", 28, 350, 1.2f, 0, 0, "orig25"},
        {"little", "a", 10, 220, 1.0f, 0, 0, "orig25"}, {"little", "a", 28, 350, 1.2f, 0, 0, "orig25"},
        {"coffee", "hot", 10, 220, 1.0f, 0, 0, "orig25"}, {"coffee", "hot", 28, 350, 1.2f, 0, 0, "orig25"},
        {"connection", "fast", 12, 260, 1.0f, 0, 0, "orig25"}, {"connection", "fast", 32, 420, 1.2f, 0, 0, "orig25"},
        {"are", "they", 18, 260, 1.1f, 0, 0, "orig25"}, {"address", "my", 26, 360, 1.1f, 0, 0, "orig25"},
        {"flowers", "fresh", 26, 360, 1.1f, 0, 0, "orig25"}, {"international", "an", 30, 480, 1.1f, 0, 0, "orig25"},
        {"wyd", "yo", 12, 210, 1.0f, 0, 0, "orig25"}, {"major", "that", 20, 300, 1.1f, 0, 0, "orig25"},
        {"finally", "it", 24, 340, 1.1f, 0, 0, "orig25"}, {"wapas", "vaise", 20, 300, 1.1f, 0, 0, "orig25"},
        {"offenders", "repeat", 26, 380, 1.1f, 0, 0, "orig25"}, {"problem", "the", 24, 320, 1.2f, 0, 0, "orig25"},
        {"type", "swipe", 18, 240, 1.2f, 0, 0, "orig25"}, {"keeps", "it", 20, 250, 1.2f, 0, 0, "orig25"},
    };

    // Expanded independent holdout: 95/350/950ms, sparse/dense, posture shift, Hinglish/Dakhani, slang/tech
    const std::vector<std::string> extraWords = {
        "morning", "tonight", "message", "keyboard", "together", "remember", "software", "different",
        "haan", "bhai", "yaar", "chalo", "jaldi", "biryani", "kaise", "theek",
        "lmao", "bruh", "sideload", "bootloader", "swiftui", "xcodegen", "android", "battery"
    };
    for (const auto& w : extraWords) {
        cases.push_back({w, "", 10, 95, 1.0f, 0.f, 0.f, "95ms_sparse"});
        cases.push_back({w, "", 24, 350, 1.1f, 0.012f, -0.008f, "350ms_posture"});
        cases.push_back({w, "", 32, 950, 1.0f, -0.010f, 0.010f, "950ms_dense"});
    }

    int origTop1 = 0, origTop3 = 0, expTop1 = 0, expTop3 = 0, expTotal = 0;
    std::vector<double> latUs;
    for (const auto& c : cases) {
        std::vector<double> times;
        auto pts = synthSwipe(c.word, c.nPts, c.jitter, times, c.durMs, c.sx, c.sy);
        auto t0 = std::chrono::high_resolution_clock::now();
        auto out = eng.decode_swipe(pts, c.durMs, c.prev, 3, times.data(), .62f);
        auto t1 = std::chrono::high_resolution_clock::now();
        unsigned rf = gb_last_route();
        latUs.push_back(std::chrono::duration<double, std::micro>(t1 - t0).count());

        bool hit1 = !out.empty() && Engine::to_lower_ascii(out[0].word) == c.word;
        bool hit3 = false;
        for (const auto& o : out) if (Engine::to_lower_ascii(o.word) == c.word) { hit3 = true; break; }

        if (c.group == "orig25") {
            if (hit1) origTop1++;
            if (hit3) origTop3++;
            if (!hit1 && verboseMisses) {
                std::cout << "  [MISS " << label << "] target=" << c.word << " prev='" << c.prev
                          << "' n=" << c.nPts << " dur=" << c.durMs << " routeFlags=" << rf << " ->";
                for (const auto& o : out) std::cout << " " << o.word << "(" << o.score << ")";
                std::cout << "\n";
            }
        } else {
            expTotal++;
            if (hit1) expTop1++;
            if (hit3) expTop3++;
        }
    }

    // Free-running 24-word fast-swipe sentence (excluding single-char 'i')
    const std::vector<std::string> sentence = {
        "also","the","swipe","type","works","sometimes","but","when","i","swipe","type",
        "fast","like","this","it","keeps","on","messing","up","and","the","problem","keeps","increasing"
    };
    std::string p1, p2;
    int sentTop1 = 0, sentTop3 = 0, sentTested = 0;
    for (const auto& w : sentence) {
        if (w.size() < 2) { p2 = p1; p1 = w; continue; }
        sentTested++;
        std::vector<double> times;
        auto pts = synthSwipe(w, 22, 1.0f, times, 240.0);
        auto out = eng.decode_swipe(pts, 240.0, p2.empty() ? p1 : p2 + " " + p1, 3, times.data(), .62f);
        std::string got = out.empty() ? "" : Engine::to_lower_ascii(out[0].word);
        if (got == w) sentTop1++;
        for (const auto& o : out) if (Engine::to_lower_ascii(o.word) == w) { sentTop3++; break; }
        p2 = p1; p1 = got;
    }

    // Protected literals
    const std::vector<std::string> prot = {
        "x_y","v1.2","foo123","abcDEF","systemd","systemctl","rustc","Ameerpet","Sanathnagar","haan","yaar","482910","https://sidestore.io"
    };
    int protFalse = 0;
    for (const auto& tok : prot) {
        auto out = eng.suggest(tok, "the", 3);
        if (!out.empty() && out[0].auto_apply && out[0].word != tok) protFalse++;
    }

    // Rejection Path A: Tap autocorrect rejection without blacklisting valid word
    eng.record_rejection("recieve", "receive");
    auto tapRej = eng.suggest("recieve", "did", 3);
    bool tapRejOK = tapRej.empty() || !tapRej[0].auto_apply || Engine::to_lower_ascii(tapRej[0].word) != "receive";
    auto validReceive = eng.suggest("receive", "did", 3);
    bool validNotBlacklisted = !validReceive.empty() && Engine::to_lower_ascii(validReceive[0].word) == "receive";

    // Rejection Path B: Exact-literal 432ms theatre swipe rescue fixture from Tests/glide.cpp
    const std::vector<Point2D> theatreRoute={{0.473003894f,0.413438499f},{0.499100566f,0.443130851f},{0.528161466f,0.473996758f},{0.560223222f,0.510336637f},{0.589006066f,0.543512106f},{0.590878010f,0.556339264f},{0.547615886f,0.537874877f},{0.477229416f,0.501842499f},{0.400927454f,0.462569535f},{0.330157459f,0.423416257f},{0.273486197f,0.406194240f},{0.234662458f,0.424852788f},{0.202692240f,0.457960933f},{0.166488722f,0.490044832f},{0.133449793f,0.523042500f},{0.128418222f,0.541019261f},{0.169749096f,0.527499855f},{0.238528267f,0.498781383f},{0.314253777f,0.469611526f},{0.387264848f,0.438742846f},{0.433046877f,0.417443633f},{0.435876399f,0.413639307f},{0.415605962f,0.417185426f},{0.393795133f,0.423248351f},{0.375227928f,0.429644376f},{0.359229416f,0.431074470f},{0.342139781f,0.429982901f},{0.321901143f,0.432713926f},{0.301360905f,0.436192542f},{0.283115506f,0.435347378f},{0.264192283f,0.434856534f}};
    const double theatreTimes[]={0.0,13.68,27.36,44.64,59.04,72.0,85.68,99.36,116.64,131.04,144.0,157.68,171.36,188.64,203.04,216.0,229.68,243.36,260.64,275.04,288.0,301.68,315.36,332.64,347.04,360.0,373.68,387.36,404.64,419.04,432.0};
    auto beforeRej = eng.decode_swipe(theatreRoute, 432.0, "after the", 3, theatreTimes, .62f);
    eng.record_rejection("theatre", "rejected_fixture");
    auto afterRej = eng.decode_swipe(theatreRoute, 432.0, "after the", 3, theatreTimes, .62f);
    bool swipeRejOK = !beforeRej.empty() && Engine::to_lower_ascii(beforeRej[0].word) == "theatre" &&
                      (afterRej.empty() || Engine::to_lower_ascii(afterRej[0].word) != "theatre");
    eng.clear_personal_words();

    std::sort(latUs.begin(), latUs.end());
    double p95 = latUs.empty() ? 0.0 : latUs[latUs.size() * 95 / 100];

    std::cout << "[" << label << "] "
              << "origTop1=" << origTop1 << "/25 origTop3=" << origTop3 << "/25 "
              << "expTop1=" << expTop1 << "/" << expTotal << " expTop3=" << expTop3 << "/" << expTotal << " "
              << "sentTop1=" << sentTop1 << "/" << sentTested << " "
              << "protFalse=" << protFalse << "/" << prot.size() << " "
              << "tapRejOK=" << tapRejOK << " validOK=" << validNotBlacklisted << " swipeRejOK=" << swipeRejOK << " "
              << "p95_us=" << p95 << "\n";

    if (!tapRejOK || !validNotBlacklisted || !swipeRejOK || protFalse > 0) {
        std::cerr << "EXPLICIT GATE FAILED\n";
        return 2;
    }
    return 0;
}
