package app.zan1456.folio.widget

/** Szünet vagy szünnap a Tanév rendjéből; [end] az utána következő nap eleje. */
data class SchoolBreak(
    val title: String,
    val emoji: String,
    val start: Long,
    val end: Long,
    /** Az első tanítási nap eleje. */
    val back: Long,
)

/** Mikor mutasson a widget órák helyett szünetet. */
object WidgetBreaks {
    private const val DAY_MS = 24 * 60 * 60 * 1000L

    /** Ennyivel előtte már kiírjuk, ha addig nincs óra (péntek délután a hétfői szünetet). */
    private const val AHEAD_MS = 4 * DAY_MS

    /**
     * [nextLesson]: a mostani vagy a következő óra kezdete, null ha nincs.
     * A ma még hátralévő óra és a holnapi, szünet utáni óra fontosabb a szünetnél.
     */
    fun shown(breaks: List<SchoolBreak>, nextLesson: Long?, now: Long, tomorrow: Long): SchoolBreak? {
        if (nextLesson != null && nextLesson < tomorrow) return null
        val b = breaks.filter { it.end > now && it.start <= now + AHEAD_MS }
            .minByOrNull { it.start } ?: return null
        if (nextLesson != null) {
            if (b.start > now && nextLesson < b.start) return null
            // Az utolsó szüneti napon már a másnapi órarend kell.
            if (b.end <= tomorrow && nextLesson < tomorrow + DAY_MS) return null
        }
        return b
    }

    /** Hány nap van még hátra a mai után (óraátállításnál is egész nap). */
    fun daysLeft(b: SchoolBreak, today: Long): Int =
        Math.round((b.end - today).toDouble() / DAY_MS).toInt() - 1
}
