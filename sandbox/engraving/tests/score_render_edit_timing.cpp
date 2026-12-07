// Times whole-score edits (system break, its undo and redo) against a plain note edit, so a
// slow edit can be split into the engine's own layout and what the session adds around it.
// usage: score_render_edit_timing SCORE [PAGE NX NY]  (default: page 2, a point in bar 11 of
// demos/goldberg.mscz). Not a pass/fail test.
#include <chrono>
#include <cstdio>
#include <cstdlib>
#include <string>

#include "score_render_core.h"

namespace {
double msSince(const std::chrono::steady_clock::time_point start)
{
    return std::chrono::duration<double, std::milli>(std::chrono::steady_clock::now() - start).count();
}
}

int main(int argc, char** argv)
{
    if (argc < 2) {
        std::fprintf(stderr, "usage: %s SCORE [PAGE NX NY]\n", argv[0]);
        return 2;
    }
    const int page = argc > 4 ? std::atoi(argv[2]) - 1 : 1;
    const double nx = argc > 4 ? std::atof(argv[3]) : 0.62;
    const double ny = argc > 4 ? std::atof(argv[4]) : 0.446;

    std::string error;
    auto start = std::chrono::steady_clock::now();
    auto session = msr::render::ScoreRenderSession::open(argv[1], error);
    if (!session) {
        std::fprintf(stderr, "open failed: %s\n", error.c_str());
        return 1;
    }
    std::printf("open (load + first layout)   %7.1f ms, %d pages\n", msSince(start), session->totalPageCount());

    msr::render::ScoreEditState state;
    start = std::chrono::steady_clock::now();
    if (!session->selectElement(page, nx, ny, 1.0, state, error)) {
        std::fprintf(stderr, "select failed: %s\n", error.c_str());
        return 1;
    }
    std::printf("select                       %7.1f ms\n", msSince(start));

    const int rounds = std::getenv("ARIA_TIMING_ROUNDS") ? std::atoi(std::getenv("ARIA_TIMING_ROUNDS")) : 3;
    for (int round = 0; round < rounds; ++round) {
        start = std::chrono::steady_clock::now();
        if (!session->addLayoutBreak("system", state, error)) {
            std::fprintf(stderr, "system break failed: %s\n", error.c_str());
            return 1;
        }
        std::printf("system break                 %7.1f ms, %d pages\n", msSince(start), session->totalPageCount());
        start = std::chrono::steady_clock::now();
        session->undo(state, error);
        std::printf("  undo                       %7.1f ms\n", msSince(start));
        start = std::chrono::steady_clock::now();
        session->redo(state, error);
        std::printf("  redo                       %7.1f ms\n", msSince(start));
        start = std::chrono::steady_clock::now();
        session->undo(state, error);
        std::printf("  undo                       %7.1f ms\n", msSince(start));
    }

    // A plain note edit for comparison: the first note of page 2 (bar 1 of the Aria), octave up/down.
    if (session->selectElement(1, 0.199, 0.177, 1.0, state, error)) {
        for (int round = 0; round < 3; ++round) {
            start = std::chrono::steady_clock::now();
            session->shiftSelectionPitchByOctaves(round % 2 == 0 ? 1 : -1, state, error);
            std::printf("note octave shift            %7.1f ms\n", msSince(start));
        }
    }

    msr::render::RenderedPage rendered;
    start = std::chrono::steady_clock::now();
    session->renderPage(page, 144, rendered, error);
    std::printf("render page %d at 144 dpi     %7.1f ms\n", page + 1, msSince(start));
    return 0;
}
