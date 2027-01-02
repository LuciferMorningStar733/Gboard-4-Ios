#include "GlassBoardEngine.hpp"
#include <algorithm>
#include <chrono>
#include <cmath>
#include <fstream>
#include <iomanip>
#include <iostream>
#include <numeric>
#include <random>
#include <sstream>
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

// Realistic rounded-corner trajectory with deterministic PRNG jitter and optional endpoint/posture shift
static std::vector<Point2D> synthSwipe(
    const std::string& word, int nPts, float jitterSigma,
    std::vector<double>& times, double durMs,
    std::mt19937& rng, bool roundCorners = true,
    float shiftX = 0.f, float shiftY = 0.f
) {
    std::vector<Point2D> pts;
    times.clear();
    if (word.empty()) return pts;
    std::normal_distribution<float> nd(0.f, jitterSigma);
    for (int i = 0; i < nPts; ++i) {
        double t = i * (double(word.size()) - 1.0) / std::max(1, nPts - 1);
        size_t j = size_t(t);
        auto a = keyCenter(word[j]);
        auto b = keyCenter(word[std::min(j + 1, word.size() - 1)]);
        float f = float(t - j);
        pts.push_back({a.x + f * (b.x - a.x) + shiftX, a.y + f * (b.y - a.y) + shiftY});
        times.push_back(durMs * i / std::max(1, nPts - 1));
    }
    if (roundCorners && pts.size() >= 5) {
        std::vector<Point2D> smoothed = pts;
        for (size_t i = 1; i + 1 < pts.size(); ++i) {
            smoothed[i].x = 0.25f * pts[i-1].x + 0.50f * pts[i].x + 0.25f * pts[i+1].x;
            smoothed[i].y = 0.25f * pts[i-1].y + 0.50f * pts[i].y + 0.25f * pts[i+1].y;
        }
        pts.swap(smoothed);
    }
    for (size_t i = 0; i < pts.size(); ++i) {
        float scale = (i == 0 || i + 1 == pts.size()) ? 0.6f : 1.0f;
        pts[i].x = std::max(0.01f, std::min(0.99f, pts[i].x + scale * nd(rng)));
        pts[i].y = std::max(0.05f, std::min(0.98f, pts[i].y + scale * nd(rng)));
    }
    return pts;
}

static double pct(std::vector<double> v, double p) {
    if (v.empty()) return 0.0;
    std::sort(v.begin(), v.end());
    size_t idx = std::min(v.size() - 1, size_t(std::floor(p * (v.size() - 1))));
    return v[idx];
}

int main(int argc, char** argv) {
    if (argc < 4) {
        std::cerr << "Usage: holdout_bench <label> <bench_dir> <out_csv>\n";
        return 2;
    }
    std::string label = argv[1];
    std::string benchDir = argv[2];
    std::string outCsv = argv[3];

    Engine eng;
    if (!eng.load_lexicon_tsv("Shared/lexicon_en_in.tsv")) {
        std::cerr << "Failed to load lexicon\n";
        return 1;
    }

    // 1. Load 500 swipe words
    std::vector<std::string> swipeWords;
    {
        std::ifstream f(benchDir + "/holdout_swipe_500.tsv");
        std::string line;
        while (std::getline(f, line)) if (!line.empty()) swipeWords.push_back(line);
    }

    struct Cond { std::string name; int nPts; double durMs; float jitter; bool round; };
    std::vector<Cond> conds = {
        {"95ms_sparse",  12,  95.0, 0.011f, true},
        {"95ms_dense",   48,  95.0, 0.012f, true},
        {"350ms_sparse", 14, 350.0, 0.010f, true},
        {"350ms_dense",  60, 350.0, 0.011f, true},
        {"950ms_sparse", 16, 950.0, 0.009f, true},
        {"950ms_dense",  72, 950.0, 0.010f, true},
    };

    std::ofstream csv(outCsv);
    csv << "kind,condition,word,is_doubled,top1,top3,pred1,latency_us,route_flags\n";

    std::mt19937 rng(424242);
    int swTotal = 0, swTop1 = 0, swTop3 = 0;
    int dblTotal = 0, dblTop1 = 0, dblTop3 = 0;
    int fastDenseTotal = 0, fastDenseTop1 = 0, fastDenseTop3 = 0;
    std::vector<double> swipeLatUs;

    for (const auto& cond : conds) {
        int cTot = 0, cT1 = 0, cT3 = 0;
        for (const auto& w : swipeWords) {
            bool isDbl = false;
            for (size_t i = 0; i + 1 < w.size(); ++i) if (w[i] == w[i+1]) { isDbl = true; break; }
            std::vector<double> times;
            auto pts = synthSwipe(w, cond.nPts, cond.jitter, times, cond.durMs, rng, cond.round);
            auto t0 = std::chrono::steady_clock::now();
            auto res = eng.decode_swipe(pts, cond.durMs, "", 5, times.data(), .62f);
            auto t1 = std::chrono::steady_clock::now();
            double us = std::chrono::duration<double, std::micro>(t1 - t0).count();
            unsigned route = gb_last_route();
            swipeLatUs.push_back(us);

            std::string p1 = res.empty() ? "" : Engine::to_lower_ascii(res[0].word);
            bool ok1 = (p1 == w);
            bool ok3 = false;
            for (size_t k = 0; k < std::min<size_t>(3, res.size()); ++k) {
                if (Engine::to_lower_ascii(res[k].word) == w) { ok3 = true; break; }
            }
            cTot++; swTotal++;
            if (ok1) { cT1++; swTop1++; }
            if (ok3) { cT3++; swTop3++; }
            if (isDbl) { dblTotal++; if (ok1) dblTop1++; if (ok3) dblTop3++; }
            if (cond.name == "95ms_dense" || cond.name == "350ms_dense") {
                fastDenseTotal++; if (ok1) fastDenseTop1++; if (ok3) fastDenseTop3++;
            }
            csv << "swipe," << cond.name << "," << w << "," << (isDbl ? 1 : 0) << ","
                << (ok1 ? 1 : 0) << "," << (ok3 ? 1 : 0) << "," << p1 << ","
                << std::fixed << std::setprecision(1) << us << "," << route << "\n";
        }
        std::cout << "[" << label << "] cond=" << cond.name
                  << " top1=" << cT1 << "/" << cTot << " (" << std::fixed << std::setprecision(2) << (100.0 * cT1 / cTot) << "%)"
                  << " top3=" << cT3 << "/" << cTot << " (" << (100.0 * cT3 / cTot) << "%)\n";
    }

    // 2. Tap 1000 holdout
    int tapTotal = 0, tapTop1 = 0, tapTop3 = 0, tapAuto = 0;
    std::vector<double> tapLatUs;
    {
        std::ifstream f(benchDir + "/holdout_tap_1000.tsv");
        std::string line;
        while (std::getline(f, line)) {
            if (line.empty()) continue;
            std::stringstream ss(line);
            std::string typo, target, kind;
            std::getline(ss, typo, '\t');
            std::getline(ss, target, '\t');
            std::getline(ss, kind, '\t');
            auto t0 = std::chrono::steady_clock::now();
            auto res = eng.suggest(typo, "", 5);
            auto t1 = std::chrono::steady_clock::now();
            double us = std::chrono::duration<double, std::micro>(t1 - t0).count();
            tapLatUs.push_back(us);

            std::string p1 = res.empty() ? "" : Engine::to_lower_ascii(res[0].word);
            bool ok1 = (p1 == target);
            bool ok3 = false;
            for (size_t k = 0; k < std::min<size_t>(3, res.size()); ++k) {
                if (Engine::to_lower_ascii(res[k].word) == target) { ok3 = true; break; }
            }
            bool isAuto = !res.empty() && res[0].auto_apply && ok1;
            tapTotal++;
            if (ok1) tapTop1++;
            if (ok3) tapTop3++;
            if (isAuto) tapAuto++;
            csv << "tap," << kind << "," << target << ",0," << (ok1 ? 1 : 0) << "," << (ok3 ? 1 : 0)
                << "," << p1 << "," << std::fixed << std::setprecision(1) << us << ",0\n";
        }
    }

    // 3. Free-running 100 multi-word sentences
    int sentTotal = 0, sentExact = 0, sentWordTotal = 0, sentWordCorrect = 0;
    {
        std::ifstream f(benchDir + "/holdout_prompts_100.tsv");
        std::string line;
        while (std::getline(f, line)) {
            if (line.empty()) continue;
            std::stringstream ss(line);
            std::string w;
            std::vector<std::string> words;
            while (ss >> w) words.push_back(w);
            std::string p1 = "", p2 = "";
            bool allOk = true;
            for (const auto& target : words) {
                std::vector<double> times;
                auto pts = synthSwipe(target, 28, 0.011f, times, 220.0, rng, true);
                auto res = eng.decode_swipe(pts, 220.0, p2.empty() ? p1 : p2 + " " + p1, 5, times.data(), .62f);
                std::string pred = res.empty() ? "" : Engine::to_lower_ascii(res[0].word);
                sentWordTotal++;
                if (pred == target) sentWordCorrect++;
                else allOk = false;
                p2 = p1; p1 = pred; // strictly free-running!
            }
            sentTotal++;
            if (allOk) sentExact++;
        }
    }

    // 4. Protected 1000 controls
    int protTotal = 0, protFalseAuto = 0;
    {
        std::ifstream f(benchDir + "/holdout_protected_1000.tsv");
        std::string tok;
        while (std::getline(f, tok)) {
            if (tok.empty()) continue;
            auto res = eng.suggest(tok, "the", 5);
            bool changed = !res.empty() && res[0].auto_apply && res[0].word != tok;
            protTotal++;
            if (changed) {
                protFalseAuto++;
                csv << "protected,false_auto," << tok << ",0,0,0," << res[0].word << ",0,0\n";
            }
        }
    }

    std::cout << "\n=== SUMMARY [" << label << "] ===\n"
              << "Swipe Overall:    top1=" << swTop1 << "/" << swTotal << " (" << (100.0*swTop1/swTotal) << "%) "
              << "top3=" << swTop3 << "/" << swTotal << " (" << (100.0*swTop3/swTotal) << "%)\n"
              << "Swipe Doubled:    top1=" << dblTop1 << "/" << dblTotal << " (" << (100.0*dblTop1/dblTotal) << "%) "
              << "top3=" << dblTop3 << "/" << dblTotal << " (" << (100.0*dblTop3/dblTotal) << "%)\n"
              << "Swipe FastDense:  top1=" << fastDenseTop1 << "/" << fastDenseTotal << " (" << (100.0*fastDenseTop1/fastDenseTotal) << "%) "
              << "top3=" << fastDenseTop3 << "/" << fastDenseTotal << " (" << (100.0*fastDenseTop3/fastDenseTotal) << "%)\n"
              << "Swipe Latency us: p50=" << pct(swipeLatUs, 0.50) << " p95=" << pct(swipeLatUs, 0.95) << " p99=" << pct(swipeLatUs, 0.99) << "\n"
              << "Tap 1000:         top1=" << tapTop1 << "/" << tapTotal << " (" << (100.0*tapTop1/tapTotal) << "%) "
              << "top3=" << tapTop3 << "/" << tapTotal << " (" << (100.0*tapTop3/tapTotal) << "%) auto=" << tapAuto << "\n"
              << "Tap Latency us:   p50=" << pct(tapLatUs, 0.50) << " p95=" << pct(tapLatUs, 0.95) << " p99=" << pct(tapLatUs, 0.99) << "\n"
              << "FreeRun Sent 100: words=" << sentWordCorrect << "/" << sentWordTotal << " (" << (100.0*sentWordCorrect/sentWordTotal) << "%) exact=" << sentExact << "/" << sentTotal << "\n"
              << "Protected 1000:   false_auto=" << protFalseAuto << "/" << protTotal << "\n";
    return 0;
}
