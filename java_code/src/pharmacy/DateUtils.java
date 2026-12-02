// Owner: Member 3 — Java counterpart of lib/extensions/date_ext.dart
package pharmacy;

import java.time.LocalDate;
import java.time.temporal.ChronoUnit;

/**
 * Java has no extension methods, so date helpers live in a static utility
 * class and are called as {@code DateUtils.daysUntil(expiry, today)} instead
 * of Dart's {@code expiry.daysUntil(today)}.
 */
public final class DateUtils {
    private DateUtils() {}

    public static long daysUntil(LocalDate date, LocalDate from) {
        return ChronoUnit.DAYS.between(from, date);
    }

    public static boolean isExpiredOn(LocalDate expiry, LocalDate today) {
        return daysUntil(expiry, today) < 0;
    }

    public static boolean isExpiringSoon(LocalDate expiry, LocalDate today, int withinDays) {
        long days = daysUntil(expiry, today);
        return days >= 0 && days <= withinDays;
    }
}
