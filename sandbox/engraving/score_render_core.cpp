#include "score_render_core.h"

#include <algorithm>
#include <cerrno>
#include <chrono>
#include <cmath>
#include <cctype>
#include <cstring>
#include <limits>
#include <deque>
#include <map>
#include <memory>
#include <mutex>
#include <optional>
#include <sstream>
#include <string>
#include <thread>
#include <type_traits>
#include <unordered_map>
#include <unordered_set>
#include <vector>

#include <fluidsynth.h>

#include <QBuffer>
#include <QByteArray>
#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QFont>
#include <QFontDatabase>
#include <QGuiApplication>
#include <QImage>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QJsonParseError>
#include <QMetaObject>
#include <QMimeData>
#include <QPageLayout>
#include <QPageSize>
#include <QPdfWriter>
#include <QSaveFile>
#include <QThread>

#if defined(Q_OS_DARWIN)
#include <sys/stdio.h>
#endif

#include "draw/drawmodule.h"
#include "draw/painter.h"
#include "engraving/compat/engravingcompat.h"
#include "engraving/compat/mscxcompat.h"
#include "engraving/compat/scoreaccess.h"
#include "engraving/editing/editsystemlocks.h"
#include "engraving/dom/accidental.h"
#include "engraving/dom/audio.h"
#include "engraving/dom/stafftextbase.h"
#include "engraving/types/typesconv.h"
#include "engraving/dom/chord.h"
#include "engraving/dom/chordlist.h"
#include "engraving/dom/articulation.h"
#include "engraving/dom/ornament.h"
#include "engraving/dom/arpeggio.h"
#include "engraving/dom/tremolosinglechord.h"
#include "engraving/dom/box.h"
#include "engraving/dom/dynamic.h"
#include "engraving/dom/elementgroup.h"
#include "engraving/dom/excerpt.h"
#include "engraving/dom/factory.h"
#include "engraving/dom/fermata.h"
#include "engraving/dom/fret.h"
#include "engraving/dom/hairpin.h"
#include "engraving/dom/barline.h"
#include "engraving/dom/harmony.h"
#include "engraving/dom/imageStore.h"
#include "engraving/dom/input.h"
#include "engraving/dom/instrchange.h"
#include "engraving/dom/instrtemplate.h"
#include "engraving/dom/jump.h"
#include "engraving/dom/layoutbreak.h"
#include "engraving/dom/linkedobjects.h"
#include "engraving/dom/lyrics.h"
#include "engraving/dom/marker.h"
#include "engraving/dom/measure.h"
#include "engraving/dom/measurerepeat.h"
#include "engraving/dom/masterscore.h"
#include "engraving/dom/navigate.h"
#include "engraving/dom/note.h"
#include "engraving/dom/ottava.h"
#include "engraving/dom/ledgerline.h"
#include "engraving/dom/page.h"
#include "engraving/dom/part.h"
#include "engraving/dom/pedal.h"
#include "engraving/dom/pitchspelling.h"
#include "engraving/dom/repeatlist.h"
#include "engraving/dom/rest.h"
#include "engraving/dom/segment.h"
#include "engraving/dom/shadownote.h"
#include "engraving/dom/slur.h"
#include "engraving/dom/spanner.h"
#include "engraving/dom/keysig.h"
#include "engraving/dom/staff.h"
#include "engraving/dom/stem.h"
#include "engraving/dom/hook.h"
#include "engraving/dom/beam.h"
#include "engraving/dom/system.h"
#include "engraving/dom/systemlock.h"
#include "engraving/dom/tempotext.h"
#include "engraving/dom/textbase.h"
#include "engraving/dom/tie.h"
#include "engraving/dom/timesig.h"
#include "engraving/dom/tuplet.h"
#include "engraving/dom/utils.h"
#include "engraving/dom/volta.h"
#include "engraving/engravingmodule.h"
#include "engraving/editing/editdata.h"
#include "engraving/editing/editchord.h"
#include "engraving/editing/editnote.h"
#include "engraving/editing/editpart.h"
#include "engraving/editing/editexcerpt.h"
#include "engraving/editing/editstaff.h"
#include "engraving/editing/editscoreproperties.h"
#include "engraving/editing/editspanner.h"
#include "engraving/editing/transpose.h"
#include "engraving/editing/undo.h"
#include "engraving/infrastructure/localfileinfoprovider.h"
#include "engraving/infrastructure/imimedata.h"
#include "engraving/infrastructure/mscio.h"
#include "engraving/infrastructure/mscreader.h"
#include "engraving/infrastructure/mscwriter.h"
#include "engraving/playback/playbackmodel.h"
#include "engraving/playback/utils/arrangementutils.h"
#include "engraving/rendering/iscorerenderer.h"
#include "engraving/rendering/score/paint.h"
#include "engraving/rw/mscsaver.h"
#include "engraving/rw/inoutdata.h"
#include "engraving/rw/rwregister.h"
#include "audio/engine/internal/synthesizers/fluidsynth/soundmapping.h"
#include "global/globalmodule.h"
#include "global/iapplication.h"
#include "global/types/translatablestring.h"
#include "score_render_application_stub.h"
#include "io/buffer.h"
#include "io/fileinfo.h"
#include "log.h"
#include "importexport/musicxml/internal/import/importmusicxml.h"
#include "importexport/midi/internal/midiexport/exportmidi.h"
#include "importexport/musicxml/internal/export/exportmusicxml.h"
#include "importexport/musicxml/imusicxmlconfiguration.h"
#include "global/containers.h"
#include "mpe/events.h"
#include "mpe/mpetypes.h"
#include "mpe/iarticulationprofilesrepository.h"
#include "mpe/internal/articulationstringutils.h"
#include "modularity/ioc.h"
#include "modularity/imodulesetup.h"

// Defined in the CMake-generated articulation_profiles_embedded.cpp.
namespace msr { namespace render {
const std::map<std::string, std::string>& embeddedArticulationProfiles();
}}

namespace msr::render {
std::recursive_timed_mutex& fluidSynthLock()
{
    static std::recursive_timed_mutex lock;
    return lock;
}

std::atomic<int>& fluidSynthRealtimeWaiters()
{
    static std::atomic<int> waiters { 0 };
    return waiters;
}

void yieldFluidSynthLockToRealtime()
{
    while (fluidSynthRealtimeWaiters().load(std::memory_order_acquire) > 0) {
        std::this_thread::yield();
    }
}
}

// Q_INIT_RESOURCE has to run from the global namespace. The stand-in fonts
// (fonts/aria_standin_fonts.qrc) are compiled into this static library.
static void initAriaStandInFontResources()
{
    Q_INIT_RESOURCE(aria_standin_fonts);
}

#include "score_render_runtime.cpp"
#include "score_render_open_save.cpp"
#include "score_render_corruption.cpp"
#include "score_render_edit_state.cpp"
#include "score_render_edit_commands.cpp"
#include "score_render_playback.cpp"
#include "score_render_export.cpp"
#include "score_render_pages.cpp"
#include "score_render_audio.cpp"
#include "score_render_private.cpp"
#include "score_render_core_facade.inc"
