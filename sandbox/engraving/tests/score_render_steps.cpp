// Runs a fixed list of edits on one score through Aria's session, for shrinking a fuzz failure
// to the fewest steps. Usage:
//   score_render_steps <score> <step>...
// Steps: all (select all), next, prev (select next/previous note), delete, undo, redo, clef:<treble|bass|alto|tenor>, instrument:<id>, timesig:<n>,<d> (from bar 1), expression:<text>, tap:<page>,<x>,<y> (normalized),
//        range:<page>,<x1>,<y1>,<x2>,<y2> (normalized), save:<path>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>

#include "score_render_core.h"

namespace {
std::vector<double> numbers(const std::string& text)
{
    std::vector<double> out;
    std::stringstream stream(text);
    std::string item;
    while (std::getline(stream, item, ',')) {
        out.push_back(std::stod(item));
    }
    return out;
}
}

int main(int argc, char** argv)
{
    if (argc < 3) {
        std::cerr << "usage: score_render_steps <score> <step>..." << std::endl;
        return 2;
    }
    std::string error;
    std::unique_ptr<msr::render::ScoreRenderSession> session = msr::render::ScoreRenderSession::open(argv[1], error);
    if (!session) {
        std::cerr << "open failed: " << error << std::endl;
        return 2;
    }
    msr::render::ScoreEditState state;
    for (int i = 2; i < argc; ++i) {
        const std::string step = argv[i];
        const std::string name = step.substr(0, step.find(':'));
        const std::string args = step.find(':') == std::string::npos ? "" : step.substr(step.find(':') + 1);
        bool ok = false;
        error.clear();
        if (name == "all") {
            ok = session->selectAll(state, error);
        } else if (name == "next" || name == "prev") {
            ok = session->selectAdjacentElement(name == "next", state, error);
        } else if (name == "delete") {
            ok = session->deleteSelection(state, error);
        } else if (name == "undo") {
            ok = session->undo(state, error);
        } else if (name == "redo") {
            ok = session->redo(state, error);
        } else if (name == "tap") {
            const std::vector<double> n = numbers(args);
            ok = session->selectElement(static_cast<int>(n[0]), n[1], n[2], 1.0, state, error);
        } else if (name == "range") {
            const std::vector<double> n = numbers(args);
            ok = session->selectMeasureRange(static_cast<int>(n[0]), n[1], n[2], n[3], n[4], state, error);
        } else if (name == "clef") {
            ok = session->changeClef(args, state, error);
        } else if (name == "instrument") {
            ok = session->addInstrument(args, state, error);
        } else if (name == "timesig") {
            const std::vector<double> n = numbers(args);
            ok = session->updateTimeSignature(static_cast<int>(n[0]), static_cast<int>(n[1]), false, false, true, state, error);
        } else if (name == "expression") {
            ok = session->addExpression(args, state, error);
        } else if (name == "save") {
            ok = session->saveToPath(args, error);
        } else {
            std::cerr << "unknown step " << step << std::endl;
            return 2;
        }
        std::cout << "STEP " << step << (ok ? " ok" : " refused: " + error) << std::endl;
        if (ok && !state.selection.screenReaderText.empty()) {
            // What VoiceOver says for the selection.
            std::cout << "  SAYS " << state.selection.screenReaderText << std::endl;
        }
    }
    std::cout << "DONE" << std::endl;
    return 0;
}
