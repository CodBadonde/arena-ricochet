package com.codbadonde.exitinfo;

import android.app.ActivityManager;
import android.app.ApplicationExitInfo;
import android.content.Context;
import android.os.Build;

import java.util.List;

/**
 * Why Android says this app closed last time. The game (autoload Insights) asks
 * once at the start, and only if the player agreed to crash reports. Needs no
 * permission: Android tells every app about itself, from Android 11.
 */
public final class ExitInfo {
    private static final int MOST = 5;

    private ExitInfo() {}

    /**
     * "native 11" (crashed, with the signal), "java", "frozen", "memory", "other", or
     * "none" if nothing was written down since then. "" before Android 11.
     *
     * @param since Unix time in seconds, as text
     */
    public static String last(Context context, String since) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) {
            return "";
        }
        try {
            ActivityManager manager = (ActivityManager) context.getSystemService(Context.ACTIVITY_SERVICE);
            List<ApplicationExitInfo> exits =
                    manager.getHistoricalProcessExitReasons(context.getPackageName(), 0, MOST);
            for (ApplicationExitInfo exit : exits) {  // newest first
                // Libraries can have processes of their own, called "package:name"
                boolean game = context.getPackageName().equals(exit.getProcessName());
                if (game && exit.getTimestamp() / 1000 >= Long.parseLong(since)) {
                    return describe(exit);
                }
            }
            return "none";
        } catch (RuntimeException e) {  // some phones' own Android versions misbehave here
            return "";
        }
    }

    private static String describe(ApplicationExitInfo exit) {
        switch (exit.getReason()) {
            case ApplicationExitInfo.REASON_CRASH_NATIVE:
                return "native " + exit.getStatus();
            case ApplicationExitInfo.REASON_CRASH:
                return "java";
            case ApplicationExitInfo.REASON_ANR:
                return "frozen";
            case ApplicationExitInfo.REASON_LOW_MEMORY:
                return "memory";
            default:
                return "other";
        }
    }
}
