package aria.skip

import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import com.google.android.gms.tasks.Tasks
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.UpdateAvailability
import skip.ui.UIApplication
import java.util.concurrent.TimeUnit

/// Google Play's in-app update, for the library's "A new version of Aria is available" banner
/// (AppUpdateChecker.swift). On iOS the same banner opens the App Store.
class AriaAppUpdate {
    /// The version code Play offers if it is newer than this install, otherwise 0.
    /// Waits for Play's answer, so call it off the main thread.
    fun availableVersionCode(): Int {
        val activity = UIApplication.shared.androidActivity ?: return 0
        return try {
            val info = Tasks.await(AppUpdateManagerFactory.create(activity).appUpdateInfo, 15, TimeUnit.SECONDS)
            if (info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE) info.availableVersionCode() else 0
        } catch (e: Exception) {
            // Not installed from Play (a sideloaded or debug build), offline, or Play too old.
            0
        }
    }

    /// Play's full-screen update, which installs and restarts the app; the Play listing if
    /// Play can't run it here.
    fun start() {
        val activity = UIApplication.shared.androidActivity ?: return
        val manager = AppUpdateManagerFactory.create(activity)
        val options = AppUpdateOptions.defaultOptions(AppUpdateType.IMMEDIATE)
        manager.appUpdateInfo.addOnCompleteListener { request ->
            val info = if (request.isSuccessful) request.result else null
            if (info != null
                && info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE
                && info.isUpdateTypeAllowed(options)
            ) {
                manager.startUpdateFlow(info, activity, options)
            } else {
                openListing()
            }
        }
    }

    private fun openListing() {
        val activity = UIApplication.shared.androidActivity ?: return
        val id = activity.packageName
        try {
            activity.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("market://details?id=$id")))
        } catch (e: ActivityNotFoundException) {
            activity.startActivity(Intent(Intent.ACTION_VIEW, Uri.parse("https://play.google.com/store/apps/details?id=$id")))
        }
    }
}
