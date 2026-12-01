package app.zan1456.folio.appicon

import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager

/// Ünnepi ikonok: a manifestben minden ikon egy activity-alias
/// (app.zan1456.folio.Icon_<név>), mindig pontosan egy engedélyezett.
object AppIconSwitcher {
    val NAMES = listOf(
        "alap", "szulinap", "szilveszter", "tel", "valentin", "kokarda", "husvet",
        "ballagas", "froccs", "halloween", "karacsony", "fenyo"
    )

    private fun component(context: Context, name: String) =
        ComponentName(context.packageName, "app.zan1456.folio.Icon_$name")

    /// Az éppen engedélyezett ikon neve.
    fun current(context: Context): String {
        val pm = context.packageManager
        for (name in NAMES) {
            val state = pm.getComponentEnabledSetting(component(context, name))
            val enabled = when (state) {
                PackageManager.COMPONENT_ENABLED_STATE_ENABLED -> true
                // a manifest alapértéke: csak az alap engedélyezett
                PackageManager.COMPONENT_ENABLED_STATE_DEFAULT -> name == "alap"
                else -> false
            }
            if (enabled) return name
        }
        return "alap"
    }

    /// Átvált [name]-re. Előbb az újat kapcsolja be, aztán a régit ki, hogy
    /// egy pillanatig se maradjon az app indítóikon nélkül.
    fun set(context: Context, name: String): Boolean {
        if (name !in NAMES) return false
        val pm = context.packageManager
        if (current(context) == name) return true
        pm.setComponentEnabledSetting(
            component(context, name),
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
            PackageManager.DONT_KILL_APP
        )
        for (other in NAMES) {
            if (other == name) continue
            pm.setComponentEnabledSetting(
                component(context, other),
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                PackageManager.DONT_KILL_APP
            )
        }
        return true
    }
}
