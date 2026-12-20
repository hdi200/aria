//
//  ZoomableImageView.swift
//  MuseReaderiOS
//
//

import AVFoundation
import QuartzCore
import SwiftUI
import UIKit

struct ZoomableImageView: UIViewRepresentable {
    let imageData: Data?
    let pdfData: Data?
    let prefersRasterAtRest: Bool
    let contentSize: CGSize
    let displayedPageSize: CGSize
    let playbackHighlight: ScorePlaybackMeasureHighlight?
    /// The selection drawn on the page.
    let selection: ScoreSelectedElement?
    /// The current selection, which auto-scroll follows. It differs from `selection` only while
    /// the page still shows its render from before an edit.
    var focusSelection: ScoreSelectedElement? = nil
    let noteEntryPreview: ScoreNoteEntryPreview?
    let layoutMarkers: [ScoreLayoutMarker]
    @Binding var zoomScale: CGFloat
    @Binding var zoomViewport: ScoreReaderZoomViewport
    var activeNotationAutoScrollRevision = 0
    var activeNotationTopInset: CGFloat = 0
    var activeNotationBottomInset: CGFloat = 0
    var activeNotationViewportHeight: CGFloat = 0
    var activeNotationRevealsOnlyWhenObscured = false
    var pageHorizontalAlignment: ScoreReaderPageHorizontalAlignment = .center
    var centersPageVertically = false
    var restingHorizontalEdgePadding: CGFloat = 0
    var restingTopInset: CGFloat = 0
    var showsPageBoundary = true
    var allowsEditingInteractions = true
    var allowsPlaybackFollow = true
    var allowsPencilInsertionFineTune = false
    var noteEntryPreviewPitchClass: Int? = nil
    var noteEntryPreviewIsRest = false
    var noteEntryPreviewDuration: ScoreNoteDuration = .quarter
    var showsLayoutMarkers = false
    var onTap: ((CGPoint, ScorePageTapInputKind) -> Void)? = nil
    var onSelectedNoteDrag: ((CGPoint) -> Void)? = nil
    var onExpressionEndpointDrag: ((Bool, CGPoint) -> Void)? = nil
    var onSelectedMovableElementDrag: ((CGPoint) -> Void)? = nil
    var onMeasureRangePreview: ((CGPoint, CGPoint) -> Void)? = nil
    var onMeasureRangePreviewEnd: (() -> Void)? = nil
    var onMeasureRangeDrag: ((CGPoint, CGPoint) -> Void)? = nil
    var onPencilInsertionFineTune: ((CGPoint, CGPoint) -> Void)? = nil
    var onPencilHoverPreview: ((CGPoint?) -> Void)? = nil
    var onPencilInteractionStart: (() -> Void)? = nil
    var onPencilDoubleTap: (() -> Void)? = nil
    var onSwipePreviousPage: (() -> Void)? = nil
    var onSwipeNextPage: (() -> Void)? = nil
    var onReadingLongPress: ((CGPoint, CGPoint) -> Void)? = nil
    var onManualScroll: (() -> Void)? = nil
    var annotationStrokes: [ScoreRenderedAnnotationStroke] = []
    var selectedAnnotationStrokeIDs: Set<UUID> = []
    var annotationModeActive = false
    var annotationsVisible = true
    var allowsAnnotationInteraction = false
    var annotationTool: ScoreAnnotationTool = .pen
    var annotationColor: ScoreAnnotationColor = .black
    var annotationWidth: Double = 4
    var onAnnotationInteractionStart: (() -> Void)? = nil
    var onAnnotationStrokeCommit: (([CGPoint]) -> Void)? = nil
    var onAnnotationErase: (([CGPoint]) -> Void)? = nil
    var onAnnotationLasso: ((CGRect) -> Void)? = nil
    var onAnnotationMoveSelection: ((CGPoint) -> Void)? = nil

    func makeCoordinator() -> Coordinator {
        Coordinator(
            zoomScale: $zoomScale,
            zoomViewport: $zoomViewport,
            onTap: onTap,
            onSelectedNoteDrag: onSelectedNoteDrag,
            onExpressionEndpointDrag: onExpressionEndpointDrag,
            onSelectedMovableElementDrag: onSelectedMovableElementDrag,
            onMeasureRangePreview: onMeasureRangePreview,
            onMeasureRangePreviewEnd: onMeasureRangePreviewEnd,
            onMeasureRangeDrag: onMeasureRangeDrag,
            onPencilInsertionFineTune: onPencilInsertionFineTune,
            onPencilHoverPreview: onPencilHoverPreview,
            onPencilInteractionStart: onPencilInteractionStart,
            onPencilDoubleTap: onPencilDoubleTap,
            onSwipePreviousPage: onSwipePreviousPage,
            onSwipeNextPage: onSwipeNextPage,
            onReadingLongPress: onReadingLongPress,
            onManualScroll: onManualScroll
        )
    }

    func makeUIView(context: Context) -> UIScrollView {
        let scrollView = ScorePageZoomScrollView()
        scrollView.delegate = context.coordinator
        scrollView.shouldBeginPagePan = { [weak coordinator = context.coordinator] panGestureRecognizer, scrollView in
            coordinator?.shouldBeginPagePan(panGestureRecognizer, in: scrollView) ?? true
        }
        scrollView.minimumZoomScale = ScoreReaderZoomLimits.minimumScale
        scrollView.maximumZoomScale = 6
        scrollView.bouncesZoom = false
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.backgroundColor = .clear
        scrollView.contentInsetAdjustmentBehavior = .never
        scrollView.panGestureRecognizer.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.direct.rawValue)]

        let containerView = ScorePageZoomContainerView()
        containerView.translatesAutoresizingMaskIntoConstraints = false
        containerView.setShowsPageBoundary(showsPageBoundary)

        let contentView = ScorePageContentView()
        contentView.translatesAutoresizingMaskIntoConstraints = false
        contentView.configure(
            imageData: imageData,
            pdfData: pdfData,
            contentSize: contentSize,
            usesRasterDisplay: prefersRasterAtRest && zoomScale <= 1.01
        )

        let overlayView = ScorePageOverlayView()
        overlayView.translatesAutoresizingMaskIntoConstraints = false
        overlayView.backgroundColor = .clear

        let annotationOverlayView = ScoreAnnotationOverlayView()
        annotationOverlayView.translatesAutoresizingMaskIntoConstraints = false

        containerView.addSubview(contentView)
        containerView.addSubview(overlayView)
        containerView.addSubview(annotationOverlayView)
        scrollView.addSubview(containerView)

        let pageWidthConstraint = containerView.widthAnchor.constraint(equalToConstant: max(displayedPageSize.width, 1))
        let pageHeightConstraint = containerView.heightAnchor.constraint(equalToConstant: max(displayedPageSize.height, 1))
        NSLayoutConstraint.activate([
            containerView.leadingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.leadingAnchor),
            containerView.trailingAnchor.constraint(equalTo: scrollView.contentLayoutGuide.trailingAnchor),
            containerView.topAnchor.constraint(equalTo: scrollView.contentLayoutGuide.topAnchor),
            containerView.bottomAnchor.constraint(equalTo: scrollView.contentLayoutGuide.bottomAnchor),
            pageWidthConstraint,
            pageHeightConstraint,

            contentView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            contentView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
            contentView.topAnchor.constraint(equalTo: containerView.topAnchor),
            contentView.bottomAnchor.constraint(equalTo: containerView.bottomAnchor),

            overlayView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            overlayView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
            overlayView.topAnchor.constraint(equalTo: containerView.topAnchor),
            overlayView.bottomAnchor.constraint(equalTo: containerView.bottomAnchor),
            annotationOverlayView.leadingAnchor.constraint(equalTo: containerView.leadingAnchor),
            annotationOverlayView.trailingAnchor.constraint(equalTo: containerView.trailingAnchor),
            annotationOverlayView.topAnchor.constraint(equalTo: containerView.topAnchor),
            annotationOverlayView.bottomAnchor.constraint(equalTo: containerView.bottomAnchor)
        ])

        let tapGestureRecognizer = ScorePageTapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleTap(_:)))
        tapGestureRecognizer.onPencilInteractionStart = context.coordinator.onPencilInteractionStart
        overlayView.addGestureRecognizer(tapGestureRecognizer)

        // The page overlay cannot receive a touch in the viewport's side margins.
        let marginTap = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleReadingMarginTap(_:)))
        marginTap.delegate = context.coordinator
        marginTap.isEnabled = !allowsEditingInteractions && !annotationModeActive
        scrollView.addGestureRecognizer(marginTap)
        context.coordinator.readingMarginTap = marginTap

        let annotationGestureRecognizer = ScoreAnnotationGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleAnnotationGesture(_:))
        )
        annotationGestureRecognizer.delegate = context.coordinator
        annotationGestureRecognizer.cancelsTouchesInView = true
        overlayView.addGestureRecognizer(annotationGestureRecognizer)
        tapGestureRecognizer.require(toFail: annotationGestureRecognizer)

        let doubleTapGestureRecognizer = UITapGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleReadingDoubleTap(_:)))
        doubleTapGestureRecognizer.numberOfTapsRequired = 2
        doubleTapGestureRecognizer.isEnabled = Self.allowsReadingDoubleTapZoom && !allowsEditingInteractions
        overlayView.addGestureRecognizer(doubleTapGestureRecognizer)
        if Self.allowsReadingDoubleTapZoom {
            tapGestureRecognizer.require(toFail: doubleTapGestureRecognizer)
        }

        let swipeLeftGestureRecognizer = UISwipeGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleReadingSwipe(_:)))
        swipeLeftGestureRecognizer.direction = .left
        swipeLeftGestureRecognizer.isEnabled = !allowsEditingInteractions
        overlayView.addGestureRecognizer(swipeLeftGestureRecognizer)

        let swipeRightGestureRecognizer = UISwipeGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleReadingSwipe(_:)))
        swipeRightGestureRecognizer.direction = .right
        swipeRightGestureRecognizer.isEnabled = !allowsEditingInteractions
        overlayView.addGestureRecognizer(swipeRightGestureRecognizer)

        let readingLongPressGestureRecognizer = UILongPressGestureRecognizer(
            target: context.coordinator,
            action: #selector(Coordinator.handleReadingLongPress(_:))
        )
        readingLongPressGestureRecognizer.minimumPressDuration = 0.45
        readingLongPressGestureRecognizer.allowableMovement = 2_000
        readingLongPressGestureRecognizer.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.direct.rawValue)]
        readingLongPressGestureRecognizer.isEnabled = !allowsEditingInteractions
        overlayView.addGestureRecognizer(readingLongPressGestureRecognizer)

        let noteDragGestureRecognizer = ScorePageLongPressGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handleSelectedNoteDrag(_:)))
        noteDragGestureRecognizer.minimumPressDuration = 0.12
        noteDragGestureRecognizer.allowableMovement = 240
        noteDragGestureRecognizer.delegate = context.coordinator
        noteDragGestureRecognizer.onPencilInteractionStart = context.coordinator.onPencilInteractionStart
        overlayView.addGestureRecognizer(noteDragGestureRecognizer)

        let pencilHoverGestureRecognizer = UIHoverGestureRecognizer(target: context.coordinator, action: #selector(Coordinator.handlePencilHover(_:)))
        pencilHoverGestureRecognizer.allowedTouchTypes = [NSNumber(value: UITouch.TouchType.pencil.rawValue)]
        overlayView.addGestureRecognizer(pencilHoverGestureRecognizer)

        let pencilInteraction = UIPencilInteraction()
        pencilInteraction.delegate = context.coordinator
        overlayView.addInteraction(pencilInteraction)

        context.coordinator.zoomView = containerView
        context.coordinator.pageWidthConstraint = pageWidthConstraint
        context.coordinator.pageHeightConstraint = pageHeightConstraint
        context.coordinator.contentView = contentView
        context.coordinator.overlayView = overlayView
        context.coordinator.annotationOverlayView = annotationOverlayView
        context.coordinator.annotationGestureRecognizer = annotationGestureRecognizer
        context.coordinator.tapGestureRecognizer = tapGestureRecognizer
        context.coordinator.noteDragGestureRecognizer = noteDragGestureRecognizer
        context.coordinator.pencilHoverGestureRecognizer = pencilHoverGestureRecognizer
        context.coordinator.pencilInteraction = pencilInteraction
        context.coordinator.doubleTapGestureRecognizer = doubleTapGestureRecognizer
        context.coordinator.swipeLeftGestureRecognizer = swipeLeftGestureRecognizer
        context.coordinator.swipeRightGestureRecognizer = swipeRightGestureRecognizer
        context.coordinator.readingLongPressGestureRecognizer = readingLongPressGestureRecognizer
        context.coordinator.zoomScrollView = scrollView

        return scrollView
    }

    func updateUIView(_ scrollView: UIScrollView, context: Context) {
        context.coordinator.isApplyingSwiftUIUpdate = true
        defer { context.coordinator.isApplyingSwiftUIUpdate = false }
        context.coordinator.onTap = onTap
        context.coordinator.onSelectedNoteDrag = onSelectedNoteDrag
        context.coordinator.onExpressionEndpointDrag = onExpressionEndpointDrag
        context.coordinator.onSelectedMovableElementDrag = onSelectedMovableElementDrag
        context.coordinator.onMeasureRangePreview = onMeasureRangePreview
        context.coordinator.onMeasureRangePreviewEnd = onMeasureRangePreviewEnd
        context.coordinator.onMeasureRangeDrag = onMeasureRangeDrag
        context.coordinator.onPencilInsertionFineTune = onPencilInsertionFineTune
        context.coordinator.onPencilHoverPreview = onPencilHoverPreview
        context.coordinator.onPencilInteractionStart = onPencilInteractionStart
        context.coordinator.tapGestureRecognizer?.onPencilInteractionStart = onPencilInteractionStart
        context.coordinator.noteDragGestureRecognizer?.onPencilInteractionStart = onPencilInteractionStart
        context.coordinator.allowsPencilInsertionFineTune = allowsPencilInsertionFineTune
        context.coordinator.onPencilDoubleTap = onPencilDoubleTap
        context.coordinator.onSwipePreviousPage = onSwipePreviousPage
        context.coordinator.onSwipeNextPage = onSwipeNextPage
        context.coordinator.onReadingLongPress = onReadingLongPress
        context.coordinator.onManualScroll = onManualScroll
        context.coordinator.onAnnotationInteractionStart = onAnnotationInteractionStart
        context.coordinator.onAnnotationStrokeCommit = onAnnotationStrokeCommit
        context.coordinator.onAnnotationErase = onAnnotationErase
        context.coordinator.onAnnotationLasso = onAnnotationLasso
        context.coordinator.onAnnotationMoveSelection = onAnnotationMoveSelection
        context.coordinator.annotationTool = annotationTool
        context.coordinator.annotationColor = annotationColor
        context.coordinator.annotationWidth = annotationWidth
        context.coordinator.allowsPlaybackFollow = allowsPlaybackFollow
        context.coordinator.noteDragGestureRecognizer?.isEnabled = allowsEditingInteractions
        context.coordinator.pencilHoverGestureRecognizer?.isEnabled = allowsEditingInteractions
        // Leave the Pencil interaction enabled: enabling it installs a hover gesture that
        // hit-tests SwiftUI mid-update and crashes (BUG-033). Gate the double tap instead.
        context.coordinator.allowsPencilDoubleTap = allowsEditingInteractions || annotationModeActive
        context.coordinator.annotationGestureRecognizer?.isEnabled = allowsAnnotationInteraction
        context.coordinator.annotationGestureRecognizer?.allowedTouchTypes = annotationModeActive
            ? [NSNumber(value: UITouch.TouchType.direct.rawValue), NSNumber(value: UITouch.TouchType.pencil.rawValue)]
            : [NSNumber(value: UITouch.TouchType.pencil.rawValue)]
        context.coordinator.tapGestureRecognizer?.isEnabled = !annotationModeActive
        context.coordinator.readingMarginTap?.isEnabled = !allowsEditingInteractions && !annotationModeActive
        context.coordinator.doubleTapGestureRecognizer?.isEnabled = Self.allowsReadingDoubleTapZoom && !allowsEditingInteractions && !annotationModeActive
        context.coordinator.swipeLeftGestureRecognizer?.isEnabled = !allowsEditingInteractions && !annotationModeActive
        context.coordinator.swipeRightGestureRecognizer?.isEnabled = !allowsEditingInteractions && !annotationModeActive
        context.coordinator.readingLongPressGestureRecognizer?.isEnabled = !allowsEditingInteractions && !annotationModeActive
        context.coordinator.activeNotationAutoScrollRevision = activeNotationAutoScrollRevision
        context.coordinator.activeNotationTopInset = activeNotationTopInset
        context.coordinator.activeNotationBottomInset = activeNotationBottomInset
        context.coordinator.activeNotationViewportHeight = activeNotationViewportHeight
        context.coordinator.activeNotationRevealsOnlyWhenObscured = activeNotationRevealsOnlyWhenObscured
        context.coordinator.allowsEditingInteractions = allowsEditingInteractions
        context.coordinator.pageHorizontalAlignment = pageHorizontalAlignment
        context.coordinator.centersPageVertically = centersPageVertically
        context.coordinator.restingHorizontalEdgePadding = restingHorizontalEdgePadding
        context.coordinator.restingTopInset = restingTopInset
        (context.coordinator.zoomView as? ScorePageZoomContainerView)?.setShowsPageBoundary(showsPageBoundary)
        context.coordinator.playbackHighlight = playbackHighlight
        context.coordinator.zoomScale = $zoomScale
        context.coordinator.zoomViewport = $zoomViewport
        context.coordinator.contentView?.configure(
            imageData: imageData,
            pdfData: pdfData,
            contentSize: contentSize,
            usesRasterDisplay: prefersRasterAtRest && zoomScale <= 1.01
        )
        context.coordinator.overlayView?.imageSize = contentSize
        context.coordinator.overlayView?.playbackHighlight = playbackHighlight
        context.coordinator.overlayView?.selection = selection
        context.coordinator.overlayView?.focusSelection = focusSelection ?? selection
        context.coordinator.overlayView?.noteEntryPreview = noteEntryPreview
        context.coordinator.overlayView?.layoutMarkers = layoutMarkers
        context.coordinator.overlayView?.allowsPencilHoverPreview = allowsPencilInsertionFineTune
        context.coordinator.overlayView?.noteEntryPreviewPitchClass = noteEntryPreviewPitchClass
        context.coordinator.overlayView?.noteEntryPreviewIsRest = noteEntryPreviewIsRest
        context.coordinator.overlayView?.noteEntryPreviewDuration = noteEntryPreviewDuration
        context.coordinator.overlayView?.showsLayoutMarkers = showsLayoutMarkers
        context.coordinator.annotationOverlayView?.strokes = annotationStrokes
        context.coordinator.annotationOverlayView?.selectedStrokeIDs = selectedAnnotationStrokeIDs
        context.coordinator.annotationOverlayView?.annotationsVisible = annotationsVisible
        context.coordinator.pageWidthConstraint?.constant = max(displayedPageSize.width, 1)
        context.coordinator.pageHeightConstraint?.constant = max(displayedPageSize.height, 1)
        let clampedZoomScale = min(max(zoomScale, scrollView.minimumZoomScale), scrollView.maximumZoomScale)
        let allowsReadingAtRest = !allowsEditingInteractions && !annotationModeActive && clampedZoomScale <= 1.01
        context.coordinator.swipeLeftGestureRecognizer?.isEnabled = allowsReadingAtRest
        context.coordinator.swipeRightGestureRecognizer?.isEnabled = allowsReadingAtRest
        context.coordinator.readingLongPressGestureRecognizer?.isEnabled = allowsReadingAtRest
        let allowsInnerPanning = clampedZoomScale > 1.01
        let usesActiveNotationFocus = context.coordinator.usesActiveNotationFocus

        scrollView.panGestureRecognizer.minimumNumberOfTouches = annotationModeActive ? 2 : 1
        scrollView.isScrollEnabled = annotationModeActive || allowsInnerPanning || usesActiveNotationFocus

        if !context.coordinator.isUserZooming, abs(scrollView.zoomScale - clampedZoomScale) > 0.01 {
            scrollView.setZoomScale(clampedZoomScale, animated: false)
        }
        scrollView.layoutIfNeeded()
        context.coordinator.updateActiveNotationContentInsets(in: scrollView)
        context.coordinator.scrollActiveNotationIntoViewIfNeeded(in: scrollView)
        context.coordinator.scrollPlaybackIntoViewIfNeeded(in: scrollView)
        context.coordinator.publishViewport(from: scrollView)
    }

    final class Coordinator: NSObject, UIScrollViewDelegate, UIGestureRecognizerDelegate, UIPencilInteractionDelegate {
        var zoomScale: Binding<CGFloat>
        var zoomViewport: Binding<ScoreReaderZoomViewport>
        var onTap: ((CGPoint, ScorePageTapInputKind) -> Void)?
        var onSelectedNoteDrag: ((CGPoint) -> Void)?
        var onExpressionEndpointDrag: ((Bool, CGPoint) -> Void)?
        var onSelectedMovableElementDrag: ((CGPoint) -> Void)?
        var onMeasureRangePreview: ((CGPoint, CGPoint) -> Void)?
        var onMeasureRangePreviewEnd: (() -> Void)?
        var onMeasureRangeDrag: ((CGPoint, CGPoint) -> Void)?
        var onPencilInsertionFineTune: ((CGPoint, CGPoint) -> Void)?
        var onPencilHoverPreview: ((CGPoint?) -> Void)?
        var onPencilInteractionStart: (() -> Void)?
        var onPencilDoubleTap: (() -> Void)?
        var onSwipePreviousPage: (() -> Void)?
        var onSwipeNextPage: (() -> Void)?
        var onReadingLongPress: ((CGPoint, CGPoint) -> Void)?
        var onManualScroll: (() -> Void)?
        var onAnnotationInteractionStart: (() -> Void)?
        var onAnnotationStrokeCommit: (([CGPoint]) -> Void)?
        var onAnnotationErase: (([CGPoint]) -> Void)?
        var onAnnotationLasso: ((CGRect) -> Void)?
        var onAnnotationMoveSelection: ((CGPoint) -> Void)?
        var annotationTool: ScoreAnnotationTool = .pen
        var annotationColor: ScoreAnnotationColor = .black
        var annotationWidth: Double = 4
        var allowsPlaybackFollow = true
        var allowsPencilInsertionFineTune = false
        var allowsPencilDoubleTap = false
        var activeNotationAutoScrollRevision = 0
        var activeNotationTopInset: CGFloat = 0
        var activeNotationBottomInset: CGFloat = 0
        var activeNotationViewportHeight: CGFloat = 0
        var activeNotationRevealsOnlyWhenObscured = false
        var allowsEditingInteractions = true
        var playbackHighlight: ScorePlaybackMeasureHighlight? {
            didSet {
                if playbackHighlight == nil {
                    lastHandledPlaybackRect = nil
                }
            }
        }
        private var lastHandledActiveNotationAutoScrollRevision = 0
        private var lastHandledPlaybackRect: ScoreNormalizedRect?
        private var pendingZoomViewport: ScoreReaderZoomViewport?
        private var isZoomViewportPublishScheduled = false
        /// True while `updateUIView` runs, when SwiftUI state can't be written.
        var isApplyingSwiftUIUpdate = false
        weak var zoomView: UIView?
        var pageWidthConstraint: NSLayoutConstraint?
        var pageHeightConstraint: NSLayoutConstraint?
        weak var contentView: ScorePageContentView?
        weak var overlayView: ScorePageOverlayView?
        weak var annotationOverlayView: ScoreAnnotationOverlayView?
        weak var annotationGestureRecognizer: ScoreAnnotationGestureRecognizer?
        weak var tapGestureRecognizer: ScorePageTapGestureRecognizer?
        weak var readingMarginTap: UITapGestureRecognizer?
        weak var noteDragGestureRecognizer: ScorePageLongPressGestureRecognizer?
        weak var pencilHoverGestureRecognizer: UIHoverGestureRecognizer?
        weak var pencilInteraction: UIPencilInteraction?
        weak var doubleTapGestureRecognizer: UITapGestureRecognizer?
        weak var swipeLeftGestureRecognizer: UISwipeGestureRecognizer?
        weak var swipeRightGestureRecognizer: UISwipeGestureRecognizer?
        weak var readingLongPressGestureRecognizer: UILongPressGestureRecognizer?
        weak var zoomScrollView: UIScrollView?
        var isUserZooming = false
        var pageHorizontalAlignment: ScoreReaderPageHorizontalAlignment = .center
        var centersPageVertically = false
        var restingHorizontalEdgePadding: CGFloat = 0
        var restingTopInset: CGFloat = 0
        private var selectedNoteDragStartPoint: CGPoint?
        private var selectedMovableElementDragStartPoint: CGPoint?
        private var expressionEndpointDragIsStart: Bool?
        private var measureRangeDragStartPoint: CGPoint?
        private var measureRangeDragAnchorFrame: CGRect?
        private var readingLongPressStartPoint: CGPoint?
        private var insertionDragStartPoint: CGPoint?
        private var lastPencilHoverPoint: CGPoint?
        private var annotationMoveStartPoint: CGPoint?
        private var annotationIsMovingSelection = false
        private let pencilHoverPreviewMovementThreshold: CGFloat = 4

        init(
            zoomScale: Binding<CGFloat>,
            zoomViewport: Binding<ScoreReaderZoomViewport>,
            onTap: ((CGPoint, ScorePageTapInputKind) -> Void)? = nil,
            onSelectedNoteDrag: ((CGPoint) -> Void)? = nil,
            onExpressionEndpointDrag: ((Bool, CGPoint) -> Void)? = nil,
            onSelectedMovableElementDrag: ((CGPoint) -> Void)? = nil,
            onMeasureRangePreview: ((CGPoint, CGPoint) -> Void)? = nil,
            onMeasureRangePreviewEnd: (() -> Void)? = nil,
            onMeasureRangeDrag: ((CGPoint, CGPoint) -> Void)? = nil,
            onPencilInsertionFineTune: ((CGPoint, CGPoint) -> Void)? = nil,
            onPencilHoverPreview: ((CGPoint?) -> Void)? = nil,
            onPencilInteractionStart: (() -> Void)? = nil,
            onPencilDoubleTap: (() -> Void)? = nil,
            onSwipePreviousPage: (() -> Void)? = nil,
            onSwipeNextPage: (() -> Void)? = nil,
            onReadingLongPress: ((CGPoint, CGPoint) -> Void)? = nil,
            onManualScroll: (() -> Void)? = nil
        ) {
            self.zoomScale = zoomScale
            self.zoomViewport = zoomViewport
            self.onTap = onTap
            self.onSelectedNoteDrag = onSelectedNoteDrag
            self.onExpressionEndpointDrag = onExpressionEndpointDrag
            self.onSelectedMovableElementDrag = onSelectedMovableElementDrag
            self.onMeasureRangePreview = onMeasureRangePreview
            self.onMeasureRangePreviewEnd = onMeasureRangePreviewEnd
            self.onMeasureRangeDrag = onMeasureRangeDrag
            self.onPencilInsertionFineTune = onPencilInsertionFineTune
            self.onPencilHoverPreview = onPencilHoverPreview
            self.onPencilInteractionStart = onPencilInteractionStart
            self.onPencilDoubleTap = onPencilDoubleTap
            self.onSwipePreviousPage = onSwipePreviousPage
            self.onSwipeNextPage = onSwipeNextPage
            self.onReadingLongPress = onReadingLongPress
            self.onManualScroll = onManualScroll
        }

        func viewForZooming(in scrollView: UIScrollView) -> UIView? {
            zoomView
        }

        func scrollViewWillBeginZooming(_ scrollView: UIScrollView, with view: UIView?) {
            isUserZooming = true
        }

        func scrollViewDidZoom(_ scrollView: UIScrollView) {
            let allowsInnerPanning = scrollView.zoomScale > 1.01
            scrollView.isScrollEnabled = allowsInnerPanning || usesActiveNotationFocus
            updateActiveNotationContentInsets(in: scrollView)
            scrollActiveNotationIntoViewIfNeeded(in: scrollView)
            scrollPlaybackIntoViewIfNeeded(in: scrollView)

            let currentZoomScale = scrollView.zoomScale
            if abs(zoomScale.wrappedValue - currentZoomScale) > 0.01 {
                DispatchQueue.main.async { [zoomScale] in
                    zoomScale.wrappedValue = currentZoomScale
                }
            }
            publishViewport(from: scrollView)
        }

        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            publishViewport(from: scrollView)
        }

        func scrollViewWillBeginDragging(_ scrollView: UIScrollView) {
            onManualScroll?()
        }

        func scrollViewDidEndZooming(_ scrollView: UIScrollView, with view: UIView?, atScale scale: CGFloat) {
            isUserZooming = false
            if abs(zoomScale.wrappedValue - scale) > 0.01 {
                zoomScale.wrappedValue = scale
            }
            publishViewport(from: scrollView)
        }

        func publishViewport(from scrollView: UIScrollView) {
            let origin = zoomView.map {
                CGPoint(
                    x: $0.frame.minX - scrollView.contentOffset.x,
                    y: $0.frame.minY - scrollView.contentOffset.y
                )
            } ?? CGPoint(
                x: -scrollView.contentOffset.x,
                y: -scrollView.contentOffset.y
            )
            let nextViewport = ScoreReaderZoomViewport(
                zoomScale: scrollView.zoomScale,
                contentOrigin: origin,
                contentSize: zoomView?.bounds.size ?? .zero,
                boundsSize: scrollView.bounds.size
            )
            if pendingZoomViewport == nextViewport
                || (pendingZoomViewport == nil && zoomViewport.wrappedValue == nextViewport) {
                return
            }
            // A scroll or zoom by the user: publish now, so the SwiftUI selection buttons move in
            // the same frame as the page instead of trailing it. Inside a SwiftUI update the
            // state can't be written, so that case waits for the next turn of the run loop.
            let isUserMoving = scrollView.isTracking || scrollView.isDragging || scrollView.isDecelerating
                || scrollView.isZooming || scrollView.isZoomBouncing
            if isUserMoving, !isApplyingSwiftUIUpdate, !isZoomViewportPublishScheduled {
                pendingZoomViewport = nil
                zoomViewport.wrappedValue = nextViewport
                return
            }
            pendingZoomViewport = nextViewport
            guard !isZoomViewportPublishScheduled else {
                return
            }

            isZoomViewportPublishScheduled = true
            DispatchQueue.main.async { [weak self] in
                guard let self else {
                    return
                }
                self.isZoomViewportPublishScheduled = false
                guard let latestViewport = self.pendingZoomViewport else {
                    return
                }
                self.pendingZoomViewport = nil
                if self.zoomViewport.wrappedValue != latestViewport {
                    self.zoomViewport.wrappedValue = latestViewport
                }
            }
        }

        func updateActiveNotationContentInsets(in scrollView: UIScrollView) {
            let pageSize = zoomView?.bounds.size ?? .zero
            var nextInset = ScoreReaderZoomLayout.contentInsets(
                viewportSize: scrollView.bounds.size,
                pageSize: pageSize,
                zoomScale: scrollView.zoomScale,
                horizontalAlignment: pageHorizontalAlignment,
                centersVertically: centersPageVertically,
                restingHorizontalEdgePadding: restingHorizontalEdgePadding,
                restingTopInset: restingTopInset
            )
            // Keep extra scroll room in edit mode so programmatic note-entry
            // focus can lift the active bar above the bottom panel.
            if usesActiveNotationFocus {
                nextInset.bottom += max(activeNotationBottomScrollInset(for: scrollView),
                                        playbackBottomScrollInset(for: scrollView))
            }
            if scrollView.contentInset != nextInset {
                scrollView.contentInset = nextInset
                scrollView.scrollIndicatorInsets = nextInset
            }

            // SwiftUI may update the representable repeatedly at 1x. The
            // update path clears contentOffset before recomputing layout, so
            // re-clamp even when the inset values themselves did not change.
            clampContentOffsetIfNeeded(in: scrollView, animated: false)
        }

        private func activeNotationBottomScrollInset(for scrollView: UIScrollView) -> CGFloat {
            guard
                usesActiveNotationFocus,
                let targetFrame = overlayView?.activeNotationFrame
            else {
                return 0
            }

            let scale = scrollView.zoomScale
            let scaledTargetFrame = CGRect(
                x: targetFrame.minX * scale,
                y: targetFrame.minY * scale,
                width: targetFrame.width * scale,
                height: targetFrame.height * scale
            )
            let desiredViewportY = activeNotationDesiredViewportY(in: scrollView)
            let centeredTargetOffsetY = scaledTargetFrame.midY - desiredViewportY
            let visibleViewportHeight = activeNotationVisibleViewportHeight(in: scrollView)
            let safeBottomY = max(activeNotationTopInset + 80, visibleViewportHeight - activeNotationBottomInset - 36)
            let bottomProtectedTargetOffsetY = scaledTargetFrame.maxY - safeBottomY
            let targetOffsetY = max(centeredTargetOffsetY, bottomProtectedTargetOffsetY, 0)
            let naturalMaxOffsetY = max(scrollView.contentSize.height - scrollView.bounds.height, 0)
            return max(0, targetOffsetY - naturalMaxOffsetY + 24)
        }

        private func activeNotationVisibleViewportHeight(in scrollView: UIScrollView) -> CGFloat {
            guard activeNotationViewportHeight > 0 else {
                return scrollView.bounds.height
            }

            return min(scrollView.bounds.height, activeNotationViewportHeight)
        }

        private func activeNotationDesiredViewportY(in scrollView: UIScrollView) -> CGFloat {
            guard usesActiveNotationFocus else {
                return activeNotationVisibleViewportHeight(in: scrollView) * 0.38
            }

            // Center the active bar in the area left visible between the top
            // chrome and the bottom keyboard, matching the outer reader scroll.
            let visibleViewportHeight = activeNotationVisibleViewportHeight(in: scrollView)
            let usableHeight = max(visibleViewportHeight - activeNotationTopInset - activeNotationBottomInset, 80)
            return activeNotationTopInset + usableHeight * 0.5
        }

        private func clampContentOffsetIfNeeded(in scrollView: UIScrollView, animated: Bool) {
            // While the user drags, or the page is still coasting or bouncing back, an offset
            // past the edge is the rubber band; snapping it here made the page jump at the edges.
            guard !scrollView.isTracking, !scrollView.isDragging, !scrollView.isDecelerating else {
                return
            }
            let adjustedInset = scrollView.adjustedContentInset
            let clampedOffset = ScoreReaderZoomLayout.clampedContentOffset(
                scrollView.contentOffset,
                contentSize: scrollView.contentSize,
                viewportSize: scrollView.bounds.size,
                contentInset: adjustedInset
            )

            guard hypot(scrollView.contentOffset.x - clampedOffset.x, scrollView.contentOffset.y - clampedOffset.y) > 1 else {
                return
            }
            scrollView.setContentOffset(clampedOffset, animated: animated)
        }

        func scrollActiveNotationIntoViewIfNeeded(in scrollView: UIScrollView) {
            guard
                activeNotationAutoScrollRevision > lastHandledActiveNotationAutoScrollRevision,
                !isUserZooming,
                let overlayView,
                let targetFrame = overlayView.activeNotationFrame
            else {
                return
            }

            scrollView.layoutIfNeeded()
            guard
                scrollView.bounds.width > 0,
                scrollView.bounds.height > 0,
                scrollView.contentSize.width > 0,
                scrollView.contentSize.height > 0
            else {
                return
            }

            let scale = scrollView.zoomScale
            let scaledTargetFrame = CGRect(
                x: targetFrame.minX * scale,
                y: targetFrame.minY * scale,
                width: targetFrame.width * scale,
                height: targetFrame.height * scale
            )
            if activeNotationRevealsOnlyWhenObscured {
                lastHandledActiveNotationAutoScrollRevision = activeNotationAutoScrollRevision
                nudgeObscuredActiveNotationIntoView(scaledTargetFrame, in: scrollView)
                return
            }
            let desiredViewportY = activeNotationDesiredViewportY(in: scrollView)
            let visibleViewportHeight = activeNotationVisibleViewportHeight(in: scrollView)
            let safeBottomY = max(activeNotationTopInset + 80, visibleViewportHeight - activeNotationBottomInset - 36)
            let centeredTargetOffsetY = scaledTargetFrame.midY - desiredViewportY
            let bottomProtectedTargetOffsetY = scaledTargetFrame.maxY - safeBottomY
            let targetOffset = CGPoint(
                x: scaledTargetFrame.midX - scrollView.bounds.width * 0.5,
                y: max(centeredTargetOffsetY, bottomProtectedTargetOffsetY)
            )
            let adjustedInset = scrollView.adjustedContentInset
            let minOffset = CGPoint(x: -adjustedInset.left, y: -adjustedInset.top)
            let maxOffset = CGPoint(
                x: max(scrollView.contentSize.width - scrollView.bounds.width + adjustedInset.right, minOffset.x),
                y: max(scrollView.contentSize.height - scrollView.bounds.height + adjustedInset.bottom, minOffset.y)
            )
            let clampedOffset = CGPoint(
                x: min(max(targetOffset.x, minOffset.x), maxOffset.x),
                y: min(max(targetOffset.y, minOffset.y), maxOffset.y)
            )
            lastHandledActiveNotationAutoScrollRevision = activeNotationAutoScrollRevision
            guard hypot(scrollView.contentOffset.x - clampedOffset.x, scrollView.contentOffset.y - clampedOffset.y) > 4 else {
                return
            }
            scrollView.setContentOffset(clampedOffset, animated: true)
        }

        func scrollPlaybackIntoViewIfNeeded(in scrollView: UIScrollView) {
            if followsPlaybackAbovePanel {
                followPlaybackAbovePanel(in: scrollView)
                return
            }
            guard
                scrollView.zoomScale > 1.01,
                allowsPlaybackFollow,
                !isUserZooming,
                !scrollView.isTracking,
                !scrollView.isDragging,
                !scrollView.isDecelerating,
                let playbackHighlight,
                playbackHighlight.normalizedRect != lastHandledPlaybackRect,
                let targetFrame = overlayView?.playbackFrame
            else {
                return
            }

            scrollView.layoutIfNeeded()
            guard
                scrollView.bounds.width > 0,
                scrollView.bounds.height > 0,
                scrollView.contentSize.width > 0,
                scrollView.contentSize.height > 0
            else {
                return
            }

            let scale = scrollView.zoomScale
            let scaledTargetFrame = CGRect(
                x: targetFrame.minX * scale,
                y: targetFrame.minY * scale,
                width: targetFrame.width * scale,
                height: targetFrame.height * scale
            )
            let visibleBounds = CGRect(origin: scrollView.contentOffset, size: scrollView.bounds.size)
            let safeViewport = visibleBounds.insetBy(
                dx: min(visibleBounds.width * 0.16, 84),
                dy: min(visibleBounds.height * 0.18, 110)
            )

            lastHandledPlaybackRect = playbackHighlight.normalizedRect
            let targetCenter = CGPoint(x: scaledTargetFrame.midX, y: scaledTargetFrame.midY)
            guard !safeViewport.contains(targetCenter) else {
                return
            }

            let targetOffset = CGPoint(
                x: scaledTargetFrame.midX - scrollView.bounds.width * 0.5,
                y: scaledTargetFrame.midY - scrollView.bounds.height * 0.42
            )
            let adjustedInset = scrollView.adjustedContentInset
            let minOffset = CGPoint(x: -adjustedInset.left, y: -adjustedInset.top)
            let maxOffset = CGPoint(
                x: max(scrollView.contentSize.width - scrollView.bounds.width + adjustedInset.right, minOffset.x),
                y: max(scrollView.contentSize.height - scrollView.bounds.height + adjustedInset.bottom, minOffset.y)
            )
            let clampedOffset = CGPoint(
                x: min(max(targetOffset.x, minOffset.x), maxOffset.x),
                y: min(max(targetOffset.y, minOffset.y), maxOffset.y)
            )

            guard hypot(scrollView.contentOffset.x - clampedOffset.x, scrollView.contentOffset.y - clampedOffset.y) > 4 else {
                return
            }
            scrollView.setContentOffset(clampedOffset, animated: true)
        }

        /// Editing with the edit panel open: playback is followed here, in screen terms, so the
        /// playing bar stays in the free area above the panel (IOS-037/038). Each edit page sits in
        /// a screen-tall frame, so the page list can't do this by itself.
        private var followsPlaybackAbovePanel: Bool {
            allowsEditingInteractions && usesActiveNotationFocus
        }

        private func playbackFrameOnScreen(in scrollView: UIScrollView) -> (scaled: CGRect, screen: CGRect)? {
            guard let targetFrame = overlayView?.playbackFrame, scrollView.window != nil else {
                return nil
            }
            let scale = scrollView.zoomScale
            let scaled = CGRect(x: targetFrame.minX * scale, y: targetFrame.minY * scale,
                                width: targetFrame.width * scale, height: targetFrame.height * scale)
            return (scaled, scrollView.convert(scaled, to: nil))
        }

        /// The screen band between the top chrome and the edit panel.
        private func freeScreenBand(in scrollView: UIScrollView) -> (top: CGFloat, bottom: CGFloat)? {
            guard let window = scrollView.window else {
                return nil
            }
            let top = activeNotationTopInset + 8
            let bottom = window.bounds.height - activeNotationBottomInset - 12
            return bottom - top > 80 ? (top, bottom) : nil
        }

        /// How far down the page has to be able to move for the playing bar to reach the middle of
        /// the free band; added to the bottom inset while playback is followed.
        private func playbackBottomScrollInset(for scrollView: UIScrollView) -> CGFloat {
            guard
                followsPlaybackAbovePanel,
                allowsPlaybackFollow,
                playbackHighlight != nil,
                let target = playbackFrameOnScreen(in: scrollView),
                let band = freeScreenBand(in: scrollView)
            else {
                return 0
            }
            let desiredCenterY = (band.top + band.bottom) * 0.5
            let targetOffsetY = scrollView.contentOffset.y + (target.screen.midY - desiredCenterY)
            let naturalMaxOffsetY = max(scrollView.contentSize.height - scrollView.bounds.height, 0)
            return max(0, targetOffsetY - naturalMaxOffsetY + 24)
        }

        private func followPlaybackAbovePanel(in scrollView: UIScrollView) {
            guard
                allowsPlaybackFollow,
                !isUserZooming,
                !scrollView.isTracking,
                !scrollView.isDragging,
                !scrollView.isDecelerating,
                let playbackHighlight,
                playbackHighlight.normalizedRect != lastHandledPlaybackRect,
                let target = playbackFrameOnScreen(in: scrollView),
                let band = freeScreenBand(in: scrollView)
            else {
                return
            }
            lastHandledPlaybackRect = playbackHighlight.normalizedRect
            // Leave the page alone while the playing bar is comfortably inside the band; once it
            // nears the panel (or the top), bring it back to the middle. Zoomed in (phones), also
            // keep it inside the screen's width.
            let margin = min((band.bottom - band.top) * 0.15, 90)
            let needsVertical = target.screen.minY < band.top || target.screen.maxY > band.bottom - margin
            let visibleMinX = scrollView.contentOffset.x
            let visibleMaxX = visibleMinX + scrollView.bounds.width
            let sideMargin = min(scrollView.bounds.width * 0.12, 60)
            let needsHorizontal = target.scaled.minX < visibleMinX + sideMargin * 0.25
                || target.scaled.maxX > visibleMaxX - sideMargin
            guard needsVertical || needsHorizontal else {
                return
            }
            let desiredCenterY = (band.top + band.bottom) * 0.5
            let adjustedInset = scrollView.adjustedContentInset
            let minOffsetY = -adjustedInset.top
            let maxOffsetY = max(scrollView.contentSize.height - scrollView.bounds.height + adjustedInset.bottom, minOffsetY)
            let minOffsetX = -adjustedInset.left
            let maxOffsetX = max(scrollView.contentSize.width - scrollView.bounds.width + adjustedInset.right, minOffsetX)
            let targetY = needsVertical
                ? min(max(scrollView.contentOffset.y + target.screen.midY - desiredCenterY, minOffsetY), maxOffsetY)
                : scrollView.contentOffset.y
            // Put the playing bar near the left so the bars after it are in view.
            let targetX = needsHorizontal
                ? min(max(target.scaled.minX - sideMargin, minOffsetX), maxOffsetX)
                : scrollView.contentOffset.x
            guard abs(targetY - scrollView.contentOffset.y) > 4 || abs(targetX - scrollView.contentOffset.x) > 4 else {
                return
            }
            scrollView.setContentOffset(CGPoint(x: targetX, y: targetY), animated: true)
        }

        /// Moves the page only as far as needed to show a bar hidden under the bottom
        /// panel or the top chrome; a bar already in view stays where it is.
        private func nudgeObscuredActiveNotationIntoView(_ scaledTargetFrame: CGRect, in scrollView: UIScrollView) {
            guard let window = scrollView.window else {
                return
            }

            // The page list may be scrolled too, so compare on screen, not inside the page.
            let frameOnScreen = scrollView.convert(scaledTargetFrame, to: nil)
            let topLimit = activeNotationTopInset + 8
            let bottomLimit = window.bounds.height - activeNotationBottomInset - 12
            var deltaY: CGFloat = 0
            if frameOnScreen.maxY > bottomLimit {
                // A bar taller than the free area keeps its top in view.
                deltaY = min(frameOnScreen.maxY - bottomLimit, max(frameOnScreen.minY - topLimit, 0))
            } else if frameOnScreen.minY < topLimit {
                deltaY = frameOnScreen.minY - topLimit
            }
            guard abs(deltaY) > 4 else {
                return
            }

            let adjustedInset = scrollView.adjustedContentInset
            let minOffsetY = -adjustedInset.top
            let maxOffsetY = max(scrollView.contentSize.height - scrollView.bounds.height + adjustedInset.bottom, minOffsetY)
            let targetY = min(max(scrollView.contentOffset.y + deltaY, minOffsetY), maxOffsetY)
            guard abs(targetY - scrollView.contentOffset.y) > 4 else {
                return
            }
            scrollView.setContentOffset(CGPoint(x: scrollView.contentOffset.x, y: targetY), animated: true)
        }

        var usesActiveNotationFocus: Bool {
            activeNotationTopInset > 0 || activeNotationBottomInset > 0
        }

        @objc
        func handleTap(_ gestureRecognizer: ScorePageTapGestureRecognizer) {
            guard
                let overlayView
            else {
                return
            }

            let pagePoint = gestureRecognizer.pageLocation(in: overlayView)
            guard let normalizedPoint = overlayView.normalizedLayoutMarkerTapPoint(at: pagePoint)
                ?? overlayView.normalizedPoint(at: pagePoint)
                // Reading: a tap in the margin beside the page turns the page (BUG-012); its
                // point lies left of 0 or right of 1, which View mode's tap zones handle.
                ?? (allowsEditingInteractions ? nil : overlayView.normalizedPoint(at: pagePoint, clampedToImage: false))
            else {
                return
            }

            onTap?(normalizedPoint, gestureRecognizer.inputKind)
        }

        @objc
        func handleReadingMarginTap(_ gestureRecognizer: UITapGestureRecognizer) {
            guard let overlayView,
                  let point = overlayView.normalizedPoint(at: gestureRecognizer.location(in: overlayView), clampedToImage: false)
            else { return }
            onTap?(point, .direct)
        }

        @objc
        func handleReadingDoubleTap(_ gestureRecognizer: UITapGestureRecognizer) {
            guard let scrollView = zoomScrollView, let zoomView else {
                return
            }
            if scrollView.zoomScale > 1.01 {
                scrollView.setZoomScale(1, animated: true)
                zoomScale.wrappedValue = 1
                return
            }

            let targetScale = min(max(2, scrollView.minimumZoomScale), scrollView.maximumZoomScale)
            let point = gestureRecognizer.location(in: zoomView)
            let zoomRect = CGRect(
                x: point.x - scrollView.bounds.width / targetScale / 2,
                y: point.y - scrollView.bounds.height / targetScale / 2,
                width: scrollView.bounds.width / targetScale,
                height: scrollView.bounds.height / targetScale
            )
            scrollView.zoom(to: zoomRect, animated: true)
            zoomScale.wrappedValue = targetScale
        }

        @objc
        func handleReadingSwipe(_ gestureRecognizer: UISwipeGestureRecognizer) {
            guard let scrollView = zoomScrollView, scrollView.zoomScale <= 1.01 else {
                return
            }
            if gestureRecognizer.direction == .left {
                onSwipeNextPage?()
            } else if gestureRecognizer.direction == .right {
                onSwipePreviousPage?()
            }
        }

        @objc
        func handleReadingLongPress(_ gestureRecognizer: UILongPressGestureRecognizer) {
            guard let overlayView else {
                return
            }

            switch gestureRecognizer.state {
            case .began:
                guard
                    let scrollView = zoomScrollView,
                    scrollView.zoomScale <= 1.01,
                    // Anywhere on the page, including the page-turn edges: a hold
                    // never turns the page, so it can't take a tap's place there.
                    let normalizedPoint = overlayView.normalizedPoint(
                        at: gestureRecognizer.location(in: overlayView)
                    )
                else {
                    readingLongPressStartPoint = nil
                    return
                }

                readingLongPressStartPoint = normalizedPoint
                onReadingLongPress?(normalizedPoint, normalizedPoint)

            case .changed, .ended:
                guard
                    let startPoint = readingLongPressStartPoint,
                    let normalizedPoint = overlayView.normalizedPoint(
                        at: gestureRecognizer.location(in: overlayView)
                    )
                else {
                    if gestureRecognizer.state == .ended {
                        readingLongPressStartPoint = nil
                    }
                    return
                }

                onReadingLongPress?(startPoint, normalizedPoint)
                if gestureRecognizer.state == .ended {
                    readingLongPressStartPoint = nil
                }

            case .cancelled, .failed:
                readingLongPressStartPoint = nil

            default:
                break
            }
        }

        @objc
        func handleSelectedNoteDrag(_ gestureRecognizer: ScorePageLongPressGestureRecognizer) {
            guard let overlayView else {
                return
            }

            let point = gestureRecognizer.pageLocation(in: overlayView)
            switch gestureRecognizer.state {
            case .began:
                let startPoint = gestureRecognizer.initialPageLocation(in: overlayView)
                if gestureRecognizer.inputKind == .pencil {
                    onPencilInteractionStart?()
                }
                if allowsPencilInsertionFineTune && gestureRecognizer.inputKind == .pencil {
                    selectedNoteDragStartPoint = nil
                    selectedMovableElementDragStartPoint = nil
                    expressionEndpointDragIsStart = nil
                    measureRangeDragStartPoint = nil
                    measureRangeDragAnchorFrame = nil
                    insertionDragStartPoint = startPoint
                    overlayView.updateInsertionFineTune(at: point)
                    onPencilHoverPreview?(overlayView.normalizedPoint(at: point))
                } else if allowsPencilInsertionFineTune {
                    selectedNoteDragStartPoint = nil
                    selectedMovableElementDragStartPoint = nil
                    expressionEndpointDragIsStart = nil
                    measureRangeDragStartPoint = startPoint
                    measureRangeDragAnchorFrame = overlayView.measureRangeDragAnchorFrame(at: startPoint)
                    insertionDragStartPoint = nil
                } else if overlayView.containsSelectedNote(at: startPoint) {
                    selectedNoteDragStartPoint = startPoint
                    selectedMovableElementDragStartPoint = nil
                    expressionEndpointDragIsStart = nil
                    measureRangeDragStartPoint = nil
                    measureRangeDragAnchorFrame = nil
                    insertionDragStartPoint = nil
                    overlayView.updateSelectedNoteDrag(startPoint: startPoint, currentPoint: point)
                } else if overlayView.containsSelectedMovableElement(at: startPoint) {
                    selectedNoteDragStartPoint = nil
                    selectedMovableElementDragStartPoint = startPoint
                    expressionEndpointDragIsStart = nil
                    measureRangeDragStartPoint = nil
                    measureRangeDragAnchorFrame = nil
                    insertionDragStartPoint = nil
                    overlayView.updateSelectedMovableElementDrag(startPoint: startPoint, currentPoint: point)
                } else if let endpointIsStart = overlayView.expressionEndpoint(at: startPoint) {
                    selectedNoteDragStartPoint = nil
                    selectedMovableElementDragStartPoint = nil
                    expressionEndpointDragIsStart = endpointIsStart
                    measureRangeDragStartPoint = nil
                    measureRangeDragAnchorFrame = nil
                    insertionDragStartPoint = nil
                    overlayView.updateExpressionEndpointDragPreview(start: endpointIsStart, at: point)
                } else {
                    selectedNoteDragStartPoint = nil
                    selectedMovableElementDragStartPoint = nil
                    expressionEndpointDragIsStart = nil
                    measureRangeDragStartPoint = startPoint
                    measureRangeDragAnchorFrame = overlayView.measureRangeDragAnchorFrame(at: startPoint)
                    insertionDragStartPoint = nil
                }

            case .changed:
                if let selectedNoteDragStartPoint {
                    overlayView.updateSelectedNoteDrag(startPoint: selectedNoteDragStartPoint, currentPoint: point)
                } else if let selectedMovableElementDragStartPoint {
                    overlayView.updateSelectedMovableElementDrag(startPoint: selectedMovableElementDragStartPoint, currentPoint: point)
                } else if let expressionEndpointDragIsStart {
                    overlayView.updateExpressionEndpointDragPreview(start: expressionEndpointDragIsStart, at: point)
                } else if insertionDragStartPoint != nil {
                    overlayView.updateInsertionFineTune(at: point)
                    onPencilHoverPreview?(overlayView.normalizedPoint(at: point))
                } else if let measureRangeDragStartPoint,
                          let startPoint = overlayView.normalizedMeasureRangeDragStartPoint(
                            from: measureRangeDragStartPoint,
                            to: point,
                            anchorFrame: measureRangeDragAnchorFrame
                          ),
                          let endPoint = overlayView.normalizedPoint(at: point) {
                    overlayView.updateMeasureRangeDragPreview(startNormalizedPoint: startPoint, endPoint: point)
                    onMeasureRangePreview?(startPoint, endPoint)
                }

            case .ended:
                if let selectedNoteDragStartPoint {
                    let dropPoint = overlayView.selectedNoteDragDropPoint(startPoint: selectedNoteDragStartPoint, currentPoint: point)
                    self.selectedNoteDragStartPoint = nil
                    overlayView.clearSelectedNoteDrag()
                    if let dropPoint {
                        onSelectedNoteDrag?(dropPoint)
                    }
                } else if let selectedMovableElementDragStartPoint {
                    let dropPoint = overlayView.selectedMovableElementDragDropPoint(startPoint: selectedMovableElementDragStartPoint, currentPoint: point)
                    self.selectedMovableElementDragStartPoint = nil
                    overlayView.clearSelectedMovableElementDrag()
                    if let dropPoint {
                        onSelectedMovableElementDrag?(dropPoint)
                    }
                } else if let expressionEndpointDragIsStart {
                    self.expressionEndpointDragIsStart = nil
                    let dropPoint = overlayView.expressionEndpointDropPoint(at: point)
                    overlayView.clearExpressionEndpointDragPreview()
                    if let dropPoint {
                        onExpressionEndpointDrag?(expressionEndpointDragIsStart, dropPoint)
                    }
                } else if let insertionDragStartPoint {
                    self.insertionDragStartPoint = nil
                    let startPoint = overlayView.insertionFineTuneDropPoint(at: insertionDragStartPoint)
                    let dropPoint = overlayView.insertionFineTuneDropPoint(at: point)
                    overlayView.clearInsertionFineTune()
                    onPencilHoverPreview?(nil)
                    if let startPoint, let dropPoint {
                        onPencilInsertionFineTune?(startPoint, dropPoint)
                    }
                } else if let measureRangeDragStartPoint {
                    self.measureRangeDragStartPoint = nil
                    let startPoint = overlayView.normalizedMeasureRangeDragStartPoint(
                        from: measureRangeDragStartPoint,
                        to: point,
                        anchorFrame: measureRangeDragAnchorFrame
                    )
                    measureRangeDragAnchorFrame = nil
                    let endPoint = overlayView.normalizedPoint(at: point)
                    if let startPoint, let endPoint {
                        onMeasureRangeDrag?(startPoint, endPoint)
                    } else {
                        onMeasureRangePreviewEnd?()
                    }
                    overlayView.clearMeasureRangeDragPreview()
                }

            case .cancelled, .failed:
                selectedNoteDragStartPoint = nil
                selectedMovableElementDragStartPoint = nil
                expressionEndpointDragIsStart = nil
                measureRangeDragStartPoint = nil
                measureRangeDragAnchorFrame = nil
                insertionDragStartPoint = nil
                lastPencilHoverPoint = nil
                overlayView.clearSelectedNoteDrag()
                overlayView.clearSelectedMovableElementDrag()
                overlayView.clearExpressionEndpointDragPreview()
                overlayView.clearInsertionFineTune()
                overlayView.clearMeasureRangeDragPreview()
                onMeasureRangePreviewEnd?()
                onPencilHoverPreview?(nil)

            default:
                break
            }
        }

        @objc
        func handlePencilHover(_ gestureRecognizer: UIHoverGestureRecognizer) {
            guard let overlayView else {
                return
            }

            let point = gestureRecognizer.location(in: overlayView)
            switch gestureRecognizer.state {
            case .began, .changed:
                onPencilInteractionStart?()
                if let lastPencilHoverPoint,
                   hypot(point.x - lastPencilHoverPoint.x, point.y - lastPencilHoverPoint.y) < pencilHoverPreviewMovementThreshold {
                    return
                }
                lastPencilHoverPoint = point
                overlayView.updatePencilHoverPreview(at: point)
                onPencilHoverPreview?(overlayView.normalizedPoint(at: point))
            case .ended, .cancelled, .failed:
                lastPencilHoverPoint = nil
                overlayView.clearPencilHoverPreview()
                onPencilHoverPreview?(nil)
            default:
                break
            }
        }

        @objc
        func handleAnnotationGesture(_ gestureRecognizer: ScoreAnnotationGestureRecognizer) {
            guard let overlayView, let annotationOverlayView else { return }
            let normalizedPoints = gestureRecognizer.locations.compactMap { overlayView.normalizedPoint(at: $0) }
            guard !normalizedPoints.isEmpty else {
                if gestureRecognizer.state == .ended || gestureRecognizer.state == .cancelled || gestureRecognizer.state == .failed {
                    annotationOverlayView.clearPreview()
                }
                return
            }

            switch gestureRecognizer.state {
            case .began:
                onAnnotationInteractionStart?()
                annotationMoveStartPoint = normalizedPoints.first
                if annotationTool == .lasso,
                   let selectionBounds = annotationOverlayView.normalizedSelectionBounds,
                   let firstLocation = gestureRecognizer.locations.first,
                   selectionBounds.insetBy(dx: -14, dy: -14).contains(firstLocation) {
                    annotationIsMovingSelection = true
                } else {
                    annotationIsMovingSelection = false
                }
                updateAnnotationPreview(with: normalizedPoints)

            case .changed:
                updateAnnotationPreview(with: normalizedPoints)

            case .ended:
                if annotationTool == .lasso {
                    if annotationIsMovingSelection,
                       let start = annotationMoveStartPoint,
                       let end = normalizedPoints.last {
                        onAnnotationMoveSelection?(CGPoint(x: end.x - start.x, y: end.y - start.y))
                    } else if let first = normalizedPoints.first, let last = normalizedPoints.last {
                        onAnnotationLasso?(
                            CGRect(
                                x: min(first.x, last.x),
                                y: min(first.y, last.y),
                                width: abs(last.x - first.x),
                                height: abs(last.y - first.y)
                            )
                        )
                    }
                } else if annotationTool == .eraser {
                    onAnnotationErase?(normalizedPoints)
                } else {
                    onAnnotationStrokeCommit?(normalizedPoints)
                }
                annotationOverlayView.clearPreview()
                annotationMoveStartPoint = nil
                annotationIsMovingSelection = false

            case .cancelled, .failed:
                annotationOverlayView.clearPreview()
                annotationMoveStartPoint = nil
                annotationIsMovingSelection = false

            default:
                break
            }
        }

        private func updateAnnotationPreview(with normalizedPoints: [CGPoint]) {
            guard let annotationOverlayView else { return }
            let translation: CGPoint
            if annotationIsMovingSelection,
               let start = annotationMoveStartPoint,
               let end = normalizedPoints.last {
                translation = CGPoint(x: end.x - start.x, y: end.y - start.y)
            } else {
                translation = .zero
            }
            annotationOverlayView.setPreview(
                tool: annotationIsMovingSelection ? nil : annotationTool,
                color: annotationColor.rgba,
                width: annotationTool.lineWidth(forPaletteWidth: annotationWidth),
                points: normalizedPoints,
                selectionTranslation: translation
            )
        }

        func shouldBeginPagePan(_ panGestureRecognizer: UIPanGestureRecognizer, in scrollView: UIScrollView) -> Bool {
            guard usesActiveNotationFocus, scrollView.zoomScale <= 1.01 else {
                return true
            }
            let velocity = panGestureRecognizer.velocity(in: scrollView)
            guard abs(velocity.y) > abs(velocity.x) else {
                return true
            }

            // At zoomed-out note-entry scale, the inner scroll view is only for
            // manually pulling earlier content back into view. Upward page drags
            // should remain positional so they do not fight automatic focus.
            return velocity.y > 0
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
            guard gestureRecognizer === readingMarginTap else { return true }
            guard let overlayView,
                  let point = overlayView.normalizedPoint(at: touch.location(in: overlayView), clampedToImage: false)
            else { return false }
            return point.x < 0 || point.x > 1
        }

        func gestureRecognizer(_ gestureRecognizer: UIGestureRecognizer, shouldRecognizeSimultaneouslyWith otherGestureRecognizer: UIGestureRecognizer) -> Bool {
            guard gestureRecognizer === annotationGestureRecognizer || otherGestureRecognizer === annotationGestureRecognizer else {
                return false
            }
            let companion = gestureRecognizer === annotationGestureRecognizer ? otherGestureRecognizer : gestureRecognizer
            return companion === zoomScrollView?.panGestureRecognizer || companion === zoomScrollView?.pinchGestureRecognizer
        }

        func pencilInteractionDidTap(_ interaction: UIPencilInteraction) {
            guard allowsPencilDoubleTap else { return }
            onPencilDoubleTap?()
        }
    }

    private static var allowsReadingDoubleTapZoom: Bool {
        ScoreReaderReadingGesturePolicy.allowsDoubleTapZoom
    }
}

final class ScorePageContentView: UIView {
    private let imageView = UIImageView()
    private let pdfView = ScorePagePDFTileView()
    private var currentImageData: Data?
    /// The paper the shown page image was drawn on (Settings > Score Paper, display only).
    private var imagePaper = ScorePaperStyle.white

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: ScorePageContentView, _) in
            view.applyPaper()
        }
        NotificationCenter.default.addObserver(
            self, selector: #selector(applyPaper), name: AriaScorePaper.didChangeNotification, object: nil)

        imageView.contentMode = .scaleAspectFit
        imageView.backgroundColor = .clear

        pdfView.isHidden = true

        addSubview(imageView)
        addSubview(pdfView)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        imageView.frame = bounds
        pdfView.frame = bounds
    }

    func configure(imageData: Data?, pdfData: Data?, contentSize: CGSize, usesRasterDisplay: Bool) {
        let paper = AriaScorePaper.style(for: traitCollection)
        if currentImageData != imageData || imagePaper != paper {
            currentImageData = imageData
            updatePageImage(on: paper)
        }
        pdfView.setPaper(paper)
        let validContentSize = CGSize(
            width: max(contentSize.width, 1),
            height: max(contentSize.height, 1)
        )

        let hasPDF: Bool
        if let pdfData, !pdfData.isEmpty {
            hasPDF = pdfView.configure(pdfData: pdfData, contentSize: validContentSize)
        } else {
            pdfView.clear()
            hasPDF = false
        }

        if usesRasterDisplay, imageView.image != nil {
            pdfView.isHidden = true
            imageView.isHidden = false
        } else if hasPDF {
            pdfView.isHidden = false
            imageView.isHidden = true
        } else if imageView.image != nil {
            pdfView.clear()
            pdfView.isHidden = true
            imageView.isHidden = false
        } else {
            pdfView.clear()
            pdfView.isHidden = true
            imageView.isHidden = true
        }
    }

    private func updatePageImage(on paper: ScorePaperStyle) {
        let image = currentImageData.flatMap(UIImage.init(data:))
        imageView.image = image.map { ScorePageTinting.image($0, on: paper) }
        imagePaper = paper
    }

    @objc private func applyPaper() {
        let paper = AriaScorePaper.style(for: traitCollection)
        if imagePaper != paper {
            updatePageImage(on: paper)
        }
        pdfView.setPaper(paper)
    }
}

/// The PDF page a CATiledLayer view draws. The layer draws tiles on background threads while
/// the main thread swaps in a newly rendered page, and a CGPDFPage does not keep its document
/// alive: drawing a page whose document was just released crashed (seen when edits came
/// quickly). A draw takes the document and page together under the lock and holds both until
/// it ends.
nonisolated private final class TiledPDFPageSource: @unchecked Sendable {
    struct Snapshot {
        let document: CGPDFDocument
        let page: CGPDFPage
        let contentSize: CGSize
        let paper: ScorePaperStyle
    }

    private let lock = NSLock()
    private var document: CGPDFDocument?
    private var page: CGPDFPage?
    private var contentSize = CGSize(width: 1, height: 1)
    private var paper = ScorePaperStyle.white

    /// Returns true when the value changed.
    func setPaper(_ newPaper: ScorePaperStyle) -> Bool {
        lock.lock()
        defer { lock.unlock() }
        guard paper != newPaper else { return false }
        paper = newPaper
        return true
    }

    func set(document: CGPDFDocument?, page: CGPDFPage?) {
        lock.lock()
        self.document = document
        self.page = page
        lock.unlock()
    }

    func setContentSize(_ size: CGSize) {
        lock.lock()
        contentSize = size
        lock.unlock()
    }

    var hasPage: Bool {
        lock.lock()
        defer { lock.unlock() }
        return page != nil
    }

    func snapshot() -> Snapshot? {
        lock.lock()
        defer { lock.unlock() }
        guard let document, let page else {
            return nil
        }
        return Snapshot(document: document, page: page, contentSize: contentSize, paper: paper)
    }
}

/// A tiled layer whose tiles appear at once. With the default quarter-second fade, a page
/// redrawn after an edit cross-faded tile by tile, so for a moment parts of the page showed
/// the old layout and parts the new one, and notes looked doubled or shifted at tile edges.
final class ScoreUnfadedTiledLayer: CATiledLayer {
    override class func fadeDuration() -> CFTimeInterval {
        0
    }
}

final class ScorePagePDFTileView: UIView {
    private var currentPDFData: Data?
    private let pdfSource = TiledPDFPageSource()
    private var contentSize = CGSize(width: 1, height: 1)
    private var lastViewportSize = CGSize.zero

    override class var layerClass: AnyClass {
        ScoreUnfadedTiledLayer.self
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .white
        isOpaque = true
        contentScaleFactor = UIScreen.main.scale

        if let tiledLayer = layer as? CATiledLayer {
            tiledLayer.levelsOfDetail = 4
            tiledLayer.levelsOfDetailBias = 4
            tiledLayer.tileSize = CGSize(width: 512, height: 512)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        guard bounds.size != lastViewportSize else {
            return
        }

        lastViewportSize = bounds.size
        // The SwiftUI surface is recreated for viewport changes. This redraw is
        // a second line of defense for UIKit-only bounds changes within a surface.
        layer.setNeedsDisplay()
    }

    /// Tiles draw the page tinted, or inverted for black paper (display only).
    func setPaper(_ paper: ScorePaperStyle) {
        guard pdfSource.setPaper(paper) else { return }
        backgroundColor = paper.uiColor
        setNeedsDisplay()
    }

    func configure(pdfData: Data, contentSize: CGSize) -> Bool {
        let validContentSize = CGSize(
            width: max(contentSize.width, 1),
            height: max(contentSize.height, 1)
        )
        var needsRedraw = self.contentSize != validContentSize
        self.contentSize = validContentSize
        pdfSource.setContentSize(validContentSize)

        if currentPDFData != pdfData {
            guard
                let provider = CGDataProvider(data: pdfData as CFData),
                let document = CGPDFDocument(provider),
                let page = document.page(at: 1)
            else {
                clear()
                return false
            }

            currentPDFData = pdfData
            pdfSource.set(document: document, page: page)
            needsRedraw = true
        }

        if needsRedraw {
            setNeedsDisplay()
        }

        return pdfSource.hasPage
    }

    func clear() {
        currentPDFData = nil
        pdfSource.set(document: nil, page: nil)
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard
            let context = UIGraphicsGetCurrentContext(),
            let snapshot = pdfSource.snapshot(),
            bounds.width > 0,
            bounds.height > 0
        else {
            return
        }
        let pdfPage = snapshot.page

        context.saveGState()
        context.setFillColor(UIColor.white.cgColor)
        context.fill(rect)

        let contentRect = AVMakeRect(aspectRatio: snapshot.contentSize, insideRect: bounds)
        let pageBox = pdfPage.getBoxRect(.mediaBox)
        guard contentRect.width > 0, contentRect.height > 0, pageBox.width > 0, pageBox.height > 0 else {
            context.restoreGState()
            return
        }

        let drawPage = { (context: CGContext) in
            context.saveGState()
            context.translateBy(x: contentRect.minX, y: contentRect.maxY)
            context.scaleBy(x: contentRect.width / pageBox.width, y: -(contentRect.height / pageBox.height))
            context.translateBy(x: -pageBox.minX, y: -pageBox.minY)
            context.drawPDFPage(pdfPage)
            context.restoreGState()
        }
        if snapshot.paper.isDark {
            // Draw the tile offscreen, then darken it as one image: the hue pass then sees
            // each finished pixel, so colored marks keep their hue.
            ScorePageDarkening.darkenedTile(rect: rect, scale: abs(context.ctm.a), draw: drawPage)
                .draw(in: rect)
        } else {
            drawPage(context)
            ScorePageTinting.tintDrawnContent(in: context, rect: rect, paper: snapshot.paper)
        }
        context.restoreGState()
        withExtendedLifetime(snapshot.document) {}
    }
}

final class ScoreOverlayPDFView: UIView {
    private var currentPDFData: Data?
    private let pdfSource = TiledPDFPageSource()

    var hasDocument: Bool {
        pdfSource.hasPage
    }

    override class var layerClass: AnyClass {
        ScoreUnfadedTiledLayer.self
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isOpaque = false
        contentScaleFactor = UIScreen.main.scale

        if let tiledLayer = layer as? CATiledLayer {
            tiledLayer.levelsOfDetail = 4
            tiledLayer.levelsOfDetailBias = 4
            tiledLayer.tileSize = CGSize(width: 256, height: 256)
        }
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// On black paper the overlay is drawn lightened (display only).
    func setPaper(_ paper: ScorePaperStyle) {
        guard pdfSource.setPaper(paper) else { return }
        setNeedsDisplay()
    }

    @discardableResult
    func configure(pdfData: Data?) -> Bool {
        guard let pdfData, !pdfData.isEmpty else {
            clear()
            return false
        }

        if currentPDFData != pdfData {
            guard
                let provider = CGDataProvider(data: pdfData as CFData),
                let document = CGPDFDocument(provider),
                let page = document.page(at: 1)
            else {
                clear()
                return false
            }

            currentPDFData = pdfData
            pdfSource.set(document: document, page: page)
            setNeedsDisplay()
        }

        return pdfSource.hasPage
    }

    func clear() {
        currentPDFData = nil
        pdfSource.set(document: nil, page: nil)
        setNeedsDisplay()
    }

    override func draw(_ rect: CGRect) {
        guard
            let context = UIGraphicsGetCurrentContext(),
            let snapshot = pdfSource.snapshot(),
            bounds.width > 0,
            bounds.height > 0
        else {
            return
        }
        let pdfPage = snapshot.page

        let pageBox = pdfPage.getBoxRect(.mediaBox)
        guard pageBox.width > 0, pageBox.height > 0 else {
            return
        }

        let overlayBounds = bounds
        let drawOverlay = { (context: CGContext) in
            context.saveGState()
            context.translateBy(x: 0, y: overlayBounds.height)
            context.scaleBy(x: overlayBounds.width / pageBox.width, y: -(overlayBounds.height / pageBox.height))
            context.translateBy(x: -pageBox.minX, y: -pageBox.minY)
            context.drawPDFPage(pdfPage)
            context.restoreGState()
        }
        context.saveGState()
        context.clear(rect)
        if snapshot.paper.isDark {
            ScorePageDarkening.lightenedOverlayTile(rect: rect, scale: abs(context.ctm.a), draw: drawOverlay)
                .draw(in: rect)
        } else {
            drawOverlay(context)
        }
        context.restoreGState()
        withExtendedLifetime(snapshot.document) {}
    }
}

final class ScorePageZoomContainerView: UIView {
    override init(frame: CGRect) {
        super.init(frame: frame)
        applyPaper()
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: ScorePageZoomContainerView, _) in
            view.applyPaper()
        }
        NotificationCenter.default.addObserver(
            self, selector: #selector(applyPaper), name: AriaScorePaper.didChangeNotification, object: nil)
        layer.cornerRadius = 4
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.15
        layer.shadowRadius = 12
        layer.shadowOffset = CGSize(width: 0, height: 6)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        if layer.shadowOpacity > 0 {
            layer.shadowPath = UIBezierPath(roundedRect: bounds, cornerRadius: layer.cornerRadius).cgPath
        } else {
            layer.shadowPath = nil
        }
    }

    @objc private func applyPaper() {
        backgroundColor = AriaScorePaper.style(for: traitCollection).uiColor
    }

    func setShowsPageBoundary(_ showsPageBoundary: Bool) {
        layer.cornerRadius = showsPageBoundary ? 4 : 0
        layer.shadowOpacity = showsPageBoundary ? 0.15 : 0
        setNeedsLayout()
    }
}

final class ScorePageZoomScrollView: UIScrollView {
    var shouldBeginPagePan: ((UIPanGestureRecognizer, UIScrollView) -> Bool)?

    override func gestureRecognizerShouldBegin(_ gestureRecognizer: UIGestureRecognizer) -> Bool {
        if let panGestureRecognizer = gestureRecognizer as? UIPanGestureRecognizer,
           panGestureRecognizer === self.panGestureRecognizer {
            return shouldBeginPagePan?(panGestureRecognizer, self) ?? true
        }

        return super.gestureRecognizerShouldBegin(gestureRecognizer)
    }
}

final class ScorePageTapGestureRecognizer: UITapGestureRecognizer {
    var onPencilInteractionStart: (() -> Void)?
    private weak var preciseLocationView: UIView?
    private var precisePencilLocation: CGPoint?
    private(set) var inputKind: ScorePageTapInputKind = .direct

    // Tighter slop for the Pencil so a slide during the tap fails (no stray note)
    // rather than placing one at the drifted spot. UITapGestureRecognizer has no
    // public allowableMovement, so enforce it manually for Pencil touches only;
    // finger taps keep the system's default slop.
    private let pencilAllowableMovement: CGFloat = 5
    private var trackedPencilStart: CGPoint?

    func pageLocation(in view: UIView) -> CGPoint {
        if preciseLocationView === view, let precisePencilLocation {
            return precisePencilLocation
        }

        return location(in: view)
    }

    override func reset() {
        super.reset()
        preciseLocationView = nil
        precisePencilLocation = nil
        inputKind = .direct
        trackedPencilStart = nil
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        if let pencilTouch = touches.first(where: { $0.type == .pencil }), let view {
            trackedPencilStart = pencilTouch.preciseLocation(in: view)
            onPencilInteractionStart?()
        }
        super.touchesBegan(touches, with: event)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        super.touchesMoved(touches, with: event)

        guard
            state == .possible,
            let start = trackedPencilStart,
            let view,
            let pencilTouch = touches.first(where: { $0.type == .pencil })
        else {
            return
        }

        let current = pencilTouch.preciseLocation(in: view)
        if hypot(current.x - start.x, current.y - start.y) > pencilAllowableMovement {
            state = .failed
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent) {
        if let pencilTouch = touches.first(where: { $0.type == .pencil }), let view {
            preciseLocationView = view
            precisePencilLocation = pencilTouch.preciseLocation(in: view)
            inputKind = .pencil
        }

        super.touchesEnded(touches, with: event)
    }
}

final class ScorePageLongPressGestureRecognizer: UILongPressGestureRecognizer {
    var onPencilInteractionStart: (() -> Void)?
    private(set) var inputKind: ScorePageTapInputKind = .direct
    private weak var preciseLocationView: UIView?
    private var precisePencilLocation: CGPoint?
    private weak var initialLocationView: UIView?
    private var initialLocation: CGPoint?

    func pageLocation(in view: UIView) -> CGPoint {
        if preciseLocationView === view, let precisePencilLocation {
            return precisePencilLocation
        }

        return location(in: view)
    }

    func initialPageLocation(in view: UIView) -> CGPoint {
        if initialLocationView === view, let initialLocation {
            return initialLocation
        }

        return pageLocation(in: view)
    }

    override func reset() {
        super.reset()
        inputKind = .direct
        preciseLocationView = nil
        precisePencilLocation = nil
        initialLocationView = nil
        initialLocation = nil
    }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent) {
        if let pencilTouch = touches.first(where: { $0.type == .pencil }), let view {
            inputKind = .pencil
            preciseLocationView = view
            precisePencilLocation = pencilTouch.preciseLocation(in: view)
            initialLocationView = view
            initialLocation = precisePencilLocation
            onPencilInteractionStart?()
        } else if let touch = touches.first, let view {
            initialLocationView = view
            initialLocation = touch.location(in: view)
        }

        super.touchesBegan(touches, with: event)
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent) {
        if let pencilTouch = touches.first(where: { $0.type == .pencil }), let view {
            inputKind = .pencil
            preciseLocationView = view
            precisePencilLocation = pencilTouch.preciseLocation(in: view)
        }

        super.touchesMoved(touches, with: event)
    }
}

final class ScorePageOverlayView: UIView {
    var imageSize: CGSize = .zero {
        didSet {
            guard oldValue != imageSize else {
                return
            }

            setNeedsLayout()
        }
    }

    var playbackHighlight: ScorePlaybackMeasureHighlight? {
        didSet {
            guard oldValue != playbackHighlight else {
                return
            }

            applyOverlayState()
        }
    }

    var playbackFrame: CGRect? {
        guard
            let playbackHighlight,
            bounds.width > 0,
            bounds.height > 0,
            imageSize.width > 0,
            imageSize.height > 0
        else {
            return nil
        }

        let imageRect = AVMakeRect(aspectRatio: imageSize, insideRect: bounds)
        return frame(for: playbackHighlight.normalizedRect, inside: imageRect)
    }

    var selection: ScoreSelectedElement? {
        didSet {
            guard oldValue != selection else {
                return
            }

            selectionImageView.image = overlayImage(selection?.overlayImageData.flatMap(UIImage.init(data:)))
            selectionPDFView.setPaper(paper)
            _ = selectionPDFView.configure(pdfData: selection?.overlayPDFData)
            applyOverlayState()
        }
    }

    /// The current selection, which auto-scroll follows (see `ZoomableImageView.focusSelection`).
    var focusSelection: ScoreSelectedElement?

    var noteEntryPreview: ScoreNoteEntryPreview? {
        didSet {
            guard oldValue != noteEntryPreview else {
                return
            }

            updateNoteEntryPreviewImage()
            updateOverlayFrames()
        }
    }

    var layoutMarkers: [ScoreLayoutMarker] = [] {
        didSet {
            guard oldValue != layoutMarkers else {
                return
            }

            updateOverlayFrames()
        }
    }

    var allowsPencilHoverPreview = false {
        didSet {
            guard oldValue != allowsPencilHoverPreview else {
                return
            }

            if !allowsPencilHoverPreview {
                pencilHoverPreviewPoint = nil
            }
            updateOverlayFrames()
        }
    }

    var noteEntryPreviewPitchClass: Int? = nil {
        didSet {
            guard oldValue != noteEntryPreviewPitchClass else {
                return
            }

            updateNoteEntryPreviewImage()
            updateOverlayFrames()
        }
    }

    var noteEntryPreviewIsRest = false {
        didSet {
            guard oldValue != noteEntryPreviewIsRest else {
                return
            }

            updateNoteEntryPreviewImage()
            updateOverlayFrames()
        }
    }

    var noteEntryPreviewDuration: ScoreNoteDuration = .quarter {
        didSet {
            guard oldValue != noteEntryPreviewDuration else {
                return
            }

            updateNoteEntryPreviewImage()
            updateOverlayFrames()
        }
    }

    var showsLayoutMarkers = false {
        didSet {
            guard oldValue != showsLayoutMarkers else {
                return
            }

            applyOverlayState()
        }
    }

    private let playbackContainer = UIView()
    private let playbackProgressView = UIView()
    private let selectionContainer = UIView()
    private let selectionPDFView = ScoreOverlayPDFView()
    private let selectionImageView = UIImageView()
    private let notePreviewImageView = UIImageView()
    private let chordAttachmentGuideLayer = CAShapeLayer()
    private let expressionStartHandleView = UIView()
    private let expressionEndHandleView = UIView()
    private var selectionRangeContainers: [UIView] = []
    private let insertionFineTuneContainer = UIView()
    private var layoutMarkerViews: [ScoreLayoutMarkerBadgeView] = []
    private var selectedNoteDragOffset: CGPoint = .zero
    private var isDraggingSelectedNote = false
    private var selectedMovableElementDragOffset: CGPoint = .zero
    private var isDraggingSelectedMovableElement = false
    private var measureRangePreviewStartPoint: CGPoint?
    private var measureRangePreviewEndPoint: CGPoint?
    private var expressionEndpointPreviewIsStart: Bool?
    private var expressionEndpointPreviewPoint: CGPoint?
    private var insertionFineTunePoint: CGPoint?
    private var pencilHoverPreviewPoint: CGPoint?
    private let noteEntryPreviewYOffset: CGFloat = -2

    var activeNotationFrame: CGRect? {
        if let previewFrame = noteEntryPreviewCoreFrame() {
            return previewFrame.insetBy(dx: -18, dy: -18)
        }
        let target = focusSelection ?? selection
        if let target, let targetFrame = unzoomedFrame(for: target.normalizedRect),
           target.kind == .note || target.kind == .rest || target.kind == .measure
            // Lyrics and chord symbols, so text entry follows each syllable or chord.
            || target.kind == .text || target.kind == .chordText
            || target.canDragMovableElement {
            return targetFrame.insetBy(dx: -22, dy: -22)
        }
        return nil
    }

    override init(frame: CGRect) {
        super.init(frame: frame)

        isUserInteractionEnabled = true
        registerForTraitChanges([UITraitUserInterfaceStyle.self]) { (view: ScorePageOverlayView, _) in
            view.applyPaper()
        }
        NotificationCenter.default.addObserver(
            self, selector: #selector(applyPaper), name: AriaScorePaper.didChangeNotification, object: nil)

        playbackContainer.isHidden = true
        // A flat tint with square corners: a border covered fret numbers and notes at the
        // edges of the bar.
        playbackContainer.backgroundColor = UIColor(red: 0.98, green: 0.82, blue: 0.19, alpha: 0.25)
        playbackContainer.clipsToBounds = true

        selectionContainer.isHidden = true
        configureSelectionOverlay(selectionContainer)
        selectionContainer.isUserInteractionEnabled = false
        selectionPDFView.isHidden = true
        selectionPDFView.isUserInteractionEnabled = false
        selectionImageView.isHidden = true
        selectionImageView.contentMode = .scaleToFill
        selectionImageView.isUserInteractionEnabled = false
        notePreviewImageView.isHidden = true
        notePreviewImageView.contentMode = .scaleAspectFit
        notePreviewImageView.isUserInteractionEnabled = false
        notePreviewImageView.alpha = 0.86
        updateNoteEntryPreviewImage()
        configureChordAttachmentGuide(chordAttachmentGuideLayer)
        configureExpressionHandle(expressionStartHandleView)
        configureExpressionHandle(expressionEndHandleView)

        insertionFineTuneContainer.isHidden = true
        configureSelectionOverlay(insertionFineTuneContainer)
        insertionFineTuneContainer.isUserInteractionEnabled = false

        playbackProgressView.backgroundColor = UIColor(red: 0.96, green: 0.72, blue: 0.12, alpha: 0.30)

        addSubview(selectionContainer)
        addSubview(selectionPDFView)
        addSubview(selectionImageView)
        addSubview(notePreviewImageView)
        layer.addSublayer(chordAttachmentGuideLayer)
        addSubview(expressionStartHandleView)
        addSubview(expressionEndHandleView)
        addSubview(insertionFineTuneContainer)
        addSubview(playbackContainer)
        playbackContainer.addSubview(playbackProgressView)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        updateOverlayFrames()
    }

    func normalizedPoint(at point: CGPoint, clampedToImage: Bool = true) -> CGPoint? {
        guard
            bounds.width > 0,
            bounds.height > 0,
            imageSize.width > 0,
            imageSize.height > 0
        else {
            return nil
        }

        let imageRect = AVMakeRect(aspectRatio: imageSize, insideRect: bounds)
        guard !clampedToImage || imageRect.contains(point) else {
            return nil
        }

        let normalizedX = (point.x - imageRect.minX) / imageRect.width
        let normalizedY = (point.y - imageRect.minY) / imageRect.height
        return CGPoint(x: normalizedX, y: normalizedY)
    }

    func normalizedLayoutMarkerTapPoint(at point: CGPoint) -> CGPoint? {
        guard showsLayoutMarkers, !layoutMarkers.isEmpty else {
            return nil
        }

        let visibleCount = min(layoutMarkers.count, layoutMarkerViews.count)
        guard visibleCount > 0 else {
            return nil
        }

        for index in 0..<visibleCount {
            let markerView = layoutMarkerViews[index]
            guard !markerView.isHidden else {
                continue
            }

            if markerView.frame.insetBy(dx: -10, dy: -10).contains(point) {
                return layoutMarkers[index].normalizedRect.center
            }
        }

        return nil
    }

    func containsSelectedNote(at point: CGPoint) -> Bool {
        guard selection?.kind == .note, let selectionFrame else {
            return false
        }

        return selectionFrame.insetBy(dx: -18, dy: -18).contains(point)
    }

    func containsSelectedMovableElement(at point: CGPoint) -> Bool {
        guard selection?.canDragMovableElement == true, let selectionFrame else {
            return false
        }

        return selectionFrame.insetBy(dx: -18, dy: -18).contains(point)
    }

    func normalizedMeasureRangeDragStartPoint(from startPoint: CGPoint, to currentPoint: CGPoint) -> CGPoint? {
        normalizedMeasureRangeDragStartPoint(from: startPoint, to: currentPoint, anchorFrame: nil)
    }

    func measureRangeDragAnchorFrame(at startPoint: CGPoint) -> CGRect? {
        guard
            selection?.kind == .measure,
            let selectionFrame,
            selectionFrame.insetBy(dx: -12, dy: -12).contains(startPoint)
        else {
            return nil
        }

        let edgeBandWidth = min(max(selectionFrame.width * 0.18, 18), 44)
        let startsNearEdge = startPoint.x <= selectionFrame.minX + edgeBandWidth
            || startPoint.x >= selectionFrame.maxX - edgeBandWidth
        guard startsNearEdge else {
            return nil
        }

        return selectionFrame
    }

    func normalizedMeasureRangeDragStartPoint(from startPoint: CGPoint, to currentPoint: CGPoint, anchorFrame: CGRect?) -> CGPoint? {
        guard let anchorFrame else {
            return normalizedPoint(at: startPoint)
        }

        // Stay just inside the selected measure; its exact edge is shared with the neighbouring measure.
        let edgeInset = min(2, anchorFrame.width / 4)
        let anchorX = currentPoint.x >= anchorFrame.midX ? anchorFrame.minX + edgeInset : anchorFrame.maxX - edgeInset
        return normalizedPoint(at: CGPoint(x: anchorX, y: startPoint.y))
    }

    func updateMeasureRangeDragPreview(startNormalizedPoint: CGPoint, endPoint: CGPoint) {
        measureRangePreviewStartPoint = startNormalizedPoint
        measureRangePreviewEndPoint = normalizedPoint(at: endPoint)
        updateOverlayFrames()
    }

    func clearMeasureRangeDragPreview() {
        measureRangePreviewStartPoint = nil
        measureRangePreviewEndPoint = nil
        updateOverlayFrames()
    }

    func expressionEndpoint(at point: CGPoint) -> Bool? {
        guard selection?.kind == .expressionSpanner else {
            return nil
        }

        let candidates: [(isStart: Bool, frame: CGRect)] = [
            (true, expressionStartHandleView.frame),
            (false, expressionEndHandleView.frame)
        ]
        let hitSlop = expressionHandleHitSlop
        let hits = candidates.compactMap { candidate -> (isStart: Bool, distance: CGFloat)? in
            guard !candidate.frame.isEmpty,
                  candidate.frame.insetBy(dx: -hitSlop, dy: -hitSlop).contains(point)
            else {
                return nil
            }

            let center = CGPoint(x: candidate.frame.midX, y: candidate.frame.midY)
            return (candidate.isStart, hypot(point.x - center.x, point.y - center.y))
        }
        return hits.min { $0.distance < $1.distance }?.isStart
    }

    func updateExpressionEndpointDragPreview(start: Bool, at point: CGPoint) {
        expressionEndpointPreviewIsStart = start
        expressionEndpointPreviewPoint = point
        updateOverlayFrames()
    }

    func clearExpressionEndpointDragPreview() {
        expressionEndpointPreviewIsStart = nil
        expressionEndpointPreviewPoint = nil
        updateOverlayFrames()
    }

    /// The note a dragged slur or hairpin end will attach to: the nearest system first (all of
    /// a system's targets share a height), then the nearest note across. Returned in view space.
    private func snappedExpressionEndpointTarget(near point: CGPoint) -> CGPoint? {
        guard let selection, selection.kind == .expressionSpanner, !selection.attachmentTargets.isEmpty,
              imageSize.width > 0, imageSize.height > 0 else {
            return nil
        }
        let imageRect = AVMakeRect(aspectRatio: imageSize, insideRect: bounds)
        let targets = selection.attachmentTargets.map { self.point(for: $0, inside: imageRect) }
        guard let systemY = targets.min(by: { abs($0.y - point.y) < abs($1.y - point.y) })?.y else {
            return nil
        }
        return targets
            .filter { abs($0.y - systemY) < 0.5 }
            .min { abs($0.x - point.x) < abs($1.x - point.x) }
    }

    /// The drop point to send for a dragged slur or hairpin end: exactly the note the guide
    /// showed, so the engine attaches it where the user saw it snap.
    func expressionEndpointDropPoint(at point: CGPoint) -> CGPoint? {
        if let target = snappedExpressionEndpointTarget(near: point) {
            return normalizedPoint(at: target)
        }
        return normalizedPoint(at: point)
    }

    func selectedNoteDragSemitoneDelta(from startPoint: CGPoint, to endPoint: CGPoint) -> Int {
        guard selection?.kind == .note, let start = normalizedPoint(at: startPoint), let end = normalizedPoint(at: endPoint) else {
            return 0
        }

        let stepHeight = max((selection?.normalizedRect.height ?? 0) * 0.55, 0.006)
        let rawSteps = -((end.y - start.y) / CGFloat(stepHeight))
        return Int(rawSteps.rounded())
    }

    func selectedNoteDragDropPoint(startPoint: CGPoint, currentPoint: CGPoint) -> CGPoint? {
        guard selection?.kind == .note, let selectionFrame else {
            return nil
        }

        let dropCenter = CGPoint(
            x: selectionFrame.midX + currentPoint.x - startPoint.x,
            y: selectionFrame.midY + currentPoint.y - startPoint.y
        )
        return normalizedPoint(at: dropCenter)
    }

    func updateSelectedNoteDrag(startPoint: CGPoint, currentPoint: CGPoint) {
        guard selection?.kind == .note else {
            clearSelectedNoteDrag()
            return
        }

        selectedNoteDragOffset = CGPoint(
            x: currentPoint.x - startPoint.x,
            y: currentPoint.y - startPoint.y
        )
        isDraggingSelectedNote = true
        updateOverlayFrames()
    }

    func clearSelectedNoteDrag() {
        selectedNoteDragOffset = .zero
        isDraggingSelectedNote = false
        updateOverlayFrames()
    }

    func selectedMovableElementDragDropPoint(startPoint: CGPoint, currentPoint: CGPoint) -> CGPoint? {
        guard selection?.canDragMovableElement == true, let selectionFrame else {
            return nil
        }

        let dropCenter = CGPoint(
            x: selectionFrame.midX + currentPoint.x - startPoint.x,
            y: selectionFrame.midY + currentPoint.y - startPoint.y
        )
        return normalizedPoint(at: dropCenter)
    }

    func updateSelectedMovableElementDrag(startPoint: CGPoint, currentPoint: CGPoint) {
        guard selection?.canDragMovableElement == true else {
            clearSelectedMovableElementDrag()
            return
        }

        selectedMovableElementDragOffset = CGPoint(
            x: currentPoint.x - startPoint.x,
            y: currentPoint.y - startPoint.y
        )
        isDraggingSelectedMovableElement = true
        updateOverlayFrames()
    }

    func clearSelectedMovableElementDrag() {
        selectedMovableElementDragOffset = .zero
        isDraggingSelectedMovableElement = false
        updateOverlayFrames()
    }

    func updateInsertionFineTune(at point: CGPoint) {
        insertionFineTunePoint = point
        pencilHoverPreviewPoint = nil
        updateOverlayFrames()
    }

    func insertionFineTuneDropPoint(at point: CGPoint) -> CGPoint? {
        normalizedPoint(at: point)
    }

    func clearInsertionFineTune() {
        insertionFineTunePoint = nil
        updateOverlayFrames()
    }

    func updatePencilHoverPreview(at point: CGPoint) {
        guard allowsPencilHoverPreview else {
            clearPencilHoverPreview()
            return
        }

        pencilHoverPreviewPoint = point
        updateOverlayFrames()
    }

    func clearPencilHoverPreview() {
        pencilHoverPreviewPoint = nil
        updateOverlayFrames()
    }

    private func applyOverlayState() {
        selectionContainer.isHidden = selection == nil
        for container in selectionRangeContainers {
            container.isHidden = selection == nil
        }
        playbackContainer.isHidden = playbackHighlight == nil
        for markerView in layoutMarkerViews {
            markerView.isHidden = !showsLayoutMarkers
        }
        updateOverlayFrames()
    }

    private func updateOverlayFrames() {
        guard
            bounds.width > 0,
            bounds.height > 0,
            imageSize.width > 0,
            imageSize.height > 0
        else {
            selectionContainer.isHidden = true
            selectionPDFView.isHidden = true
            selectionImageView.isHidden = true
            notePreviewImageView.isHidden = true
            chordAttachmentGuideLayer.isHidden = true
            expressionStartHandleView.isHidden = true
            expressionEndHandleView.isHidden = true
            for container in selectionRangeContainers {
                container.isHidden = true
            }
            playbackContainer.isHidden = true
            insertionFineTuneContainer.isHidden = true
            for markerView in layoutMarkerViews {
                markerView.isHidden = true
            }
            return
        }

        let imageRect = AVMakeRect(aspectRatio: imageSize, insideRect: bounds)
        updateLayoutMarkerFrames(in: imageRect)

        if let selection {
            // Notes, rests and symbols (fermatas, clefs, barlines, ...) arrive with a copy of
            // themselves painted in the selection colour; that recoloured shape is the highlight.
            let selectionDragOffset: CGPoint? = isDraggingSelectedNote
                ? selectedNoteDragOffset
                : (isDraggingSelectedMovableElement && selection.canDragMovableElement ? selectedMovableElementDragOffset : nil)
            if selectionPDFView.hasDocument {
                var overlayFrame = imageRect
                if let selectionDragOffset {
                    overlayFrame = overlayFrame.offsetBy(dx: selectionDragOffset.x, dy: selectionDragOffset.y)
                }
                let hidesOverlay = overlayFrame.width <= 1 || overlayFrame.height <= 1
                selectionPDFView.isHidden = hidesOverlay
                selectionImageView.isHidden = true
                if !hidesOverlay {
                    // Redraw only when the size changes. Moving it (a note drag) keeps the drawn
                    // tiles; redrawing them on every touch made the blue copy flicker and trail.
                    let sizeChanged = selectionPDFView.frame.size != overlayFrame.size
                    selectionPDFView.frame = overlayFrame
                    if sizeChanged {
                        selectionPDFView.setNeedsDisplay()
                    }
                }
                selectionContainer.isHidden = true
                for container in selectionRangeContainers {
                    container.isHidden = true
                }
            } else if let overlayRect = selection.overlayNormalizedRect,
                      selection.overlayImageData != nil {
                var overlayFrame = frame(for: overlayRect, inside: imageRect)
                if let selectionDragOffset {
                    overlayFrame = overlayFrame.offsetBy(dx: selectionDragOffset.x, dy: selectionDragOffset.y)
                }
                selectionPDFView.isHidden = true
                selectionImageView.isHidden = overlayFrame.width <= 1 || overlayFrame.height <= 1
                if !selectionImageView.isHidden {
                    selectionImageView.frame = overlayFrame
                }
                selectionContainer.isHidden = true
                for container in selectionRangeContainers {
                    container.isHidden = true
                }
            } else {
                selectionPDFView.isHidden = true
                selectionImageView.isHidden = true
                let highlightRects = selection.highlightRects.isEmpty ? [selection.normalizedRect] : selection.highlightRects
                ensureSelectionRangeContainers(count: highlightRects.count)
                for (index, rect) in highlightRects.enumerated() {
                    let container = index == 0 ? selectionContainer : selectionRangeContainers[index - 1]
                    var selectionFrame = frame(for: rect, inside: imageRect)
                    if isDraggingSelectedNote && index == 0 {
                        selectionFrame = selectionFrame.offsetBy(dx: selectedNoteDragOffset.x, dy: selectedNoteDragOffset.y)
                    } else if isDraggingSelectedMovableElement && selection.canDragMovableElement && index == 0 {
                        selectionFrame = selectionFrame.offsetBy(dx: selectedMovableElementDragOffset.x, dy: selectedMovableElementDragOffset.y)
                    } else if index == 0 {
                        selectionFrame = locallyAdjustedRangePreviewFrame(selectionFrame, inside: imageRect)
                    }
                    if selection.textKind == "Fingering" && AriaWindowLayout.shared.usesPhoneLayout {
                        // This is one small glyph, not a text editing field. Fixed
                        // text padding grows with page zoom and dwarfs the digit.
                        let horizontalPadding = max(selectionFrame.height * 0.12, 2.5)
                        let verticalPadding = max(selectionFrame.height * 0.10, 1.5)
                        selectionFrame = selectionFrame.insetBy(dx: -horizontalPadding, dy: -verticalPadding)
                    } else if selection.kind == .chordText {
                        selectionFrame = paddedChordTextSelectionFrame(selectionFrame, inside: imageRect)
                    } else if selection.kind == .text || selection.kind == .tempo || selection.kind == .dynamic
                        || selection.kind == .instrumentName || selection.kind == .instrumentChange {
                        selectionFrame = paddedTextSelectionFrame(selectionFrame, inside: imageRect)
                    } else if selection.kind == .other {
                        selectionFrame = paddedSymbolSelectionFrame(selectionFrame, inside: imageRect)
                    }
                    container.isHidden = selectionFrame.width <= 1 || selectionFrame.height <= 1
                    if !container.isHidden {
                        container.frame = selectionFrame
                        applySelectionOverlayStyle(to: container, selection: selection, frame: selectionFrame)
                    }
                }
                if selectionRangeContainers.count > max(0, highlightRects.count - 1) {
                    for index in max(0, highlightRects.count - 1)..<selectionRangeContainers.count {
                        selectionRangeContainers[index].isHidden = true
                    }
                }
            }
        } else {
            selectionContainer.isHidden = true
            selectionPDFView.isHidden = true
            selectionImageView.isHidden = true
            notePreviewImageView.isHidden = true
            chordAttachmentGuideLayer.isHidden = true
            expressionStartHandleView.isHidden = true
            expressionEndHandleView.isHidden = true
            for container in selectionRangeContainers {
                container.isHidden = true
            }
        }
        updateChordAttachmentGuide(in: imageRect)
        updateExpressionEndpointFrames(in: imageRect)

        if let previewPoint = insertionFineTunePoint ?? pencilHoverPreviewPoint {
            updateNoteEntryPreview(at: previewPoint)
        } else {
            notePreviewImageView.isHidden = true
            insertionFineTuneContainer.isHidden = true
        }

        if let playbackHighlight {
            let playbackFrame = frame(for: playbackHighlight.normalizedRect, inside: imageRect)
            playbackContainer.isHidden = playbackFrame.width <= 1 || playbackFrame.height <= 1
            if !playbackContainer.isHidden {
                playbackContainer.frame = playbackFrame

                let progressWidth = playbackFrame.width * CGFloat(min(max(playbackHighlight.progress, 0), 1))
                playbackProgressView.frame = CGRect(
                    x: 0,
                    y: 0,
                    width: progressWidth,
                    height: playbackFrame.height
                ).integral
            }
        } else {
            playbackContainer.isHidden = true
        }
    }

    private func ensureSelectionRangeContainers(count: Int) {
        let extraCount = max(0, count - 1)
        while selectionRangeContainers.count < extraCount {
            let container = UIView()
            container.isHidden = true
            configureSelectionOverlay(container)
            container.isUserInteractionEnabled = false
            insertSubview(container, aboveSubview: selectionContainer)
            selectionRangeContainers.append(container)
        }
    }

    private func locallyAdjustedRangePreviewFrame(_ selectionFrame: CGRect, inside imageRect: CGRect) -> CGRect {
        guard
            selection?.kind == .measure,
            let measureRangePreviewStartPoint,
            let measureRangePreviewEndPoint
        else {
            return selectionFrame
        }

        let startX = imageRect.minX + (imageRect.width * measureRangePreviewStartPoint.x)
        let endX = imageRect.minX + (imageRect.width * measureRangePreviewEndPoint.x)
        let minimumWidth: CGFloat = 2

        if startX <= endX {
            let left = min(max(startX, selectionFrame.minX), selectionFrame.maxX - minimumWidth)
            return CGRect(
                x: left,
                y: selectionFrame.minY,
                width: selectionFrame.maxX - left,
                height: selectionFrame.height
            )
        } else {
            let right = max(min(startX, selectionFrame.maxX), selectionFrame.minX + minimumWidth)
            return CGRect(
                x: selectionFrame.minX,
                y: selectionFrame.minY,
                width: right - selectionFrame.minX,
                height: selectionFrame.height
            )
        }
    }

    private func paddedChordTextSelectionFrame(_ frame: CGRect, inside imageRect: CGRect) -> CGRect {
        // The minimums suit an iPad-sized page; shrink them with smaller pages so the box keeps
        // the same size relative to the chord on a phone (it was about twice as big there).
        let pageScale = min(1, imageRect.width / 800)
        let horizontalPadding = max(frame.height * 0.28, 7 * pageScale)
        let verticalPadding = max(frame.height * 0.18, 4 * pageScale)
        let minimumWidth = max(frame.height * 1.6, 28 * pageScale)
        let minimumHeight = max(frame.height + (verticalPadding * 2), 20 * pageScale)
        var padded = frame.insetBy(dx: -horizontalPadding, dy: -verticalPadding)
        if padded.width < minimumWidth {
            padded = padded.insetBy(dx: -(minimumWidth - padded.width) / 2, dy: 0)
        }
        if padded.height < minimumHeight {
            padded = padded.insetBy(dx: 0, dy: -(minimumHeight - padded.height) / 2)
        }

        let minX = max(imageRect.minX, min(padded.minX, imageRect.maxX - padded.width))
        let minY = max(imageRect.minY, min(padded.minY, imageRect.maxY - padded.height))
        return CGRect(origin: CGPoint(x: minX, y: minY), size: padded.size)
    }

    /// Symbols (fermatas, clefs, arpeggios, ...) arrive as their exact glyph box. Without room
    /// around them the overlay's border and rounded corners paint over the symbol's edges.
    private func paddedSymbolSelectionFrame(_ frame: CGRect, inside imageRect: CGRect) -> CGRect {
        let padding = max(4, min(frame.width, frame.height) * 0.25)
        let padded = frame.insetBy(dx: -padding, dy: -padding)
        let minX = max(imageRect.minX, min(padded.minX, imageRect.maxX - padded.width))
        let minY = max(imageRect.minY, min(padded.minY, imageRect.maxY - padded.height))
        return CGRect(origin: CGPoint(x: minX, y: minY), size: padded.size)
    }

    private func paddedTextSelectionFrame(_ frame: CGRect, inside imageRect: CGRect) -> CGRect {
        let horizontalPadding = max(frame.height * 0.16, 5)
        let verticalPadding = max(frame.height * 0.14, 3)
        let minimumHeight = max(frame.height + (verticalPadding * 2), 18)
        var padded = frame.insetBy(dx: -horizontalPadding, dy: -verticalPadding)
        if padded.height < minimumHeight {
            padded = padded.insetBy(dx: 0, dy: -(minimumHeight - padded.height) / 2)
        }

        let minX = max(imageRect.minX, min(padded.minX, imageRect.maxX - padded.width))
        let minY = max(imageRect.minY, min(padded.minY, imageRect.maxY - padded.height))
        return CGRect(origin: CGPoint(x: minX, y: minY), size: padded.size)
    }

    private func updateChordAttachmentGuide(in imageRect: CGRect) {
        if let previewPoint = expressionEndpointPreviewPoint, expressionEndpointPreviewIsStart != nil {
            // A dragged slur or hairpin end: dashed line from the finger to the note it will attach to.
            if let target = snappedExpressionEndpointTarget(near: previewPoint) {
                let path = UIBezierPath()
                path.move(to: previewPoint)
                path.addLine(to: target)
                chordAttachmentGuideLayer.path = path.cgPath
                chordAttachmentGuideLayer.isHidden = false
            } else {
                chordAttachmentGuideLayer.isHidden = true
                chordAttachmentGuideLayer.path = nil
            }
            return
        }

        // Fingerings show their fixed note; chord symbols and fermatas can change anchors.
        guard
            let selection,
            selection.kind == .chordText || selection.textKind == "Fingering"
                || (selection.kind == .other && !selection.attachmentTargets.isEmpty),
            isDraggingSelectedMovableElement,
            let selectionFrame
        else {
            chordAttachmentGuideLayer.isHidden = true
            chordAttachmentGuideLayer.path = nil
            return
        }

        let movedFrame = selectionFrame.offsetBy(dx: selectedMovableElementDragOffset.x, dy: selectedMovableElementDragOffset.y)
        let dragCenter = CGPoint(x: movedFrame.midX, y: movedFrame.midY)
        guard let anchorPoint = snappedChordAttachmentPoint(for: dragCenter, selection: selection, inside: imageRect) else {
            chordAttachmentGuideLayer.isHidden = true
            chordAttachmentGuideLayer.path = nil
            return
        }
        // Start from the edge facing the note: the bottom above the staff, the top below it.
        let elementPoint = anchorPoint.y >= movedFrame.midY
            ? CGPoint(x: movedFrame.midX, y: movedFrame.maxY + 2)
            : CGPoint(x: movedFrame.midX, y: movedFrame.minY - 2)

        let path = UIBezierPath()
        path.move(to: elementPoint)
        path.addLine(to: anchorPoint)
        chordAttachmentGuideLayer.path = path.cgPath
        chordAttachmentGuideLayer.isHidden = false
    }

    private func snappedChordAttachmentPoint(for dragCenter: CGPoint, selection: ScoreSelectedElement, inside imageRect: CGRect) -> CGPoint? {
        let targets = selection.attachmentTargets.isEmpty
            ? selection.attachmentPoint.map { [$0] } ?? []
            : selection.attachmentTargets
        guard !targets.isEmpty else {
            return nil
        }

        return targets
            .map { point(for: $0, inside: imageRect) }
            .min { lhs, rhs in
                let lhsDistance = chordAttachmentSnapDistance(from: dragCenter, to: lhs)
                let rhsDistance = chordAttachmentSnapDistance(from: dragCenter, to: rhs)
                return lhsDistance < rhsDistance
            }
    }

    private func chordAttachmentSnapDistance(from point: CGPoint, to target: CGPoint) -> CGFloat {
        let dx = target.x - point.x
        let dy = (target.y - point.y) * 0.12
        return hypot(dx, dy)
    }

    private func updateExpressionEndpointFrames(in imageRect: CGRect) {
        guard
            let selection,
            selection.kind == .expressionSpanner,
            let startHandlePoint = selection.startHandlePoint,
            let endHandlePoint = selection.endHandlePoint
        else {
            expressionStartHandleView.isHidden = true
            expressionEndHandleView.isHidden = true
            return
        }

        let startPoint = expressionEndpointPreviewIsStart == true && expressionEndpointPreviewPoint != nil
            ? expressionEndpointPreviewPoint!
            : point(for: startHandlePoint, inside: imageRect)
        let endPoint = expressionEndpointPreviewIsStart == false && expressionEndpointPreviewPoint != nil
            ? expressionEndpointPreviewPoint!
            : point(for: endHandlePoint, inside: imageRect)
        expressionStartHandleView.frame = expressionHandleFrame(centeredAt: startPoint)
        expressionEndHandleView.frame = expressionHandleFrame(centeredAt: endPoint)
        expressionStartHandleView.isHidden = false
        expressionEndHandleView.isHidden = false
    }

    private func point(for normalizedPoint: CGPoint, inside imageRect: CGRect) -> CGPoint {
        CGPoint(
            x: imageRect.minX + imageRect.width * normalizedPoint.x,
            y: imageRect.minY + imageRect.height * normalizedPoint.y
        )
    }

    private func expressionHandleFrame(centeredAt point: CGPoint) -> CGRect {
        let side = expressionHandleVisualSide
        return CGRect(x: point.x - side * 0.5, y: point.y - side * 0.5, width: side, height: side).integral
    }

    private var expressionHandleVisualSide: CGFloat {
        traitCollection.userInterfaceIdiom == .phone ? 12 : 14
    }

    private var expressionHandleHitSlop: CGFloat {
        traitCollection.userInterfaceIdiom == .phone ? 10 : 14
    }

    private func frame(for normalizedRect: ScoreNormalizedRect, inside imageRect: CGRect) -> CGRect {
        CGRect(
            x: imageRect.minX + (imageRect.width * CGFloat(normalizedRect.x)),
            y: imageRect.minY + (imageRect.height * CGFloat(normalizedRect.y)),
            width: imageRect.width * CGFloat(normalizedRect.width),
            height: imageRect.height * CGFloat(normalizedRect.height)
        )
    }

    private var selectionFrame: CGRect? {
        guard let selection else {
            return nil
        }
        return unzoomedFrame(for: selection.normalizedRect)
    }

    private func unzoomedFrame(for normalizedRect: ScoreNormalizedRect) -> CGRect? {
        guard
            bounds.width > 0,
            bounds.height > 0,
            imageSize.width > 0,
            imageSize.height > 0
        else {
            return nil
        }

        let imageRect = AVMakeRect(aspectRatio: imageSize, insideRect: bounds)
        return frame(for: normalizedRect, inside: imageRect)
    }

    private var insertionFineTuneMarkerSize: CGSize {
        guard
            let selection,
            selection.kind == .note || selection.kind == .rest,
            let selectionFrame
        else {
            return CGSize(width: 12, height: 12)
        }

        return selectionFrame.size
    }

    private func updateNoteEntryPreview(at point: CGPoint) {
        if let corePreviewFrame = noteEntryPreviewCoreFrame(),
           noteEntryPreview?.overlayImageData.isEmpty == false {
            notePreviewImageView.isHidden = false
            notePreviewImageView.frame = corePreviewFrame
            insertionFineTuneContainer.isHidden = true
            return
        }

        notePreviewImageView.isHidden = true
        insertionFineTuneContainer.isHidden = true
    }

    private func noteEntryPreviewCoreFrame() -> CGRect? {
        guard
            let noteEntryPreview,
            bounds.width > 0,
            bounds.height > 0,
            imageSize.width > 0,
            imageSize.height > 0
        else {
            return nil
        }

        let imageRect = AVMakeRect(aspectRatio: imageSize, insideRect: bounds)
        let previewFrame = frame(for: noteEntryPreview.overlayNormalizedRect, inside: imageRect)
        return previewFrame.width > 1 && previewFrame.height > 1 ? previewFrame.integral : nil
    }

    private func noteEntryPreviewFrame(centeredAt point: CGPoint) -> CGRect? {
        guard
            bounds.width > 0,
            bounds.height > 0,
            imageSize.width > 0,
            imageSize.height > 0
        else {
            return nil
        }

        let imageRect = AVMakeRect(aspectRatio: imageSize, insideRect: bounds)
        let referenceFrame: CGRect
        if let selection,
           canUseSelectionAsNoteEntryPreviewReference(selection),
           let overlayRect = selection.overlayNormalizedRect {
            referenceFrame = frame(for: overlayRect, inside: imageRect)
        } else {
            referenceFrame = noteEntryPreviewReferenceFrame(in: imageRect)
        }
        guard referenceFrame.width > 1, referenceFrame.height > 1 else {
            return nil
        }
        let previewCenter = snappedNoteEntryPreviewPoint(point, referenceFrame: referenceFrame)

        return CGRect(
            x: previewCenter.x - referenceFrame.width / 2,
            y: previewCenter.y - referenceFrame.height / 2 + noteEntryPreviewYOffset,
            width: referenceFrame.width,
            height: referenceFrame.height
        ).integral
    }

    private func noteEntryPreviewReferenceFrame(in imageRect: CGRect) -> CGRect {
        let pageRelativeHeight = imageRect.height * (noteEntryPreviewIsRest ? 0.030 : 0.040)
        let height = min(max(pageRelativeHeight, noteEntryPreviewIsRest ? 24 : 32), noteEntryPreviewIsRest ? 48 : 64)
        let width = height * (noteEntryPreviewIsRest ? 0.78 : 0.62)
        return CGRect(x: 0, y: 0, width: width, height: height)
    }

    private func canUseSelectionAsNoteEntryPreviewReference(_ selection: ScoreSelectedElement) -> Bool {
        if noteEntryPreviewIsRest {
            return selection.kind == .rest
        }

        return selection.kind == .note
    }

    private func snappedNoteEntryPreviewPoint(_ point: CGPoint, referenceFrame: CGRect) -> CGPoint {
        guard
            !noteEntryPreviewIsRest,
            let selection,
            selection.kind == .note,
            let selectionFrame
        else {
            return point
        }

        let stepHeight = max(selectionFrame.height * 0.28, referenceFrame.height * 0.14, 3)
        let snappedStep = ((point.y - selectionFrame.midY) / stepHeight).rounded()
        return CGPoint(
            x: point.x,
            y: selectionFrame.midY + snappedStep * stepHeight
        )
    }

    private func updateNoteEntryPreviewImage() {
        if let imageData = noteEntryPreview?.overlayImageData,
           let image = UIImage(data: imageData) {
            notePreviewImageView.image = overlayImage(image)
        } else {
            notePreviewImageView.image = overlayImage(makeNoteEntryPreviewImage(
                duration: noteEntryPreviewDuration,
                isRest: noteEntryPreviewIsRest
            ))
        }
    }

    private var paper: ScorePaperStyle {
        AriaScorePaper.style(for: traitCollection)
    }

    /// On black paper the selection and note preview are lightened so their blue reads on
    /// the inverted page. Display only.
    private func overlayImage(_ image: UIImage?) -> UIImage? {
        guard paper.isDark, let image else { return image }
        return ScorePageDarkening.lightenedOverlay(image)
    }

    @objc private func applyPaper() {
        selectionImageView.image = overlayImage(selection?.overlayImageData.flatMap(UIImage.init(data:)))
        selectionPDFView.setPaper(paper)
        updateNoteEntryPreviewImage()
    }

    private func makeNoteEntryPreviewImage(duration: ScoreNoteDuration, isRest: Bool) -> UIImage {
        let glyph = isRest ? duration.noteEntryRestPreviewGlyph : duration.bravuraTextGlyph
        let museScoreVoiceOneBlue = UIColor(red: 0.0, green: 0.396, blue: 0.749, alpha: 1.0)
        let fontSize: CGFloat = isRest ? 42 : 52
        let font = UIFont(name: MusicNotationFont.postScriptName, size: fontSize)
            ?? UIFont.systemFont(ofSize: fontSize, weight: .regular)
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: museScoreVoiceOneBlue
        ]
        let attributedString = NSAttributedString(string: glyph, attributes: attributes)
        let textSize = attributedString.boundingRect(
            with: CGSize(width: 96, height: 96),
            options: [.usesLineFragmentOrigin, .usesFontLeading],
            context: nil
        ).integral.size
        let canvasSize = CGSize(
            width: max(24, textSize.width + 10),
            height: max(28, textSize.height + 8)
        )
        let renderer = UIGraphicsImageRenderer(size: canvasSize)
        return renderer.image { _ in
            attributedString.draw(
                in: CGRect(
                    x: (canvasSize.width - textSize.width) / 2,
                    y: (canvasSize.height - textSize.height) / 2,
                    width: textSize.width,
                    height: textSize.height
                )
            )
        }
    }

    private func configureSelectionOverlay(_ view: UIView) {
        view.layer.cornerRadius = 8
        view.layer.borderWidth = 2
        view.layer.borderColor = UIColor(red: 0.47, green: 0.67, blue: 0.98, alpha: 0.95).cgColor
        view.backgroundColor = UIColor(red: 0.42, green: 0.63, blue: 0.96, alpha: 0.16)
    }

    private func configureChordAttachmentGuide(_ layer: CAShapeLayer) {
        layer.isHidden = true
        layer.strokeColor = UIColor(red: 0.0, green: 0.396, blue: 0.749, alpha: 0.82).cgColor
        layer.lineWidth = 1.6
        layer.lineDashPattern = [4, 4]
        layer.lineCap = .round
        layer.fillColor = UIColor.clear.cgColor
    }

    private func configureExpressionHandle(_ view: UIView) {
        view.isHidden = true
        view.isUserInteractionEnabled = false
        view.layer.cornerRadius = 7
        view.layer.borderWidth = 2
        view.layer.borderColor = UIColor.white.cgColor
        view.backgroundColor = UIColor(red: 0.0, green: 0.396, blue: 0.749, alpha: 1.0)
        view.layer.shadowColor = UIColor.black.cgColor
        view.layer.shadowOpacity = 0.22
        view.layer.shadowRadius = 3
        view.layer.shadowOffset = CGSize(width: 0, height: 1)
    }

    private func applySelectionOverlayStyle(to view: UIView, selection: ScoreSelectedElement, frame: CGRect) {
        if selection.textKind == "Fingering" && AriaWindowLayout.shared.usesPhoneLayout {
            let blue = UIColor(red: 0.0, green: 0.396, blue: 0.749, alpha: 1.0)
            view.layer.cornerRadius = min(3, frame.height / 4)
            view.layer.borderWidth = 0.8
            view.layer.borderColor = blue.withAlphaComponent(0.8).cgColor
            view.backgroundColor = blue.withAlphaComponent(0.08)
            return
        }
        switch selection.kind {
        case .note, .rest:
            let museScoreVoiceOneBlue = UIColor(red: 0.0, green: 0.396, blue: 0.749, alpha: 1.0)
            let shortestSide = min(frame.width, frame.height)
            let aspectRatio = frame.height > 0 ? frame.width / frame.height : 1
            let shouldUseOvalShape = aspectRatio > 0.45 && aspectRatio < 2.2
            view.layer.cornerRadius = shouldUseOvalShape ? shortestSide / 2 : min(3, shortestSide / 2)
            view.layer.borderWidth = 2
            view.layer.borderColor = museScoreVoiceOneBlue.cgColor
            view.backgroundColor = museScoreVoiceOneBlue.withAlphaComponent(0.18)
        case .chordText:
            let museScoreVoiceOneBlue = UIColor(red: 0.0, green: 0.396, blue: 0.749, alpha: 1.0)
            view.layer.cornerRadius = min(6, frame.height / 2)
            view.layer.borderWidth = 1.5
            view.layer.borderColor = museScoreVoiceOneBlue.withAlphaComponent(0.88).cgColor
            view.backgroundColor = museScoreVoiceOneBlue.withAlphaComponent(0.12)
        case .layoutBreak:
            view.layer.cornerRadius = 0
            view.layer.borderWidth = 0
            view.layer.borderColor = UIColor.clear.cgColor
            view.backgroundColor = .clear
            view.layer.shadowOpacity = 0
        default:
            configureSelectionOverlay(view)
            // Keep small selections from turning into pills whose corners cut into the symbol.
            view.layer.cornerRadius = min(8, min(frame.width, frame.height) / 3)
        }
    }

    private func updateLayoutMarkerFrames(in imageRect: CGRect) {
        let visibleMarkers = showsLayoutMarkers ? layoutMarkers : []
        ensureLayoutMarkerViews(count: visibleMarkers.count)
        guard !visibleMarkers.isEmpty else {
            for markerView in layoutMarkerViews {
                markerView.isHidden = true
            }
            return
        }

        for (index, marker) in visibleMarkers.enumerated() {
            let markerView = layoutMarkerViews[index]
            let markerFrame = layoutMarkerFrame(for: marker, inside: imageRect)
            markerView.configure(kind: marker.kind, isSelected: isSelectedLayoutMarker(marker))
            markerView.frame = markerFrame
            markerView.isHidden = markerFrame.width <= 1 || markerFrame.height <= 1
            bringSubviewToFront(markerView)
        }

        if layoutMarkerViews.count > visibleMarkers.count {
            for index in visibleMarkers.count..<layoutMarkerViews.count {
                layoutMarkerViews[index].isHidden = true
            }
        }
    }

    private func ensureLayoutMarkerViews(count: Int) {
        while layoutMarkerViews.count < count {
            let markerView = ScoreLayoutMarkerBadgeView()
            markerView.isHidden = true
            markerView.isUserInteractionEnabled = false
            addSubview(markerView)
            layoutMarkerViews.append(markerView)
        }
    }

    private func layoutMarkerFrame(for marker: ScoreLayoutMarker, inside imageRect: CGRect) -> CGRect {
        let markerRect = frame(for: marker.normalizedRect, inside: imageRect)
        guard markerRect.width > 0, markerRect.height > 0 else {
            return .zero
        }

        let size = marker.kind.badgeSize
        let unclamped = CGRect(
            x: markerRect.maxX + 2,
            y: markerRect.maxY - size.height - 2,
            width: size.width,
            height: size.height
        )
        let x = min(max(unclamped.minX, imageRect.minX + 3), imageRect.maxX - size.width - 3)
        let y = min(max(unclamped.minY, imageRect.minY + 3), imageRect.maxY - size.height - 3)
        return CGRect(x: x, y: y, width: size.width, height: size.height).integral
    }

    private func isSelectedLayoutMarker(_ marker: ScoreLayoutMarker) -> Bool {
        guard
            let selection,
            selection.kind == .layoutBreak,
            selection.layoutBreakKind == marker.kind
        else {
            return false
        }

        let selectionCenter = selection.normalizedRect.center
        let markerCenter = marker.normalizedRect.center
        return abs(selectionCenter.x - markerCenter.x) < 0.006
            && abs(selectionCenter.y - markerCenter.y) < 0.006
    }
}

final class ScoreLayoutMarkerBadgeView: UIView {
    private let label = UILabel()
    private let lockImageView = UIImageView()

    override init(frame: CGRect) {
        super.init(frame: frame)

        isUserInteractionEnabled = false
        layer.cornerRadius = 5
        layer.borderWidth = 0.6
        layer.shadowColor = UIColor.black.cgColor
        layer.shadowOpacity = 0.04
        layer.shadowRadius = 1
        layer.shadowOffset = .zero
        layer.zPosition = 120

        label.translatesAutoresizingMaskIntoConstraints = false
        label.textAlignment = .center
        label.adjustsFontSizeToFitWidth = true
        label.minimumScaleFactor = 0.72
        addSubview(label)

        lockImageView.translatesAutoresizingMaskIntoConstraints = false
        lockImageView.contentMode = .scaleAspectFit
        lockImageView.isHidden = true
        addSubview(lockImageView)

        NSLayoutConstraint.activate([
            label.leadingAnchor.constraint(equalTo: leadingAnchor, constant: 2),
            label.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -2),
            label.topAnchor.constraint(equalTo: topAnchor, constant: 1),
            label.bottomAnchor.constraint(equalTo: bottomAnchor, constant: -1),
            lockImageView.widthAnchor.constraint(equalToConstant: 7),
            lockImageView.heightAnchor.constraint(equalToConstant: 7),
            lockImageView.trailingAnchor.constraint(equalTo: trailingAnchor, constant: -1),
            lockImageView.topAnchor.constraint(equalTo: topAnchor, constant: 1)
        ])
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func configure(kind: ScoreLayoutMarkerKind, isSelected: Bool) {
        label.text = kind.glyph
        label.font = .systemFont(ofSize: kind.badgeFontSize, weight: .semibold)
        label.transform = kind == .system || kind == .systemLock
            ? CGAffineTransform(translationX: 0, y: -1.5)
            : .identity
        label.textColor = isSelected
            ? UIColor(red: 0.0, green: 0.28, blue: 0.62, alpha: 0.72)
            : UIColor(white: 0.32, alpha: 0.48)
        lockImageView.isHidden = kind != .systemLock
        lockImageView.image = UIImage(
            systemName: "lock.fill",
            withConfiguration: UIImage.SymbolConfiguration(pointSize: 7, weight: .bold)
        )
        lockImageView.tintColor = isSelected
            ? UIColor(red: 0.0, green: 0.28, blue: 0.62, alpha: 0.62)
            : UIColor(white: 0.25, alpha: 0.44)
        backgroundColor = isSelected
            ? UIColor(red: 0.86, green: 0.93, blue: 1.0, alpha: 0.58)
            : UIColor(white: 0.97, alpha: 0.42)
        layer.borderColor = isSelected
            ? UIColor(red: 0.0, green: 0.34, blue: 0.68, alpha: 0.22).cgColor
            : UIColor(white: 0.55, alpha: 0.24).cgColor
        accessibilityLabel = kind.accessibilityLabel
    }
}

private extension ScoreLayoutMarkerKind {
    var badgeSize: CGSize {
        switch self {
        case .system:
            return CGSize(width: 18, height: 18)
        case .systemLock:
            return CGSize(width: 20, height: 18)
        case .page:
            return CGSize(width: 20, height: 18)
        case .section, .noBreak:
            return CGSize(width: 18, height: 18)
        }
    }

    var badgeFontSize: CGFloat {
        switch self {
        case .system, .systemLock:
            return 12
        case .page:
            return 11
        case .section, .noBreak:
            return 12
        }
    }

    var glyph: String {
        switch self {
        case .system, .systemLock:
            return "↵"
        case .page:
            return "□"
        case .section:
            return "§"
        case .noBreak:
            return "∞"
        }
    }

    var accessibilityLabel: String {
        switch self {
        case .system:
            return AriaStrings.text("System break")
        case .systemLock:
            return AriaStrings.text("Locked system break")
        case .page:
            return AriaStrings.text("Page break")
        case .section:
            return AriaStrings.text("Section break")
        case .noBreak:
            return AriaStrings.text("Keep bars together")
        }
    }
}

private extension ScoreNoteDuration {
    var noteEntryRestPreviewGlyph: String {
        switch self {
        case .whole:
            return "\u{1D13B}"
        case .half:
            return "\u{1D13C}"
        case .quarter:
            return "\u{1D13D}"
        case .eighth:
            return "\u{1D13E}"
        case .sixteenth:
            return "\u{1D13F}"
        case .thirtySecond:
            return "\u{1D140}"
        case .sixtyFourth:
            return "\u{1D141}"
        }
    }
}
