package com.codbadonde.reminders;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNull;
import static org.robolectric.Shadows.shadowOf;

import android.app.AlarmManager;
import android.app.NotificationManager;
import android.content.Context;
import android.content.Intent;

import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.annotation.Config;

import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;
import java.util.SimpleTimeZone;
import java.util.TimeZone;

/** Runs the library against real Android code on a computer (Robolectric). */
@RunWith(RobolectricTestRunner.class)
@Config(sdk = 34, manifest = Config.NONE)
public class RemindersTest {
    private static final long HOUR = 3600000L;
    private static final String CHANNELS =
            "[{\"id\":\"daily\",\"name\":\"Daily\"},{\"id\":\"events\",\"name\":\"Events\"}]";

    private Context context;
    private NotificationManager notifications;
    private AlarmManager alarms;
    private long now;

    @Before
    public void setUp() {
        context = RuntimeEnvironment.getApplication();
        notifications = (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
        alarms = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        now = System.currentTimeMillis() / 1000 * 1000;
    }

    @Test
    public void showsEachOnceAndSetsTheNextAlarm() {
        Reminders.schedule(context, plan(item(1, "A"), item(25, "B"), item(49, "C")), CHANNELS);
        assertEquals(2, notifications.getNotificationChannels().size());
        assertEquals(0, shown());
        assertEquals(now + HOUR, nextAlarm());

        Reminders.run(context, now + HOUR + 60000);
        assertEquals("A", title());
        assertEquals(now + 25 * HOUR, nextAlarm());

        Reminders.clearShown(context);
        Reminders.run(context, now + HOUR + 120000);
        assertEquals("not shown twice", 0, shown());

        // The phone was off when B was due and came back five hours later
        Reminders.run(context, now + 30 * HOUR);
        assertEquals("too late to show", 0, shown());
        assertEquals(now + 49 * HOUR, nextAlarm());

        Reminders.run(context, now + 49 * HOUR + 60000);
        assertEquals("C", title());
        assertNull(shadowOf(alarms).peekNextScheduledAlarm());
    }

    @Test
    public void aNewPlanReplacesTheOldOne() {
        Reminders.schedule(context, plan(item(1, "A")), CHANNELS);
        Reminders.schedule(context, plan(item(2, "B")), CHANNELS);
        assertEquals(1, shadowOf(alarms).getScheduledAlarms().size());
        assertEquals(now + 2 * HOUR, nextAlarm());
        Reminders.schedule(context, "[]", CHANNELS);
        assertEquals(0, shadowOf(alarms).getScheduledAlarms().size());
    }

    @Test
    public void staysQuietWhenBlockedOrBroken() {
        shadowOf(notifications).setNotificationsEnabled(false);
        assertFalse(Reminders.allowed(context));
        Reminders.schedule(context, plan(item(1, "A")), CHANNELS);
        Reminders.run(context, now + HOUR + 60000);
        assertEquals(0, shown());
        Reminders.schedule(context, "nonsense", "also nonsense");
        assertEquals(0, shadowOf(alarms).getScheduledAlarms().size());
    }

    @Test
    public void keepsTheLocalHourInANewTimeZone() {
        TimeZone home = TimeZone.getDefault();
        try {
            Reminders.schedule(context, plan(item(10, "A")), CHANNELS);
            TimeZone.setDefault(new SimpleTimeZone(home.getOffset(now) + (int) (2 * HOUR), "away"));
            new ReminderReceiver().onReceive(context, new Intent(Intent.ACTION_TIMEZONE_CHANGED));
            assertEquals(now + 8 * HOUR, nextAlarm());
        } finally {
            TimeZone.setDefault(home);
        }
    }

    private String item(long hours, String title) {
        String at = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US).format(new Date(now + hours * HOUR));
        return "{\"at\":\"" + at + "\",\"channel\":\"daily\",\"title\":\"" + title + "\",\"text\":\"text\"}";
    }

    private static String plan(String... items) {
        return "[" + String.join(",", items) + "]";
    }

    private int shown() {
        return shadowOf(notifications).size();
    }

    private String title() {
        return shadowOf(notifications).getAllNotifications().get(0).extras.getString("android.title");
    }

    private long nextAlarm() {
        return shadowOf(alarms).peekNextScheduledAlarm().getTriggerAtMs();
    }
}
