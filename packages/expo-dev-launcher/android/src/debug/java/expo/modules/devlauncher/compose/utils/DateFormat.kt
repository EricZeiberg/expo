package expo.modules.devlauncher.compose.utils

import android.text.format.DateUtils
import kotlinx.datetime.format.DateTimeComponents.Formats.ISO_DATE_TIME_OFFSET
import kotlin.time.ExperimentalTime

object DateFormat {
  @OptIn(ExperimentalTime::class)
  fun formatUpdateDate(date: String?): String {
    return date ?.let {
      val timestamp = ISO_DATE_TIME_OFFSET
        .parse(it)
        .toInstantUsingOffset()
        .toEpochMilliseconds()
      DateUtils.getRelativeTimeSpanString(
        timestamp,
        System.currentTimeMillis(),
        DateUtils.MINUTE_IN_MILLIS,
        DateUtils.FORMAT_ABBREV_RELATIVE
      ).toString()
    } ?: "Unknown time"
  }
}
