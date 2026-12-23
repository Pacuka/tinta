package app.zan1456.folio.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class WidgetBreaksTest {
    private val day = 24 * 60 * 60 * 1000L
    private val hour = 60 * 60 * 1000L
    private val winter = SchoolBreak("Téli szünet", "", 10 * day, 20 * day, 20 * day)
    private val spring = SchoolBreak("Tavaszi szünet", "", 90 * day, 95 * day, 95 * day)
    private val all = listOf(winter, spring)

    /** [today]: hányadik nap, délután háromkor. */
    private fun shown(today: Int, nextLesson: Long?) =
        WidgetBreaks.shown(all, nextLesson, today * day + 15 * hour, (today + 1) * day)

    @Test fun `during the break it is shown`() {
        assertEquals(winter, shown(12, null))
        assertEquals(winter, shown(12, 20 * day + 8 * hour))
    }

    @Test fun `on the last school day only after the last lesson`() {
        assertNull(shown(9, 9 * day + 16 * hour))
        assertEquals(winter, shown(9, null))
        assertEquals(winter, shown(7, 20 * day + 8 * hour)) // only a weekend between
    }

    @Test fun `lessons before the break come first`() {
        assertNull(shown(8, 9 * day + 8 * hour))
    }

    @Test fun `the last day shows the lessons of the next one`() {
        assertNull(shown(19, 20 * day + 8 * hour))
        assertEquals(winter, shown(19, null))
    }

    @Test fun `a far away break is not shown`() {
        assertNull(shown(30, null))
    }

    @Test fun `days left`() {
        assertEquals(9, WidgetBreaks.daysLeft(winter, 10 * day))
        assertEquals(0, WidgetBreaks.daysLeft(winter, 19 * day))
    }
}
