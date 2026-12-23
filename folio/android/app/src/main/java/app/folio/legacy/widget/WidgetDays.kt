package app.zan1456.folio.widget

/**
 * Lapozás a nagy órarend-widgetben. A napok a nap elejével (ms) szerepelnek,
 * csak azok, amelyeken van óra. A kiválasztott nap [KEEP_MS] után visszaáll
 * a maira (vagy a következő tanítási napra), hogy reggel ne a régi nap legyen ott.
 */
object WidgetDays {
    const val KEEP_MS = 10 * 60 * 1000L

    fun shown(days: List<Long>, default: Long, chosen: Long?, chosenAt: Long, now: Long): Long =
        if (chosen != null && chosen in days && now - chosenAt in 0 until KEEP_MS) chosen else default

    fun next(days: List<Long>, day: Long): Long? = days.filter { it > day }.minOrNull()

    fun previous(days: List<Long>, day: Long): Long? = days.filter { it < day }.maxOrNull()
}
