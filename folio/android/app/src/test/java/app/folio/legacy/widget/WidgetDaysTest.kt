package app.zan1456.folio.widget

import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Test

class WidgetDaysTest {
    private val days = listOf(100L, 200L, 500L) // three school days, a gap between
    private val now = 1_000_000L

    @Test fun `without paging the default day is shown`() {
        assertEquals(200L, WidgetDays.shown(days, 200L, null, 0L, now))
    }

    @Test fun `a chosen day stays for ten minutes`() {
        assertEquals(500L, WidgetDays.shown(days, 200L, 500L, now - 9 * 60_000L, now))
        assertEquals(200L, WidgetDays.shown(days, 200L, 500L, now - 11 * 60_000L, now))
    }

    @Test fun `a chosen day that is no longer in the timetable is dropped`() {
        assertEquals(200L, WidgetDays.shown(days, 200L, 300L, now, now))
    }

    @Test fun `neighbours skip days without lessons and stop at the ends`() {
        assertEquals(500L, WidgetDays.next(days, 200L))
        assertEquals(100L, WidgetDays.previous(days, 200L))
        assertNull(WidgetDays.next(days, 500L))
        assertNull(WidgetDays.previous(days, 100L))
    }
}
