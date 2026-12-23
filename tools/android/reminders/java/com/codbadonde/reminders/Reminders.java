package com.codbadonde.reminders;

import android.app.Activity;
import android.app.AlarmManager;
import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.net.Uri;
import android.os.Build;
import android.provider.Settings;
import android.util.Log;

import org.json.JSONArray;
import org.json.JSONException;
import org.json.JSONObject;

import java.text.ParseException;
import java.text.SimpleDateFormat;
import java.util.Locale;

/**
 * Notifications planned on the phone, with no server. The game (autoload
 * Reminders) hands over a list; it is kept in SharedPreferences and one alarm is
 * set for the next item. When it goes off, ReminderReceiver shows that item and
 * sets the alarm for the one after.
 *
 * What to say and when is decided in GDScript (ReminderPlan). Nothing here
 * depends on the app's name or ID.
 */
public final class Reminders {
    private static final String TAG = "Reminders";
    private static final String PREFS = "reminders";
    private static final String KEY_PLAN = "plan";
    private static final String KEY_CHANNELS = "channels";
    private static final int NOTIFICATION_ID = 1;
    /** A reminder this late (phone was off) is dropped, not shown at an odd hour. */
    static final long LATEST_MS = 2 * 60 * 60 * 1000L;

    private Reminders() {}

    public static int sdk() {
        return Build.VERSION.SDK_INT;
    }

    /** Whether Android lets this app show notifications right now. */
    public static boolean allowed(Context context) {
        return manager(context).areNotificationsEnabled();
    }

    /**
     * Replaces the whole plan. plan: [{"at": "2026-12-23T18:00:00" (local time),
     * "channel", "title", "text"}] in time order. channels: [{"id", "name"}].
     */
    public static void schedule(Context context, String plan, String channels) {
        prefs(context).edit().putString(KEY_PLAN, plan).putString(KEY_CHANNELS, channels).apply();
        try {
            makeChannels(context, new JSONArray(channels));
        } catch (JSONException e) {
            Log.w(TAG, "Bad channel list", e);
        }
        run(context, System.currentTimeMillis());
    }

    /** Takes away a reminder that is still showing (the player is here now). */
    public static void clearShown(Context context) {
        manager(context).cancel(NOTIFICATION_ID);
    }

    /** Android's own notification page for this app. */
    public static void openSettings(Activity activity) {
        Intent intent;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            intent = new Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS)
                    .putExtra(Settings.EXTRA_APP_PACKAGE, activity.getPackageName());
        } else {
            intent = new Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                    Uri.fromParts("package", activity.getPackageName(), null));
        }
        activity.startActivity(intent);
    }

    /** Shows what is due, forgets what has passed and sets the next alarm. */
    static synchronized void run(Context context, long now) {
        JSONArray later = new JSONArray();
        JSONObject due = null;
        long next = 0;
        try {
            JSONArray plan = new JSONArray(prefs(context).getString(KEY_PLAN, "[]"));
            for (int i = 0; i < plan.length(); i++) {
                JSONObject item = plan.getJSONObject(i);
                long at = timeOf(item);
                if (at > now) {
                    later.put(item);
                    next = next == 0 ? at : Math.min(next, at);
                } else if (now - at <= LATEST_MS) {
                    due = item;
                }
            }
        } catch (JSONException | ParseException e) {
            Log.w(TAG, "Bad plan, dropped", e);
            later = new JSONArray();
            due = null;
            next = 0;
        }
        prefs(context).edit().putString(KEY_PLAN, later.toString()).commit();
        if (due != null && allowed(context)) {
            show(context, due);
        }
        AlarmManager alarms = (AlarmManager) context.getSystemService(Context.ALARM_SERVICE);
        PendingIntent wake = PendingIntent.getBroadcast(context, 0, new Intent(context, ReminderReceiver.class),
                PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);
        if (next == 0) {
            alarms.cancel(wake);
        } else {
            // Inexact, so it needs no special permission. Android may be up to an hour late.
            alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next, wake);
        }
    }

    private static void show(Context context, JSONObject item) {
        Notification.Builder builder;
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            builder = new Notification.Builder(context, item.optString("channel"));
        } else {
            builder = new Notification.Builder(context);
        }
        String text = item.optString("text");
        builder.setSmallIcon(iconId(context))
                .setColor(0xFFFFB21A)
                .setContentTitle(item.optString("title"))
                .setContentText(text)
                .setStyle(new Notification.BigTextStyle().bigText(text))
                .setCategory(Notification.CATEGORY_REMINDER)
                .setAutoCancel(true);
        Intent open = context.getPackageManager().getLaunchIntentForPackage(context.getPackageName());
        if (open != null) {
            builder.setContentIntent(PendingIntent.getActivity(context, 1, open,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
        }
        manager(context).notify(NOTIFICATION_ID, builder.build());
    }

    private static int iconId(Context context) {
        int id = context.getResources().getIdentifier("ic_reminder", "drawable", context.getPackageName());
        return id != 0 ? id : context.getApplicationInfo().icon;
    }

    private static void makeChannels(Context context, JSONArray channels) throws JSONException {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
            return;
        }
        for (int i = 0; i < channels.length(); i++) {
            JSONObject c = channels.getJSONObject(i);
            manager(context).createNotificationChannel(new NotificationChannel(
                    c.getString("id"), c.getString("name"), NotificationManager.IMPORTANCE_DEFAULT));
        }
    }

    private static long timeOf(JSONObject item) throws JSONException, ParseException {
        return new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss", Locale.US).parse(item.getString("at")).getTime();
    }

    private static NotificationManager manager(Context context) {
        return (NotificationManager) context.getSystemService(Context.NOTIFICATION_SERVICE);
    }

    private static SharedPreferences prefs(Context context) {
        return context.getSharedPreferences(PREFS, Context.MODE_PRIVATE);
    }
}
