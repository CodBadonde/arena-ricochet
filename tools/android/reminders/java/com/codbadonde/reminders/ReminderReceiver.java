package com.codbadonde.reminders;

import android.content.BroadcastReceiver;
import android.content.Context;
import android.content.Intent;

/**
 * Woken by our own alarm, and by Android after a restart, an app update or a
 * clock change, all of which lose or move alarms.
 */
public class ReminderReceiver extends BroadcastReceiver {
    @Override
    public void onReceive(Context context, Intent intent) {
        Reminders.run(context, System.currentTimeMillis());
    }
}
