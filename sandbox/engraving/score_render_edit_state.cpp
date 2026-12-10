    // Every edit state also reports the lyrics verse: the selected lyric's, or the one entry
    // goes on (m_lyricsVerse). Members call this instead of the free makeEditState.
    msr::render::ScoreEditState makeEditState(const mu::engraving::Score* score, const bool includeSelection = true) const
    {
        msr::render::ScoreEditState editState = ::makeEditState(score, includeSelection);
        if (!score) {
            return editState;
        }
        const mu::engraving::EngravingItem* selected = score->selection().element();
        const mu::engraving::ChordRest* chordRest = nullptr;
        if (selected && selected->isLyrics()) {
            editState.lyricsVerse = mu::engraving::toLyrics(selected)->verse();
            chordRest = mu::engraving::toLyrics(selected)->chordRest();
        } else {
            editState.lyricsVerse = m_lyricsVerse;
            chordRest = selectedChordRest(score);
        }
        int verseCount = 1;
        if (chordRest) {
            const mu::engraving::track_idx_t startTrack = mu::engraving::staff2track(chordRest->staffIdx());
            const mu::engraving::track_idx_t endTrack = startTrack + mu::engraving::VOICES;
            for (const mu::engraving::Segment* segment = score->firstSegment(mu::engraving::SegmentType::ChordRest); segment;
                 segment = segment->next1(mu::engraving::SegmentType::ChordRest)) {
                for (mu::engraving::track_idx_t track = startTrack; track < endTrack; ++track) {
                    const mu::engraving::EngravingItem* item = segment->element(track);
                    if (!item || !item->isChordRest()) {
                        continue;
                    }
                    for (const mu::engraving::Lyrics* lyrics : mu::engraving::toChordRest(item)->lyrics()) {
                        if (!lyrics->plainText().trimmed().empty()) {
                            verseCount = std::max(verseCount, lyrics->verse() + 1);
                        }
                    }
                }
            }
        }
        editState.lyricsVerseCount = verseCount;
        return editState;
    }

    bool currentEditState(msr::render::ScoreEditState& output, std::string& errorMessage) const
    {
        if (!supportsEditing()) {
            errorMessage = "Editing is unavailable for this score session.";
            return false;
        }

        output = makeEditState(activeScore());
        return true;
    }

    bool currentNoteInputState(msr::render::ScoreEditState& output, std::string& errorMessage) const
    {
        if (!supportsEditing()) {
            errorMessage = "Editing is unavailable for this score session.";
            return false;
        }
        output = makeEditState(activeScore(), false);
        return true;
    }

    bool selectElement(const int pageIndex,
                       const double normalizedX,
                       const double normalizedY,
                       const double hitRadiusScale,
                       msr::render::ScoreEditState& output,
                       std::string& errorMessage)
    {
        if (!supportsEditing()) {
            errorMessage = "Editing is unavailable for this score session.";
            return false;
        }

        mu::engraving::Score* score = activeScore();
        mu::engraving::Page* page = pageForIndex(score, pageIndex);
        if (!page) {
            errorMessage = "That page is unavailable in the open score session.";
            return false;
        }

        const mu::engraving::PointF pagePoint = pointForNormalizedPagePosition(page, normalizedX, normalizedY);
        const double clampedHitRadiusScale = std::clamp(hitRadiusScale, 0.35, 1.5);
        const double selectionRadius = std::max(page->spatium() * 1.25, 12.0) * clampedHitRadiusScale;
        mu::engraving::EngravingItem* selectedItem = directSelectableItemAtPoint(page, pagePoint);
        mu::engraving::EngravingItem* nearbyItem = selectedItem
            ? nullptr
            : nearbySelectableItemAtPoint(page,
                                          pagePoint,
                                          selectionRadius,
                                          std::max(page->spatium() * 0.9, 9.0) * clampedHitRadiusScale);

        if (selectedItem) {
            score->select(selectedItem, mu::engraving::SelectType::SINGLE, selectedItem->staffIdx());
        } else if (nearbyItem) {
            score->select(nearbyItem, mu::engraving::SelectType::SINGLE, nearbyItem->staffIdx());
        } else {
            const MeasureHit measureHit = measureAtPoint(page, pagePoint);
            if (measureHit.measure) {
                ::selectMeasureRange(score, measureHit.measure, measureHit.measure, measureHit.staffIdx);
            } else {
                score->deselectAll();
            }
        }

        output = makeEditState(score);
        return true;
    }

    bool previewMeasureRange(const int pageIndex,
                             const double startNormalizedX,
                             const double startNormalizedY,
                             const double endNormalizedX,
                             const double endNormalizedY,
                             msr::render::ScoreEditState& output,
                             std::string& errorMessage)
    {
        if (!supportsEditing()) {
            errorMessage = "Editing is unavailable for this score session.";
            return false;
        }

        mu::engraving::Score* score = activeScore();
        // The range goes back by position, not as a Selection copy whose item list would be
        // put back as it was; nothing is deleted between here and the restore.
        const SelectionToRestore previousSelection = selectionToRestore(score);
        const mu::engraving::InputState previousInputState = score->inputState();
        const bool selected = selectMeasureRange(
            pageIndex,
            startNormalizedX,
            startNormalizedY,
            endNormalizedX,
            endNormalizedY,
            output,
            errorMessage
        );
        restoreSelection(score, previousSelection, false);
        score->setInputState(previousInputState);
        return selected;
    }

    bool extendSelectionToPoint(const int pageIndex,
                                const double normalizedX,
                                const double normalizedY,
                                msr::render::ScoreEditState& output,
                                std::string& errorMessage)
    {
        if (!supportsEditing()) {
            errorMessage = "Editing is unavailable for this score session.";
            return false;
        }

        mu::engraving::Score* score = activeScore();
        mu::engraving::Page* page = pageForIndex(score, pageIndex);
        if (!page) {
            errorMessage = "That page is unavailable in the open score session.";
            return false;
        }

        const mu::engraving::PointF point = pointForNormalizedPagePosition(page, normalizedX, normalizedY);
        const MeasureHit hit = measureAtPoint(page, point, true);
        if (!hit.measure) {
            errorMessage = "Tap a bar to extend the selection to it.";
            return false;
        }

        mu::engraving::Measure* firstMeasure = nullptr;
        mu::engraving::Measure* lastMeasure = nullptr;
        mu::engraving::staff_idx_t staffStart = hit.staffIdx;
        mu::engraving::staff_idx_t staffEnd = hit.staffIdx + 1;
        if (selectedMeasureRange(score, &firstMeasure, &lastMeasure)) {
            staffStart = std::min(staffStart, score->selection().staffStart());
            staffEnd = std::max(staffEnd, score->selection().staffEnd());
        } else if (mu::engraving::EngravingItem* selectedItem = currentSelectedItem(score)) {
            firstMeasure = activeMeasure(score);
            lastMeasure = firstMeasure;
            staffStart = std::min(staffStart, selectedItem->staffIdx());
            staffEnd = std::max(staffEnd, selectedItem->staffIdx() + 1);
        }
        if (!firstMeasure || !lastMeasure) {
            errorMessage = "Select a bar first, then extend the selection.";
            return false;
        }

        mu::engraving::Measure* hitMeasure = hit.measure->isMMRest() ? hit.measure->mmRestFirst() : hit.measure;
        if (hitMeasure->tick() < firstMeasure->tick()) {
            firstMeasure = hitMeasure;
        }
        if (hitMeasure->tick() > lastMeasure->tick()) {
            lastMeasure = hit.measure->isMMRest() ? hit.measure->mmRestLast() : hitMeasure;
        }
        ::selectMeasureRange(score, firstMeasure, lastMeasure, staffStart, staffEnd);
        output = makeEditState(score);
        return true;
    }

    bool selectMeasureRange(const int pageIndex,
                            const double startNormalizedX,
                            const double startNormalizedY,
                            const double endNormalizedX,
                            const double endNormalizedY,
                            msr::render::ScoreEditState& output,
                            std::string& errorMessage)
    {
        if (!supportsEditing()) {
            errorMessage = "Editing is unavailable for this score session.";
            return false;
        }

        mu::engraving::Score* score = activeScore();
        mu::engraving::Page* page = pageForIndex(score, pageIndex);
        if (!page) {
            errorMessage = "That page is unavailable in the open score session.";
            return false;
        }

        const mu::engraving::PointF startPoint = pointForNormalizedPagePosition(page, startNormalizedX, startNormalizedY);
        const mu::engraving::PointF endPoint = pointForNormalizedPagePosition(page, endNormalizedX, endNormalizedY);
        const MeasureHit startHit = measureAtPoint(page, startPoint);
        const MeasureHit endHit = measureAtPoint(page, endPoint, true);
        if (!startHit.measure || !endHit.measure) {
            errorMessage = "Drag across measures to select a measure range.";
            return false;
        }

        mu::engraving::Segment* startSegment = chordRestSegmentAtPoint(startHit.measure, startPoint, startHit.staffIdx);
        mu::engraving::Segment* endSegment = chordRestSegmentAtPoint(endHit.measure, endPoint, endHit.staffIdx);
        if (!startSegment || !endSegment) {
            errorMessage = "Drag across notes or rests to select a range.";
            return false;
        }

        const mu::engraving::staff_idx_t staffStart = std::min(startHit.staffIdx, endHit.staffIdx);
        const mu::engraving::staff_idx_t staffEnd = std::max(startHit.staffIdx, endHit.staffIdx) + 1;
        if (!::selectMeasureRange(score, startSegment, endSegment, staffStart, staffEnd)) {
            errorMessage = "Drag across notes or rests to select a range.";
            return false;
        }
        output = makeEditState(score);
        return true;
    }
