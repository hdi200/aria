//
//  MuseScoreRenderCoreBridge.h
//  MuseReaderiOS
//
//

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface MSRLayoutBreakMarker : NSObject

@property (nonatomic, copy, readonly) NSString *kind;
@property (nonatomic, readonly) double normalizedX;
@property (nonatomic, readonly) double normalizedY;
@property (nonatomic, readonly) double normalizedWidth;
@property (nonatomic, readonly) double normalizedHeight;

- (instancetype)initWithKind:(NSString *)kind
                 normalizedX:(double)normalizedX
                 normalizedY:(double)normalizedY
             normalizedWidth:(double)normalizedWidth
            normalizedHeight:(double)normalizedHeight NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

@interface MSRRenderedPage : NSObject

@property (nonatomic, readonly) NSInteger pageIndex;
@property (nonatomic, readonly) NSInteger pixelWidth;
@property (nonatomic, readonly) NSInteger pixelHeight;
@property (nonatomic, copy, readonly) NSData *imageData;
@property (nonatomic, copy, readonly) NSData *pdfData;
@property (nonatomic, copy, readonly) NSArray<MSRLayoutBreakMarker *> *layoutBreakMarkers;

- (instancetype)initWithPageIndex:(NSInteger)pageIndex
                       pixelWidth:(NSInteger)pixelWidth
                      pixelHeight:(NSInteger)pixelHeight
                        imageData:(NSData *)imageData
                           pdfData:(NSData *)pdfData
                layoutBreakMarkers:(NSArray<MSRLayoutBreakMarker *> *)layoutBreakMarkers NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

@interface MSRRenderedDocument : NSObject

@property (nonatomic, readonly) NSInteger totalPageCount;
@property (nonatomic, copy, readonly) NSArray<MSRRenderedPage *> *pages;

- (instancetype)initWithTotalPageCount:(NSInteger)totalPageCount
                                 pages:(NSArray<MSRRenderedPage *> *)pages NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

@interface MSRScorePartInfo : NSObject

@property (nonatomic, readonly) NSInteger index;
@property (nonatomic, copy, readonly) NSString *partID;
@property (nonatomic, copy, readonly) NSString *name;
@property (nonatomic, readonly) BOOL visible;

- (instancetype)initWithIndex:(NSInteger)index
                       partID:(NSString *)partID
                         name:(NSString *)name
                      visible:(BOOL)visible NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

@interface MSRScoreMetadata : NSObject

@property (nonatomic, copy, readonly) NSString *title;
@property (nonatomic, copy, readonly) NSString *subtitle;
@property (nonatomic, copy, readonly) NSString *composer;
@property (nonatomic, copy, readonly) NSString *lyricist;
@property (nonatomic, copy, readonly) NSString *arranger;
@property (nonatomic, copy, readonly) NSString *titleFontFamily;
@property (nonatomic, copy, readonly) NSString *composerFontFamily;
@property (nonatomic, readonly) BOOL titleFontBold;
@property (nonatomic, readonly) BOOL titleFontItalic;
@property (nonatomic, readonly) BOOL composerFontBold;
@property (nonatomic, readonly) BOOL composerFontItalic;

- (instancetype)initWithTitle:(NSString *)title
                     subtitle:(NSString *)subtitle
                     composer:(NSString *)composer
                     lyricist:(NSString *)lyricist
                     arranger:(NSString *)arranger
              titleFontFamily:(NSString *)titleFontFamily
           composerFontFamily:(NSString *)composerFontFamily
               titleFontBold:(BOOL)titleFontBold
             titleFontItalic:(BOOL)titleFontItalic
            composerFontBold:(BOOL)composerFontBold
          composerFontItalic:(BOOL)composerFontItalic NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

/// A chord or rest sounding, or the end of a stretch of the line, in playback order.
@interface MSRPlaybackBeatPoint : NSObject

@property (nonatomic, readonly) NSInteger pageIndex;
@property (nonatomic, readonly) NSTimeInterval timeSeconds;
@property (nonatomic, readonly) double normalizedX;
/// The first point after a repeat or jump.
@property (nonatomic, readonly) BOOL startsSegment;

- (instancetype)initWithPageIndex:(NSInteger)pageIndex
                      timeSeconds:(NSTimeInterval)timeSeconds
                      normalizedX:(double)normalizedX
                    startsSegment:(BOOL)startsSegment NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

@end

@interface MSRPlaybackMeasureRegion : NSObject

@property (nonatomic, copy, readonly) NSString *measureEID;
@property (nonatomic, readonly) NSInteger measureIndex;
@property (nonatomic, readonly) NSInteger pageIndex;
@property (nonatomic, readonly) NSTimeInterval startTimeSeconds;
@property (nonatomic, readonly) NSTimeInterval endTimeSeconds;
@property (nonatomic, readonly) double normalizedX;
@property (nonatomic, readonly) double normalizedY;
@property (nonatomic, readonly) double normalizedWidth;
@property (nonatomic, readonly) double normalizedHeight;

- (instancetype)initWithMeasureEID:(NSString *)measureEID
                       measureIndex:(NSInteger)measureIndex
                           pageIndex:(NSInteger)pageIndex
                    startTimeSeconds:(NSTimeInterval)startTimeSeconds
                      endTimeSeconds:(NSTimeInterval)endTimeSeconds
                         normalizedX:(double)normalizedX
                         normalizedY:(double)normalizedY
                     normalizedWidth:(double)normalizedWidth
                    normalizedHeight:(double)normalizedHeight NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

@interface MSRScoreCorruptionIssue : NSObject

@property (nonatomic, readonly) NSInteger index;
@property (nonatomic, readonly) NSInteger measureNumber;
@property (nonatomic, readonly) NSInteger staffIndex;
@property (nonatomic, readonly) NSInteger voice;
@property (nonatomic, readonly) BOOL repairable;
@property (nonatomic, copy, readonly) NSString *kind;
@property (nonatomic, copy, readonly) NSString *message;

- (instancetype)initWithIndex:(NSInteger)index
                measureNumber:(NSInteger)measureNumber
                    staffIndex:(NSInteger)staffIndex
                         voice:(NSInteger)voice
                    repairable:(BOOL)repairable
                          kind:(NSString *)kind
                       message:(NSString *)message NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

@interface MSRScoreCorruptionReport : NSObject

@property (nonatomic, readonly) BOOL corrupted;
@property (nonatomic, copy, readonly) NSString *details;
@property (nonatomic, copy, readonly) NSArray<MSRScoreCorruptionIssue *> *issues;

- (instancetype)initWithCorrupted:(BOOL)corrupted
                           details:(NSString *)details
                            issues:(NSArray<MSRScoreCorruptionIssue *> *)issues NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

@interface MSRLegacyRepairIssue : NSObject

@property (nonatomic, readonly) NSInteger index;
@property (nonatomic, readonly) NSInteger measureNumber;
@property (nonatomic, readonly) NSInteger staffIndex;
@property (nonatomic, copy, readonly) NSString *kind;
@property (nonatomic, copy, readonly) NSString *location;
@property (nonatomic, copy, readonly) NSString *message;

- (instancetype)initWithIndex:(NSInteger)index
                measureNumber:(NSInteger)measureNumber
                   staffIndex:(NSInteger)staffIndex
                         kind:(NSString *)kind
                     location:(NSString *)location
                      message:(NSString *)message NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

@interface MSRNoteEntryPreviewInfo : NSObject

@property (nonatomic, readonly) NSInteger pageIndex;
@property (nonatomic, readonly) double overlayNormalizedX;
@property (nonatomic, readonly) double overlayNormalizedY;
@property (nonatomic, readonly) double overlayNormalizedWidth;
@property (nonatomic, readonly) double overlayNormalizedHeight;
@property (nonatomic, readonly) NSInteger overlayPixelWidth;
@property (nonatomic, readonly) NSInteger overlayPixelHeight;
@property (nonatomic, copy, readonly) NSData *overlayImageData;

- (instancetype)initWithPageIndex:(NSInteger)pageIndex
               overlayNormalizedX:(double)overlayNormalizedX
               overlayNormalizedY:(double)overlayNormalizedY
           overlayNormalizedWidth:(double)overlayNormalizedWidth
          overlayNormalizedHeight:(double)overlayNormalizedHeight
                 overlayPixelWidth:(NSInteger)overlayPixelWidth
                overlayPixelHeight:(NSInteger)overlayPixelHeight
                  overlayImageData:(NSData *)overlayImageData NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

@interface MSRNormalizedRectInfo : NSObject

@property (nonatomic, readonly) double normalizedX;
@property (nonatomic, readonly) double normalizedY;
@property (nonatomic, readonly) double normalizedWidth;
@property (nonatomic, readonly) double normalizedHeight;

- (instancetype)initWithNormalizedX:(double)normalizedX
                         normalizedY:(double)normalizedY
                     normalizedWidth:(double)normalizedWidth
                    normalizedHeight:(double)normalizedHeight NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

@interface MSRNormalizedPointInfo : NSObject

@property (nonatomic, readonly) double normalizedX;
@property (nonatomic, readonly) double normalizedY;

- (instancetype)initWithNormalizedX:(double)normalizedX
                          normalizedY:(double)normalizedY NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

@interface MSRPlaybackAudioData : NSObject

@property (nonatomic, readonly) NSInteger sampleRate;
@property (nonatomic, readonly) NSInteger channelCount;
@property (nonatomic, readonly) NSTimeInterval durationSeconds;
@property (nonatomic, copy, readonly) NSData *interleavedFloat32Samples;
@property (nonatomic, copy, readonly) NSDictionary<NSString *, NSData *> *partSamples;

- (instancetype)initWithSampleRate:(NSInteger)sampleRate
                       channelCount:(NSInteger)channelCount
                    durationSeconds:(NSTimeInterval)durationSeconds
          interleavedFloat32Samples:(NSData *)interleavedFloat32Samples
                       partSamples:(NSDictionary<NSString *, NSData *> *)partSamples NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

/// One click of a count-in. `timeSeconds` counts from the first click.
@interface MSRPlaybackCountInClick : NSObject

@property (nonatomic, readonly) NSTimeInterval timeSeconds;
/// Beat within the bar, from 1.
@property (nonatomic, readonly) NSInteger beatNumber;
@property (nonatomic, readonly) BOOL isDownbeat;

- (instancetype)initWithTimeSeconds:(NSTimeInterval)timeSeconds
                         beatNumber:(NSInteger)beatNumber
                         isDownbeat:(BOOL)isDownbeat NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

/// One sounding note, timed exactly as the playback audio plays it.
@interface MSRPlaybackNote : NSObject

@property (nonatomic, readonly) NSInteger pitch;
@property (nonatomic, readonly) NSTimeInterval startTimeSeconds;
@property (nonatomic, readonly) NSTimeInterval endTimeSeconds;
/// The staff that plays it, from 0 in score order among the staves that sound.
@property (nonatomic, readonly) NSInteger staffIndex;

- (instancetype)initWithPitch:(NSInteger)pitch
             startTimeSeconds:(NSTimeInterval)startTimeSeconds
               endTimeSeconds:(NSTimeInterval)endTimeSeconds
                   staffIndex:(NSInteger)staffIndex NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

/// The metronome clicks played before playback. Playback starts
/// `durationSeconds` after the first click; the audio runs slightly longer so
/// the last click can ring.
@interface MSRPlaybackCountIn : NSObject

@property (nonatomic, readonly) MSRPlaybackAudioData *audioData;
@property (nonatomic, readonly) NSTimeInterval durationSeconds;
@property (nonatomic, copy, readonly) NSArray<MSRPlaybackCountInClick *> *clicks;

- (instancetype)initWithAudioData:(MSRPlaybackAudioData *)audioData
                  durationSeconds:(NSTimeInterval)durationSeconds
                           clicks:(NSArray<MSRPlaybackCountInClick *> *)clicks NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

/// MuseScore Studio's default reverb (the "Muse Reverb" aux channel). Feed it the
/// reverb send in playback order; it replaces the samples with the wet signal.
@interface MSRPlaybackPartMix : NSObject
@property (nonatomic, readonly) float volume;
@property (nonatomic, readonly) float pan;
@property (nonatomic, readonly) BOOL muted;
@property (nonatomic, readonly) BOOL solo;
- (instancetype)initWithVolume:(float)volume pan:(float)pan muted:(BOOL)muted solo:(BOOL)solo;
@end

@interface MSRPlaybackReverb : NSObject

- (instancetype)initWithSampleRate:(double)sampleRate NS_DESIGNATED_INITIALIZER;
- (void)processInterleavedStereo:(float *)samples frameCount:(NSInteger)frameCount;
- (void)reset;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

@interface MSRSelectionInfo : NSObject

@property (nonatomic, readonly) NSInteger pageIndex;
@property (nonatomic, readonly) BOOL isNote;
@property (nonatomic, readonly) BOOL isRest;
@property (nonatomic, readonly) BOOL isBar;
@property (nonatomic, readonly) BOOL isMeasure;
@property (nonatomic, readonly) BOOL isSingleMeasure;
@property (nonatomic) BOOL isFirstMeasure;
@property (nonatomic) BOOL isPickupMeasure;
/// What VoiceOver says for the selection (desktop MuseScore's screen-reader text, English).
@property (nonatomic, copy) NSString *screenReaderText;
@property (nonatomic) BOOL isDoubleDotted;
/// Range highlights on later pages, for ranges that cross a page break; parallel to
/// otherPageHighlightPageIndexes.
@property (nonatomic, copy) NSArray<MSRNormalizedRectInfo *> *otherPageHighlightRects;
@property (nonatomic, copy) NSArray<NSNumber *> *otherPageHighlightPageIndexes;
@property (nonatomic) NSInteger pickupActualNumerator;
@property (nonatomic) NSInteger pickupActualDenominator;
@property (nonatomic) NSInteger pickupNominalNumerator;
@property (nonatomic) NSInteger pickupNominalDenominator;
@property (nonatomic, readonly) NSInteger currentTimeSignatureNumerator;
@property (nonatomic, readonly) NSInteger currentTimeSignatureDenominator;
@property (nonatomic, readonly) BOOL isTimeSignature;
@property (nonatomic, readonly) BOOL isKeySignature;
@property (nonatomic, readonly) BOOL isTempo;
@property (nonatomic, readonly) BOOL isLayoutBreak;
@property (nonatomic, copy, readonly) NSString *layoutBreakType;
@property (nonatomic, readonly) BOOL isExpressionSpanner;
@property (nonatomic, readonly) BOOL isSlur;
@property (nonatomic, readonly) BOOL isTie;
@property (nonatomic, readonly) BOOL isHairpin;
@property (nonatomic, readonly) BOOL isInstrumentName;
@property (nonatomic, readonly) BOOL isInstrumentChange;
@property (nonatomic, readonly) BOOL isEditableText;
@property (nonatomic, readonly) BOOL isChordText;
@property (nonatomic, readonly) BOOL canDragMovableElement;
@property (nonatomic, readonly) BOOL canChangePitch;
@property (nonatomic, readonly) BOOL canFillWithSlashes;
@property (nonatomic, readonly) BOOL isDotted;
@property (nonatomic, readonly) BOOL isTiedForward;
@property (nonatomic, copy, readonly) NSString *textContent;
@property (nonatomic, copy, readonly) NSString *textKind;
@property (nonatomic, copy, readonly) NSString *partID;
@property (nonatomic, copy, readonly) NSString *instrumentID;
@property (nonatomic, copy, readonly) NSString *instrumentName;
@property (nonatomic, readonly) NSInteger measureIndex;
@property (nonatomic, readonly) int64_t tick;
@property (nonatomic, readonly) NSInteger midiPitch;
@property (nonatomic, copy, readonly) NSArray<NSNumber *> *chordMidiPitches;
@property (nonatomic, readonly) NSInteger playbackBank;
@property (nonatomic, readonly) NSInteger playbackProgram;
@property (nonatomic, copy, readonly) NSString *playbackSetupData;
@property (nonatomic, readonly) BOOL supportsBowingArticulations;
@property (nonatomic, readonly) NSInteger durationCode;
@property (nonatomic, readonly) NSInteger accidentalKind;
@property (nonatomic, readonly) NSInteger diatonicStep;
@property (nonatomic, readonly) NSInteger currentKey;
@property (nonatomic, readonly) double normalizedX;
@property (nonatomic, readonly) double normalizedY;
@property (nonatomic, readonly) double normalizedWidth;
@property (nonatomic, readonly) double normalizedHeight;
@property (nonatomic, readonly) double actionNormalizedX;
@property (nonatomic, readonly) double actionNormalizedY;
@property (nonatomic, readonly) double actionNormalizedWidth;
@property (nonatomic, readonly) double actionNormalizedHeight;
@property (nonatomic, readonly) double startHandleNormalizedX;
@property (nonatomic, readonly) double startHandleNormalizedY;
@property (nonatomic, readonly) double endHandleNormalizedX;
@property (nonatomic, readonly) double endHandleNormalizedY;
@property (nonatomic, readonly) BOOL hasAttachmentPoint;
@property (nonatomic, readonly) double attachmentNormalizedX;
@property (nonatomic, readonly) double attachmentNormalizedY;
@property (nonatomic, copy, readonly) NSArray<MSRNormalizedPointInfo *> *attachmentTargets;
@property (nonatomic, copy, readonly) NSArray<MSRNormalizedRectInfo *> *highlightRects;
@property (nonatomic, readonly) double overlayNormalizedX;
@property (nonatomic, readonly) double overlayNormalizedY;
@property (nonatomic, readonly) double overlayNormalizedWidth;
@property (nonatomic, readonly) double overlayNormalizedHeight;
@property (nonatomic, readonly) NSInteger overlayPixelWidth;
@property (nonatomic, readonly) NSInteger overlayPixelHeight;
@property (nonatomic, copy, readonly) NSData *overlayImageData;
@property (nonatomic, copy, readonly) NSData *overlayPdfData;

- (instancetype)initWithPageIndex:(NSInteger)pageIndex
                           isNote:(BOOL)isNote
                            isRest:(BOOL)isRest
       isBar:(BOOL)isBar
   isMeasure:(BOOL)isMeasure
isSingleMeasure:(BOOL)isSingleMeasure
isTimeSignature:(BOOL)isTimeSignature
 isKeySignature:(BOOL)isKeySignature
         isTempo:(BOOL)isTempo
  isLayoutBreak:(BOOL)isLayoutBreak
 layoutBreakType:(NSString *)layoutBreakType
isExpressionSpanner:(BOOL)isExpressionSpanner
          isSlur:(BOOL)isSlur
           isTie:(BOOL)isTie
       isHairpin:(BOOL)isHairpin
isInstrumentName:(BOOL)isInstrumentName
isInstrumentChange:(BOOL)isInstrumentChange
isEditableText:(BOOL)isEditableText
                        isChordText:(BOOL)isChordText
             canDragMovableElement:(BOOL)canDragMovableElement
                   canChangePitch:(BOOL)canChangePitch
                canFillWithSlashes:(BOOL)canFillWithSlashes
	                         isDotted:(BOOL)isDotted
	                    isTiedForward:(BOOL)isTiedForward
	                      textContent:(NSString *)textContent
	                        textKind:(NSString *)textKind
	                           partID:(NSString *)partID
	                     instrumentID:(NSString *)instrumentID
	                   instrumentName:(NSString *)instrumentName
	                     measureIndex:(NSInteger)measureIndex
	                             tick:(int64_t)tick
	                        midiPitch:(NSInteger)midiPitch
	                   chordMidiPitches:(NSArray<NSNumber *> *)chordMidiPitches
	                 playbackBank:(NSInteger)playbackBank
	              playbackProgram:(NSInteger)playbackProgram
	             playbackSetupData:(NSString *)playbackSetupData
	     supportsBowingArticulations:(BOOL)supportsBowingArticulations
	                  durationCode:(NSInteger)durationCode
	                    accidentalKind:(NSInteger)accidentalKind
	                      diatonicStep:(NSInteger)diatonicStep
	                        currentKey:(NSInteger)currentKey
	         currentTimeSignatureNumerator:(NSInteger)currentTimeSignatureNumerator
	       currentTimeSignatureDenominator:(NSInteger)currentTimeSignatureDenominator
	                        normalizedX:(double)normalizedX
                        normalizedY:(double)normalizedY
                    normalizedWidth:(double)normalizedWidth
                   normalizedHeight:(double)normalizedHeight
                   actionNormalizedX:(double)actionNormalizedX
                   actionNormalizedY:(double)actionNormalizedY
               actionNormalizedWidth:(double)actionNormalizedWidth
              actionNormalizedHeight:(double)actionNormalizedHeight
              startHandleNormalizedX:(double)startHandleNormalizedX
               startHandleNormalizedY:(double)startHandleNormalizedY
                 endHandleNormalizedX:(double)endHandleNormalizedX
                 endHandleNormalizedY:(double)endHandleNormalizedY
                    hasAttachmentPoint:(BOOL)hasAttachmentPoint
                  attachmentNormalizedX:(double)attachmentNormalizedX
                  attachmentNormalizedY:(double)attachmentNormalizedY
                     attachmentTargets:(NSArray<MSRNormalizedPointInfo *> *)attachmentTargets
                         highlightRects:(NSArray<MSRNormalizedRectInfo *> *)highlightRects
                   overlayNormalizedX:(double)overlayNormalizedX
                   overlayNormalizedY:(double)overlayNormalizedY
               overlayNormalizedWidth:(double)overlayNormalizedWidth
              overlayNormalizedHeight:(double)overlayNormalizedHeight
                   overlayPixelWidth:(NSInteger)overlayPixelWidth
                  overlayPixelHeight:(NSInteger)overlayPixelHeight
                     overlayImageData:(NSData *)overlayImageData
                       overlayPdfData:(NSData *)overlayPdfData NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

@interface MSRPickupMeasureInfo : NSObject

@property (nonatomic, readonly) BOOL isPickup;
@property (nonatomic, readonly) NSInteger actualNumerator;
@property (nonatomic, readonly) NSInteger actualDenominator;
@property (nonatomic, readonly) NSInteger nominalNumerator;
@property (nonatomic, readonly) NSInteger nominalDenominator;

- (instancetype)initWithIsPickup:(BOOL)isPickup
                  actualNumerator:(NSInteger)actualNumerator
                actualDenominator:(NSInteger)actualDenominator
                 nominalNumerator:(NSInteger)nominalNumerator
               nominalDenominator:(NSInteger)nominalDenominator NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

/// One drum of the active percussion staff's drum set.
@interface MSRDrumPad : NSObject

@property (nonatomic, readonly) NSInteger pitch;
@property (nonatomic, copy, readonly) NSString *name;
@property (nonatomic, copy, readonly) NSString *shortcut;
/// "normal", "cross", "circleCross", "diamond", "triangle", "slash" or "other".
@property (nonatomic, copy, readonly) NSString *notehead;
@property (nonatomic, readonly) NSInteger line;
@property (nonatomic, readonly) NSInteger voice;
@property (nonatomic, readonly) BOOL stemUp;
@property (nonatomic, readonly) NSInteger panelRow;
@property (nonatomic, readonly) NSInteger panelColumn;

- (instancetype)initWithPitch:(NSInteger)pitch
                         name:(NSString *)name
                     shortcut:(NSString *)shortcut
                     notehead:(NSString *)notehead
                         line:(NSInteger)line
                        voice:(NSInteger)voice
                       stemUp:(BOOL)stemUp
                     panelRow:(NSInteger)panelRow
                  panelColumn:(NSInteger)panelColumn NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

@interface MSREditState : NSObject

@property (nonatomic, strong, readonly, nullable) MSRSelectionInfo *selection;
@property (nonatomic, readonly) BOOL noteInputEnabled;
@property (nonatomic, readonly) BOOL noteInputInsertsRests;
@property (nonatomic, readonly) BOOL noteInputIsDotted;
@property (nonatomic) BOOL noteInputIsDoubleDotted;
@property (nonatomic, readonly) NSInteger durationCode;
@property (nonatomic, readonly) NSInteger currentVoice;
@property (nonatomic, readonly) BOOL canUndo;
@property (nonatomic, readonly) BOOL canRedo;
@property (nonatomic, readonly) BOOL activeStaffIsPercussion;
/// The active percussion staff's drums in pad order; empty on pitched staves.
@property (nonatomic, copy) NSArray<MSRDrumPad *> *drumPads;
/// The drum a staff tap enters, or the selected drum note's pitch; -1 when none.
@property (nonatomic) NSInteger activeDrumPitch;
/// The lyrics verse being entered (0 = verse 1).
@property (nonatomic) NSInteger lyricsVerse;
/// Verses used on the selection's staff, at least 1.
@property (nonatomic) NSInteger lyricsVerseCount;
@property (nonatomic, readonly) BOOL createMultiMeasureRests;
@property (nonatomic, readonly) BOOL hideEmptyStaves;
@property (nonatomic, readonly) double pageWidthMillimeters;
@property (nonatomic, readonly) double pageHeightMillimeters;
@property (nonatomic, readonly) double pageMarginMillimeters;
@property (nonatomic, readonly) double staffSizeMillimeters;
@property (nonatomic, readonly) double staffSpacingSpatium;
@property (nonatomic, readonly) double systemSpacingSpatium;

- (instancetype)initWithSelection:(nullable MSRSelectionInfo *)selection
                 noteInputEnabled:(BOOL)noteInputEnabled
             noteInputInsertsRests:(BOOL)noteInputInsertsRests
                  noteInputIsDotted:(BOOL)noteInputIsDotted
                      durationCode:(NSInteger)durationCode
                      currentVoice:(NSInteger)currentVoice
                           canUndo:(BOOL)canUndo
                           canRedo:(BOOL)canRedo
             activeStaffIsPercussion:(BOOL)activeStaffIsPercussion
             createMultiMeasureRests:(BOOL)createMultiMeasureRests
                      hideEmptyStaves:(BOOL)hideEmptyStaves
              pageWidthMillimeters:(double)pageWidthMillimeters
             pageHeightMillimeters:(double)pageHeightMillimeters
             pageMarginMillimeters:(double)pageMarginMillimeters
              staffSizeMillimeters:(double)staffSizeMillimeters
              staffSpacingSpatium:(double)staffSpacingSpatium
              systemSpacingSpatium:(double)systemSpacingSpatium NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

@interface MSRRenderSession : NSObject

@property (nonatomic, readonly) NSInteger totalPageCount;
@property (nonatomic, readonly) BOOL supportsPlayback;
@property (nonatomic, readonly) BOOL supportsEditing;
@property (nonatomic, readonly) BOOL concertPitchEnabled;
@property (nonatomic, readonly) BOOL hasConcertPitchRelevantTransposition;
@property (nonatomic, readonly) NSInteger scoreStartKey;
@property (nonatomic, copy, readonly) NSArray<MSRScorePartInfo *> *scoreParts;
@property (nonatomic, readonly) MSRScoreMetadata *currentMetadata;

- (nullable MSRRenderedPage *)renderPageAtIndex:(NSInteger)pageIndex
                                            dpi:(NSInteger)dpi
                                          error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(renderPage(index:dpi:));
- (BOOL)setActivePartIndex:(NSInteger)partIndex
            totalPageCount:(NSInteger * _Nullable)totalPageCount
                     error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setActivePart(index:totalPageCount:));
- (BOOL)setFullScoreViewWithTotalPageCount:(NSInteger * _Nullable)totalPageCount
                                      error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setFullScoreView(totalPageCount:));
/// Lays the displayed score out as one continuous line (a single wide page), or back to pages.
- (BOOL)setContinuousLayout:(BOOL)enabled
             totalPageCount:(NSInteger * _Nullable)totalPageCount
                      error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setContinuousLayout(_:totalPageCount:));
- (BOOL)setViewTransposeKey:(NSInteger)targetKey
             totalPageCount:(NSInteger * _Nullable)totalPageCount
                      error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setViewTransposeKey(_:totalPageCount:));
- (BOOL)clearViewTransposeWithTotalPageCount:(NSInteger * _Nullable)totalPageCount
                                       error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(clearViewTranspose(totalPageCount:));
- (BOOL)setConcertPitchEnabled:(BOOL)enabled
                totalPageCount:(NSInteger * _Nullable)totalPageCount
                          error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setConcertPitchEnabled(_:totalPageCount:));
- (BOOL)refreshTotalPageCount:(NSInteger * _Nullable)totalPageCount
                         error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(refreshTotalPageCount(_:));
- (nullable NSData *)playbackMIDIDataWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(playbackMIDIData());
- (nullable NSData *)pdfDataWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(pdfData());
- (nullable NSData *)musicXMLDataWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(musicXMLData());
- (nullable MSRPlaybackAudioData *)playbackEventAudioDataWithSoundFontPath:(NSString *)soundFontPath
                                                          startTimeSeconds:(NSTimeInterval)startTimeSeconds
                                                           durationSeconds:(NSTimeInterval)durationSeconds
                                                         metronomeEnabled:(BOOL)metronomeEnabled
                                                                     error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(playbackEventAudioData(soundFontPath:startTimeSeconds:durationSeconds:metronomeEnabled:));
// Mixed-only export avoids allocating and copying per-part PCM. Playback keeps the original selector.
- (nullable MSRPlaybackAudioData *)playbackEventAudioDataWithSoundFontPath:(NSString *)soundFontPath
                                                          startTimeSeconds:(NSTimeInterval)startTimeSeconds
                                                           durationSeconds:(NSTimeInterval)durationSeconds
                                                         metronomeEnabled:(BOOL)metronomeEnabled
                                                        includePartSamples:(BOOL)includePartSamples
                                                                     error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(playbackEventAudioData(soundFontPath:startTimeSeconds:durationSeconds:metronomeEnabled:includePartSamples:));
- (nullable MSRPlaybackAudioData *)playbackMixedAudioDataWithSoundFontPath:(NSString *)soundFontPath
                                                          startTimeSeconds:(NSTimeInterval)startTimeSeconds
                                                           durationSeconds:(NSTimeInterval)durationSeconds
                                                         metronomeEnabled:(BOOL)metronomeEnabled
                                                           partMixSettings:(NSDictionary<NSString *, MSRPlaybackPartMix *> *)partMixSettings
                                                                     error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(playbackMixedAudioData(soundFontPath:startTimeSeconds:durationSeconds:metronomeEnabled:partMixSettings:));
- (nullable MSRPlaybackCountIn *)playbackCountInWithSoundFontPath:(NSString *)soundFontPath
                                                  startTimeSeconds:(NSTimeInterval)startTimeSeconds
                                                              bars:(NSInteger)bars
                                                             error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(playbackCountIn(soundFontPath:startTimeSeconds:bars:));
/// Practice speed (1 = written tempo); playback only, never saved.
- (BOOL)setPlaybackSpeed:(double)multiplier error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setPlaybackSpeed(_:));
/// Playback swing: mode 0 follows the score, 1 straight, 2 `unit`/`ratio` everywhere, 3 the
/// score's swing or `unit`/`ratio` if it has none. Unit 8 or 16; ratio 50–75. Playback only.
- (BOOL)setPlaybackSwingMode:(NSInteger)mode unit:(NSInteger)unit ratio:(NSInteger)ratio error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setPlaybackSwing(mode:unit:ratio:));
/// Whether the score swings anywhere (a swing text or the style's swing).
- (BOOL)scoreHasSwing NS_SWIFT_NAME(scoreHasSwing());
- (double)writtenTempoBpmAtMeasureIndex:(NSInteger)measureIndex NS_SWIFT_NAME(writtenTempoBpm(measureIndex:));
- (nullable NSArray<MSRPlaybackMeasureRegion *> *)playbackMeasureRegionsWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(playbackMeasureRegions());
/// Every pitched note of playback in start order, percussion left out.
- (nullable NSArray<MSRPlaybackNote *> *)playbackNotesWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(playbackNotes());
- (nullable NSArray<MSRPlaybackBeatPoint *> *)playbackBeatPointsWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(playbackBeatPoints());
- (nullable MSRScoreCorruptionReport *)scoreCorruptionReportWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(scoreCorruptionReport());
- (nullable NSArray<MSRLegacyRepairIssue *> *)legacyRepairIssuesWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(legacyRepairIssues());
- (nullable MSREditState *)applyLegacyRepairsAtIndexes:(NSArray<NSNumber *> *)indexes
                                                 error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(applyLegacyRepairs(indexes:));
- (nullable MSREditState *)selectCorruptionIssueAtIndex:(NSInteger)index
                                                   error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(selectCorruptionIssue(index:));
- (nullable MSRScoreCorruptionReport *)clearCorruptionIssueAtIndex:(NSInteger)index
                                                         editState:(MSREditState * _Nullable * _Nullable)editState
                                                             error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(clearCorruptionIssue(index:editState:));
- (nullable MSRScoreCorruptionReport *)repairCorruptionIssueAtIndex:(NSInteger)index
                                                              action:(NSInteger)action
                                                           editState:(MSREditState * _Nullable * _Nullable)editState
                                                               error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(repairCorruptionIssue(index:action:editState:));
- (nullable MSREditState *)currentEditStateWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(currentEditState());
- (nullable MSREditState *)selectElementAtPageIndex:(NSInteger)pageIndex
                                        normalizedX:(double)normalizedX
                                        normalizedY:(double)normalizedY
                                     hitRadiusScale:(double)hitRadiusScale
                                              error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(selectElement(pageIndex:normalizedX:normalizedY:hitRadiusScale:));
- (nullable MSREditState *)selectMeasureRangeAtPageIndex:(NSInteger)pageIndex
                                        startNormalizedX:(double)startNormalizedX
                                        startNormalizedY:(double)startNormalizedY
                                          endNormalizedX:(double)endNormalizedX
                                          endNormalizedY:(double)endNormalizedY
                                                   error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(selectMeasureRange(pageIndex:startNormalizedX:startNormalizedY:endNormalizedX:endNormalizedY:));
- (nullable MSREditState *)extendSelectionAtPageIndex:(NSInteger)pageIndex
                                         normalizedX:(double)normalizedX
                                         normalizedY:(double)normalizedY
                                               error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(extendSelection(pageIndex:normalizedX:normalizedY:));
- (nullable MSREditState *)previewMeasureRangeAtPageIndex:(NSInteger)pageIndex
                                         startNormalizedX:(double)startNormalizedX
                                         startNormalizedY:(double)startNormalizedY
                                           endNormalizedX:(double)endNormalizedX
                                           endNormalizedY:(double)endNormalizedY
                                                    error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(previewMeasureRange(pageIndex:startNormalizedX:startNormalizedY:endNormalizedX:endNormalizedY:));
- (nullable MSREditState *)setNoteInputEnabled:(BOOL)enabled
                                          error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setNoteInputEnabled(_:));
- (nullable MSREditState *)setCurrentVoice:(NSInteger)voice
                                      error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setCurrentVoice(_:));
- (nullable MSREditState *)applyDurationCode:(NSInteger)durationCode
                                        error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(applyDuration(code:));
- (nullable MSREditState *)toggleDotWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(toggleDot());
- (nullable MSREditState *)toggleDoubleDotWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(toggleDoubleDot());
- (nullable MSREditState *)addGraceNote:(NSInteger)graceKind
                                   error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(addGraceNote(_:));
- (nullable MSREditState *)toggleRestWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(toggleRest());
- (nullable MSREditState *)enterRestAtCursorWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(enterRestAtCursor());
- (nullable MSREditState *)toggleTieWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(toggleTie());
- (nullable MSREditState *)addTuplet:(NSInteger)tupletCount
                                error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(addTuplet(_:));
- (nullable MSREditState *)addText:(NSString *)textKind
                              error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(addText(_:));
- (nullable MSREditState *)selectAttachedChordTextWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(selectAttachedChordText());
- (nullable MSREditState *)selectAttachedLyricsWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(selectAttachedLyrics());
- (nullable MSREditState *)setFingering:(NSInteger)finger
                                  error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setFingering(_:));
- (nullable MSREditState *)setSelectedText:(NSString *)text
                                      error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setSelectedText(_:));
- (nullable MSREditState *)addLyricsText:(NSString *)text
                      advanceToNextChord:(BOOL)advanceToNextChord
                                    error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(addLyricsText(_:advanceToNextChord:));
- (nullable MSREditState *)addLyricsMelisma:(NSString *)text
                                       error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(addLyricsMelisma(_:));
- (nullable MSREditState *)addLyricsHyphen:(NSString *)text
                                      error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(addLyricsHyphen(_:));
- (nullable MSREditState *)finishLyricsEntryWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(finishLyricsEntry());
- (nullable MSREditState *)selectLyricsVerse:(NSInteger)verse
                                       error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(selectLyricsVerse(_:));
- (nullable MSREditState *)addRepeatJump:(NSString *)repeatJumpKind
                                   error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(addRepeatJump(_:));
- (nullable MSREditState *)addExpression:(NSString *)expressionKind
                                     error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(addExpression(_:));
- (nullable MSREditState *)retargetSelectedExpressionEndpointAtStart:(BOOL)startEndpoint
                                                            pageIndex:(NSInteger)pageIndex
                                                          normalizedX:(double)normalizedX
                                                          normalizedY:(double)normalizedY
                                                                error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(retargetSelectedExpressionEndpoint(start:pageIndex:normalizedX:normalizedY:));
- (nullable MSREditState *)dragSelectedChordTextAtPageIndex:(NSInteger)pageIndex
                                                normalizedX:(double)normalizedX
                                                normalizedY:(double)normalizedY
                                                      error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(dragSelectedChordText(pageIndex:normalizedX:normalizedY:));
- (nullable MSREditState *)dragSelectedMovableElementAtPageIndex:(NSInteger)pageIndex
                                                     normalizedX:(double)normalizedX
                                                     normalizedY:(double)normalizedY
                                                           error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(dragSelectedMovableElement(pageIndex:normalizedX:normalizedY:));
- (nullable MSREditState *)addLayoutBreak:(NSString *)breakKind
                                     error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(addLayoutBreak(_:));
- (nullable MSREditState *)removeLayoutBreakWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(removeLayoutBreak());
- (nullable MSREditState *)fillSelectionWithSlashesWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(fillSelectionWithSlashes());
- (nullable MSREditState *)replaceSelectionWithRhythmicSlashesWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(replaceSelectionWithRhythmicSlashes());
- (nullable MSREditState *)applyAutoSystemBreaksWithMeasuresPerSystem:(NSInteger)measuresPerSystem
                                                    lockCurrentLayout:(BOOL)lockCurrentLayout
                                                       removeExisting:(BOOL)removeExisting
                                                                error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(applyAutoSystemBreaks(measuresPerSystem:lockCurrentLayout:removeExisting:));
- (nullable MSREditState *)updateStaffSpacing:(double)staffDistanceSpatium
                                        error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(updateStaffSpacing(_:));
- (nullable MSREditState *)updatePageLayoutWithPageWidthMillimeters:(double)pageWidthMillimeters
                                             pageHeightMillimeters:(double)pageHeightMillimeters
                                                marginMillimeters:(double)marginMillimeters
                                            staffSizeMillimeters:(double)staffSizeMillimeters
                                           staffSpacingSpatium:(double)staffSpacingSpatium
                                           systemSpacingSpatium:(double)systemSpacingSpatium
                                                         error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(updatePageLayout(pageWidthMillimeters:pageHeightMillimeters:marginMillimeters:staffSizeMillimeters:staffSpacingSpatium:systemSpacingSpatium:));
- (nullable MSREditState *)updateLayoutOptionsWithCreateMultiMeasureRests:(BOOL)createMultiMeasureRests
                                                          hideEmptyStaves:(BOOL)hideEmptyStaves
                                                                    error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(updateLayoutOptions(createMultiMeasureRests:hideEmptyStaves:));
- (nullable MSREditState *)addTempoWithBeatUnit:(NSString *)beatUnit
                                            bpm:(NSInteger)bpm
                                           text:(NSString *)text
                                          error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(addTempo(beatUnit:bpm:text:));
- (nullable MSREditState *)updateTimeSignatureWithNumerator:(NSInteger)numerator
                                                denominator:(NSInteger)denominator
                                                 commonTime:(BOOL)commonTime
                                                    cutTime:(BOOL)cutTime
                                                  fromStart:(BOOL)fromStart
                                                      error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(updateTimeSignature(numerator:denominator:commonTime:cutTime:fromStart:));
- (nullable MSREditState *)updateKeySignature:(NSInteger)keyValue
                                    fromStart:(BOOL)fromStart
                                        error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(updateKeySignature(_:fromStart:));
- (nullable MSREditState *)insertNoteAtPageIndex:(NSInteger)pageIndex
                                     normalizedX:(double)normalizedX
                                     normalizedY:(double)normalizedY
                                           error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(insertNote(pageIndex:normalizedX:normalizedY:));
- (nullable MSREditState *)insertNoteAtPageIndex:(NSInteger)pageIndex
                                     normalizedX:(double)normalizedX
                                     normalizedY:(double)normalizedY
                                  accidentalKind:(NSInteger)accidentalKind
                                           error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(insertNote(pageIndex:normalizedX:normalizedY:accidentalKind:));
- (nullable MSREditState *)insertNoteAtPageIndex:(NSInteger)pageIndex
                                     normalizedX:(double)normalizedX
                                     normalizedY:(double)normalizedY
                                      pitchClass:(NSInteger)pitchClass
                                     preferFlats:(BOOL)preferFlats
                                           error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(insertNote(pageIndex:normalizedX:normalizedY:pitchClass:preferFlats:));
- (nullable MSREditState *)insertPitchAtCursor:(NSInteger)pitchClass
                                   preferFlats:(BOOL)preferFlats
                             addToCurrentChord:(BOOL)addToCurrentChord
                                         error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(insertPitchAtCursor(_:preferFlats:addToCurrentChord:));
- (nullable MSREditState *)insertMIDIPitchAtCursor:(NSInteger)midiPitch
                                        preferFlats:(BOOL)preferFlats
                                 addToCurrentChord:(BOOL)addToCurrentChord
                                              error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(insertMIDIPitchAtCursor(_:preferFlats:addToCurrentChord:));
- (nullable MSREditState *)insertMIDIChordAtCursor:(NSArray<NSNumber *> *)midiPitches
                                       preferFlats:(BOOL)preferFlats
                                             error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(insertMIDIChordAtCursor(_:preferFlats:));
/// Enters drums struck together, split into one chord per drum-set voice at the same beat.
- (nullable MSREditState *)insertDrumNotesAtCursor:(NSArray<NSNumber *> *)drumPitches
                                 addToCurrentChord:(BOOL)addToCurrentChord
                                             error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(insertDrumNotesAtCursor(_:addToCurrentChord:));
/// Select mode: changes the selected drum note, or puts the drum on its beat in its own voice,
/// then continues note input after that beat.
- (nullable MSREditState *)enterDrumsAtSelectedNote:(NSArray<NSNumber *> *)drumPitches
                                              error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(enterDrumsAtSelectedNote(_:));
- (nullable MSREditState *)removeMIDIPitchFromCurrentChord:(NSInteger)midiPitch
                                                      error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(removeMIDIPitchFromCurrentChord(_:));
- (nullable MSRNoteEntryPreviewInfo *)noteEntryPreviewAtPageIndex:(NSInteger)pageIndex
                                                      normalizedX:(double)normalizedX
                                                      normalizedY:(double)normalizedY
                                                     durationCode:(NSInteger)durationCode
                                                             rest:(BOOL)rest
                                                   accidentalKind:(NSInteger)accidentalKind
                                                            error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(noteEntryPreview(pageIndex:normalizedX:normalizedY:durationCode:rest:accidentalKind:));
- (nullable MSREditState *)deleteSelectionWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(deleteSelection());
- (nullable MSREditState *)clearSelectedMeasureWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(clearSelectedMeasure());
- (nullable MSREditState *)removeSelectedMeasureWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(removeSelectedMeasure());
- (nullable MSREditState *)addMeasures:(NSInteger)count
                                  error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(addMeasures(_:));
- (nullable MSREditState *)resetTemplateMeasures:(NSInteger)count
                                           error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(resetTemplateMeasures(_:));
- (nullable MSREditState *)setRegularMeasureCount:(NSInteger)count
                                            error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setRegularMeasureCount(_:));
- (nullable MSRPickupMeasureInfo *)firstMeasurePickupStateWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(firstMeasurePickupState());
- (nullable MSREditState *)setFirstMeasurePickupWithNumerator:(NSInteger)numerator
                                                  denominator:(NSInteger)denominator
                                                        error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setFirstMeasurePickup(numerator:denominator:));
- (nullable MSREditState *)createFirstPickupMeasureWithNumerator:(NSInteger)numerator
                                                     denominator:(NSInteger)denominator
                                                           error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(createFirstPickupMeasure(numerator:denominator:));
- (nullable MSREditState *)clearFirstMeasurePickupWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(clearFirstMeasurePickup());
- (nullable MSREditState *)copySelectedMeasureRangeWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(copySelectedMeasureRange());
- (nullable MSREditState *)cutSelectedMeasureRangeWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(cutSelectedMeasureRange());
- (nullable MSREditState *)pasteMeasureRangeWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(pasteMeasureRange());
- (nullable MSREditState *)selectAllWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(selectAll());
- (nullable MSREditState *)selectSimilarInSameStaff:(BOOL)sameStaff
                                             error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(selectSimilar(sameStaff:));
- (nullable MSREditState *)clearSelectionWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(clearSelection());
- (nullable MSREditState *)transposeScoreWithMode:(NSInteger)mode
                                        direction:(NSInteger)direction
                                         interval:(NSInteger)interval
                                        targetKey:(NSInteger)targetKey
                                            error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(transposeScore(mode:direction:interval:targetKey:));
- (nullable MSREditState *)transposeSelectedMeasureRangeWithMode:(NSInteger)mode
                                                       direction:(NSInteger)direction
                                                        interval:(NSInteger)interval
                                                       targetKey:(NSInteger)targetKey
                                                           error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(transposeSelectedMeasureRange(mode:direction:interval:targetKey:));
- (nullable MSREditState *)moveSelectedPitchUpWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(moveSelectedPitchUp());
- (nullable MSREditState *)moveSelectedPitchDownWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(moveSelectedPitchDown());
- (nullable MSREditState *)shiftSelectedPitchBySemitones:(NSInteger)semitoneDelta
                                                   error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(shiftSelectedPitchBySemitones(_:));
- (nullable MSREditState *)shiftSelectedPitchByOctaves:(NSInteger)octaveDelta
                                                 error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(shiftSelectedPitchByOctaves(_:));
- (nullable MSREditState *)changeSelectedEnharmonicSpellingWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(changeSelectedEnharmonicSpelling());
- (nullable MSREditState *)changeSelectedAccidental:(NSInteger)accidentalKind
                                              error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(changeSelectedAccidental(_:));
- (nullable MSREditState *)flipSelectedStemDirectionWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(flipSelectedStemDirection());
- (nullable MSREditState *)setSelectedPitchClass:(NSInteger)pitchClass
                                     preferFlats:(BOOL)preferFlats
                                           error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setSelectedPitchClass(_:preferFlats:));
- (nullable MSREditState *)setSelectedMIDIPitch:(NSInteger)midiPitch
                                    preferFlats:(BOOL)preferFlats
                                          error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setSelectedMIDIPitch(_:preferFlats:));
- (nullable MSREditState *)setSelectedPitchAtPageIndex:(NSInteger)pageIndex
                                           normalizedX:(double)normalizedX
                                           normalizedY:(double)normalizedY
                                                 error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setSelectedPitch(pageIndex:normalizedX:normalizedY:));
- (nullable MSREditState *)selectPreviousElementWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(selectPreviousElement());
- (nullable MSREditState *)selectNextElementWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(selectNextElement());
- (nullable MSREditState *)undoWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(undoEdit());
- (nullable MSREditState *)redoWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(redoEdit());
- (nullable MSREditState *)replacePartInstrument:(NSString *)partID
                                   instrumentID:(NSString *)instrumentID
                                          error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(replacePartInstrument(partID:instrumentID:));
- (nullable MSREditState *)setInstrumentFromTickForPart:(NSString *)partID
                                                   tick:(int64_t)tick
                                           instrumentID:(NSString *)instrumentID
                                                  error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setInstrumentFromTick(partID:tick:instrumentID:));
- (nullable MSREditState *)replaceInstruments:(NSArray<NSString *> *)instrumentIds
                                        error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(replaceInstruments(_:));
- (nullable MSREditState *)addInstrument:(NSString *)instrumentId
                                   error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(addInstrument(_:));
- (nullable MSREditState *)removeInstrumentAtIndex:(NSInteger)partIndex
                                             error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(removeInstrument(at:));
- (nullable MSREditState *)moveInstrumentFromIndex:(NSInteger)sourceIndex
                                        toIndex:(NSInteger)destinationIndex
                                          error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(moveInstrument(from:to:));
- (nullable MSREditState *)setInstrumentAtIndex:(NSInteger)partIndex
                                        visible:(BOOL)visible
                                          error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(setInstrument(at:visible:));
- (nullable MSREditState *)removeSelectedInstrumentWithError:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(removeSelectedInstrument());
- (nullable MSREditState *)changeClef:(NSString *)clefKind
                                 error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(changeClef(_:));
- (BOOL)updateMetadataWithTitle:(NSString *)title
                       subtitle:(NSString *)subtitle
                       composer:(NSString *)composer
                       lyricist:(NSString *)lyricist
                       arranger:(NSString *)arranger
                          error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(updateMetadata(title:subtitle:composer:lyricist:arranger:));
- (BOOL)updateInitialKeySignature:(NSInteger)keyValue
                             error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(updateInitialKeySignature(_:));
- (BOOL)saveToURL:(NSURL *)url
            error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(save(to:));
/// Confirms that removing every chord symbol was intended, so the next save goes ahead.
- (void)acceptChordSymbolRemoval;

- (instancetype)init NS_UNAVAILABLE;
+ (instancetype)new NS_UNAVAILABLE;

@end

@interface MuseScoreRenderCoreBridge : NSObject

+ (void)initializeRenderRuntimeIfNeeded NS_SWIFT_NAME(initializeRenderRuntimeIfNeeded());

- (nullable MSRRenderSession *)openSessionAtURL:(NSURL *)url
                                          error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(openSession(at:));

- (nullable MSRRenderedDocument *)renderDocumentAtURL:(NSURL *)url
                                                  dpi:(NSInteger)dpi
                                                error:(NSError * _Nullable * _Nullable)error NS_SWIFT_NAME(renderDocument(at:dpi:));

@end

NS_ASSUME_NONNULL_END
