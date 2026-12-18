    int staleSelectionItemCount() const
    {
        if (!m_masterScore) {
            return 0;
        }
        int stale = 0;
        for (mu::engraving::Score* score : m_masterScore->scoreList()) {
            stale += ::staleSelectionItemCount(score);
        }
        return stale;
    }

    bool layoutFingerprint(std::vector<std::string>& output, std::string& errorMessage) const
    {
        output.clear();
        const mu::engraving::Score* score = presentationScore();
        if (!score) {
            errorMessage = "The MuseScore render session is no longer available.";
            return false;
        }
        const double unit = score->style().spatium() * 0.1;
        auto rounded = [unit](const double value) {
            return static_cast<long long>(std::llround(value / unit));
        };
        int pageNumber = 0;
        for (const mu::engraving::Page* page : score->pages()) {
            for (const mu::engraving::EngravingItem* item : page->elements()) {
                // Time-tick anchors are drag guides left in the layout; Aria never draws them.
                if (!item || !item->visible() || item->isPage() || item->isTimeTickAnchor()) {
                    continue;
                }
                const mu::engraving::RectF rect = item->pageBoundingRect();
                output.push_back(std::to_string(pageNumber) + " " + item->typeName() + " " + std::to_string(rounded(rect.left()))
                                 + " " + std::to_string(rounded(rect.top())) + " " + std::to_string(rounded(rect.width())));
            }
            ++pageNumber;
        }
        std::sort(output.begin(), output.end());
        return true;
    }

    void appendLayoutBreakMarkersForPage(mu::engraving::Page* scorePage,
                                         msr::render::RenderedPage& page) const
    {
        page.layoutBreakMarkers.clear();
        if (!scorePage || scorePage->width() <= 0.0 || pageDisplayHeight(scorePage) <= 0.0) {
            return;
        }

        const double pageWidth = scorePage->width();
        const double pageHeight = pageDisplayHeight(scorePage);
        auto appendMarker = [&](const std::string& kind, const mu::engraving::RectF& rect) {
            if (kind.empty() || rect.width() <= 0.0 || rect.height() <= 0.0) {
                return;
            }

            msr::render::RenderedPage::LayoutBreakMarker marker;
            marker.kind = kind;
            marker.normalizedX = clampUnitInterval(rect.left() / pageWidth);
            marker.normalizedY = clampUnitInterval(rect.top() / pageHeight);
            marker.normalizedWidth = clampUnitInterval(rect.width() / pageWidth);
            marker.normalizedHeight = clampUnitInterval(rect.height() / pageHeight);
            page.layoutBreakMarkers.push_back(marker);
        };

        for (const mu::engraving::System* system : scorePage->systems()) {
            if (!system) {
                continue;
            }

            for (mu::engraving::MeasureBase* measureBase : system->measures()) {
                if (!measureBase) {
                    continue;
                }

                for (mu::engraving::EngravingItem* item : measureBase->el()) {
                    if (!item || !item->isLayoutBreak()) {
                        continue;
                    }

                    const mu::engraving::LayoutBreak* layoutBreak = mu::engraving::toLayoutBreak(item);
                    const std::string kind = layoutBreakKind(layoutBreak);
                    if (kind.empty()) {
                        continue;
                    }

                    const mu::engraving::RectF rect = layoutBreakMarkerRect(layoutBreak, measureBase);
                    if (rect.width() <= 0.0 || rect.height() <= 0.0) {
                        continue;
                    }

                    appendMarker(kind, rect);
                }
            }

            for (const mu::engraving::SystemLockIndicator* indicator : system->lockIndicators()) {
                appendMarker("systemLock", systemLockMarkerRect(indicator));
            }
        }
    }

    // The page as Aria shows it on screen: the paper, or for a page whose systems run past the
    // paper, the paper extended down to the last staff (pageDisplayHeight).
    muse::SizeF displayPageSizeInch(mu::engraving::Score* score, const int pageIndex) const
    {
        const mu::engraving::Page* scorePage = pageForIndex(score, pageIndex);
        if (!scorePage) {
            return muse::SizeF();
        }
        return muse::SizeF(scorePage->width() / mu::engraving::DPI, pageDisplayHeight(scorePage) / mu::engraving::DPI);
    }

    void paintDisplayPage(muse::draw::Painter& painter,
                          mu::engraving::Score* score,
                          const int pageIndex,
                          const int deviceDpi,
                          const bool printPageBackground) const
    {
        mu::engraving::rendering::IScoreRenderer::ScorePaintOptions options;
        options.fromPage = pageIndex;
        options.toPage = pageIndex;
        options.deviceDpi = deviceDpi;
        options.printPageBackground = printPageBackground;
        options.isSetViewport = true;
        options.isMultiPage = false;
        options.isPrinting = true;

        mu::engraving::Page* scorePage = pageForIndex(score, pageIndex);
        const double displayHeight = pageDisplayHeight(scorePage);
        if (!scorePage || displayHeight <= scorePage->height()) {
            m_scoreRenderer()->paintScore(&painter, score, options);
            return;
        }

        // paintScore clips every page to the paper, which would cut the overflowing staves off
        // again. Paint this one page the way it does, over the taller rect and without that clip.
        const double pageWidth = scorePage->width();
        const mu::engraving::RectF displayRect(0.0, 0.0, pageWidth, displayHeight);
        painter.setAntialiasing(true);
        painter.setViewport(muse::RectF(0.0, 0.0,
                                        std::lrint(pageWidth / mu::engraving::DPI * deviceDpi),
                                        std::lrint(displayHeight / mu::engraving::DPI * deviceDpi)));
        painter.setWindow(mu::engraving::RectF(0.0, 0.0, std::lrint(pageWidth), std::lrint(displayHeight)));

        mu::engraving::MScore::pdfPrinting = true;
        const bool wasPrinting = score->printing();
        score->setPrinting(true);

        if (printPageBackground) {
            painter.fillRect(displayRect, muse::Color::WHITE);
        }
        const std::vector<mu::engraving::EngravingItem*> elements = scorePage->items(displayRect);
        mu::engraving::rendering::score::Paint::paintItems(painter, elements, options);

        score->setPrinting(wasPrinting);
    }

    bool renderPage(const int pageIndex,
                    const int dpi,
                    msr::render::RenderedPage& page,
                    std::string& errorMessage) const
    {
        if (!validateDpi(dpi, errorMessage)) {
            return false;
        }

        if (pageIndex < 0 || pageIndex >= m_totalPageCount) {
            errorMessage = "The requested page range is outside the rendered score.";
            return false;
        }

        if (!m_scoreRenderer()) {
            errorMessage = "The score renderer is unavailable.";
            return false;
        }

        mu::engraving::Score* score = presentationScore();
        if (!score) {
            errorMessage = "The score session is closed.";
            return false;
        }

        const SteadyClock::time_point renderStarted = SteadyClock::now();
        std::cout << "MuseReader render page begin"
                  << " page=" << pageIndex
                  << " dpi=" << dpi
                  << " activeScore=\"" << corruptionScoreLabel(score) << "\""
                  << std::endl;

        const muse::SizeF pageSizeInch = displayPageSizeInch(score, pageIndex);
        const int width = std::lrint(pageSizeInch.width() * dpi);
        const int height = std::lrint(pageSizeInch.height() * dpi);
        if (width <= 0 || height <= 0) {
            errorMessage = "The render core produced an invalid page size.";
            return false;
        }

        page.pageIndex = pageIndex;
        page.pixelWidth = width;
        page.pixelHeight = height;
        page.pngData.clear();
        std::string pdfErrorMessage;
        if (!renderPagePdfData(pageIndex, page.pdfData, pdfErrorMessage)) {
            page.pdfData.clear();
            std::cout << "MuseReader render page PDF fallback"
                      << " page=" << pageIndex
                      << " error=\"" << pdfErrorMessage << "\""
                      << std::endl;

            QImage image(width, height, QImage::Format_ARGB32_Premultiplied);
            image.setDotsPerMeterX(std::lrint((dpi * 1000.0) / mu::engraving::INCH));
            image.setDotsPerMeterY(std::lrint((dpi * 1000.0) / mu::engraving::INCH));
            image.fill(Qt::white);

            muse::draw::Painter painter(&image, "score_render_core");
            paintDisplayPage(painter, score, pageIndex, dpi, false);

            QByteArray pngData;
            QBuffer buffer(&pngData);
            if (!buffer.open(QIODevice::WriteOnly) || !image.save(&buffer, "png")) {
                errorMessage = "The render core could not encode the page as PNG.";
                return false;
            }

            page.pngData.assign(pngData.begin(), pngData.end());
        }
        appendLayoutBreakMarkersForPage(pageForIndex(score, pageIndex), page);
        std::cout << "MuseReader render page end"
                  << " page=" << pageIndex
                  << " pngBytes=" << page.pngData.size()
                  << " pdfBytes=" << page.pdfData.size()
                  << " layoutBreakMarkers=" << page.layoutBreakMarkers.size()
                  << " elapsed=" << elapsedSecondsSince(renderStarted)
                  << "s" << std::endl;
        return true;
    }

    bool renderPagePdfData(const int pageIndex,
                           std::vector<std::uint8_t>& output,
                           std::string& errorMessage) const
    {
        output.clear();
        if (pageIndex < 0 || pageIndex >= m_totalPageCount) {
            errorMessage = "The requested page range is outside the rendered score.";
            return false;
        }

        if (!m_scoreRenderer()) {
            errorMessage = "The score renderer is unavailable.";
            return false;
        }

        mu::engraving::Score* score = presentationScore();
        if (!score) {
            errorMessage = "The score session is closed.";
            return false;
        }

        const muse::SizeF pageSizeInch = displayPageSizeInch(score, pageIndex);
        if (pageSizeInch.width() <= 0.0 || pageSizeInch.height() <= 0.0) {
            errorMessage = "The render core produced an invalid PDF page size.";
            return false;
        }

        QByteArray pdfBytes;
        QBuffer buffer(&pdfBytes);
        if (!buffer.open(QIODevice::WriteOnly)) {
            errorMessage = "The render core could not allocate a PDF page buffer.";
            return false;
        }

        QPdfWriter pdfWriter(&buffer);
        pdfWriter.setResolution(mu::engraving::DPI);
        pdfWriter.setPageMargins(QMarginsF());
        pdfWriter.setPageLayout(QPageLayout(
            QPageSize(QSizeF(pageSizeInch.width(), pageSizeInch.height()), QPageSize::Inch),
            QPageLayout::Orientation::Portrait,
            QMarginsF()));
        pdfWriter.setColorModel(QPdfWriter::ColorModel::Auto);

        muse::draw::Painter painter(&pdfWriter, "score_render_core_page_pdf");
        if (!painter.isActive()) {
            errorMessage = "The render core could not start the PDF page painter.";
            return false;
        }

        paintDisplayPage(painter, score, pageIndex, pdfWriter.logicalDpiX(), true);
        painter.endDraw();

        output.assign(pdfBytes.constData(), pdfBytes.constData() + pdfBytes.size());
        if (output.empty()) {
            errorMessage = "The render core produced an empty PDF page.";
            return false;
        }

        return true;
    }
