#include "GlassBoardEngine.hpp"
#include <algorithm>
#include <chrono>
#include <cmath>
#include <iostream>
#include <string>
#include <vector>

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

static std::vector<Point2D> synthSwipe(const std::string& word, int nPts, float jitterScale, std::vector<double>& times, double durMs) {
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
        pts.push_back({a.x + f * (b.x - a.x) + jx, a.y + f * (b.y - a.y) + jy});
        times.push_back(durMs * i / std::max(1, nPts - 1));
    }
    return pts;
}

int main(int argc, char** argv) {
    const char* label = argc > 1 ? argv[1] : "ENGINE";
    Engine eng;
    if (!eng.load_lexicon_tsv("Shared/lexicon_en_in.tsv")) {
        std::cerr << "Failed to load lexicon\n";
        return 1;
    }

    struct SwipeCase { std::string word; std::string prev; int nPts; double durMs; float jitter; };
    const std::vector<SwipeCase> isolatedCases = {
        // Repeated letters across dense/sparse & fast/slow
        {"balloon", "red", 10, 220, 1.0f}, {"balloon", "red", 28, 350, 1.2f}, {"balloon", "red", 28, 720, 1.0f},
        {"letter", "the", 10, 220, 1.0f}, {"letter", "the", 28, 350, 1.2f},
        {"better", "much", 10, 220, 1.0f}, {"better", "much", 28, 350, 1.2f},
        {"little", "a", 10, 220, 1.0f}, {"little", "a", 28, 350, 1.2f},
        {"coffee", "hot", 10, 220, 1.0f}, {"coffee", "hot", 28, 350, 1.2f},
        {"connection", "fast", 12, 260, 1.0f}, {"connection", "fast", 32, 420, 1.2f},
        // Contextual & rare proper-noun traps
        {"are", "they", 18, 260, 1.1f}, {"address", "my", 26, 360, 1.1f},
        {"flowers", "fresh", 26, 360, 1.1f}, {"international", "an", 30, 480, 1.1f},
        {"wyd", "yo", 12, 210, 1.0f}, {"major", "that", 20, 300, 1.1f},
        {"finally", "it", 24, 340, 1.1f}, {"wapas", "vaise", 20, 300, 1.1f},
        {"offenders", "repeat", 26, 380, 1.1f}, {"problem", "the", 24, 320, 1.2f},
        {"type", "swipe", 18, 240, 1.2f}, {"keeps", "it", 20, 250, 1.2f},
    };

    int isoTop1 = 0, isoTop3 = 0;
    std::vector<double> latUs;
    for (const auto& c : isolatedCases) {
        std::vector<double> times;
        auto pts = synthSwipe(c.word, c.nPts, c.jitter, times, c.durMs);
        auto t0 = std::chrono::high_resolution_clock::now();
        auto out = eng.decode_swipe(pts, c.durMs, c.prev, 3, times.data(), .62f);
        auto t1 = std::chrono::high_resolution_clock::now();
        latUs.push_back(std::chrono::duration<double, std::micro>(t1 - t0).count());
        if (!out.empty() && Engine::to_lower_ascii(out[0].word) == c.word) isoTop1++;
        for (const auto& o : out) {
            if (Engine::to_lower_ascii(o.word) == c.word) { isoTop3++; break; }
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
        auto t0 = std::chrono::high_resolution_clock::now();
        auto out = eng.decode_swipe(pts, 240.0, p2.empty() ? p1 : p2 + " " + p1, 3, times.data(), .62f);
        auto t1 = std::chrono::high_resolution_clock::now();
        latUs.push_back(std::chrono::duration<double, std::micro>(t1 - t0).count());
        std::string got = out.empty() ? "" : Engine::to_lower_ascii(out[0].word);
        if (got == w) sentTop1++;
        for (const auto& o : out) {
            if (Engine::to_lower_ascii(o.word) == w) { sentTop3++; break; }
        }
        p2 = p1;
        p1 = got;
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

    // Rejection guard
    eng.record_rejection("theatre", "theatre");
    std::vector<double> rt;
    auto rpts = synthSwipe("theatre", 24, 1.0f, rt, 320.0);
    auto rout = eng.decode_swipe(rpts, 320.0, "after the", 3, rt.data(), .62f);
    bool rejRespected = rout.empty() || Engine::to_lower_ascii(rout[0].word) != "theatre";
    eng.clear_personal_words();

    std::sort(latUs.begin(), latUs.end());
    double p95 = latUs.empty() ? 0.0 : latUs[latUs.size() * 95 / 100];

    std::cout << "[" << label << "] "
              << "isoTop1=" << isoTop1 << "/" << isolatedCases.size()
              << " isoTop3=" << isoTop3 << "/" << isolatedCases.size()
              << " sentTop1=" << sentTop1 << "/" << sentTested
              << " sentTop3=" << sentTop3 << "/" << sentTested
              << " protFalse=" << protFalse << "/" << prot.size()
              << " rejOK=" << (rejRespected ? 1 : 0)
              << " p95_us=" << p95 << "\n";
    return 0;
}
