package com.codbadonde.exitinfo;

import static org.junit.Assert.assertEquals;
import static org.robolectric.Shadows.shadowOf;

import android.app.ActivityManager;
import android.app.ApplicationExitInfo;
import android.content.Context;
import android.os.Build;

import org.junit.Before;
import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.annotation.Config;
import org.robolectric.shadows.ShadowActivityManager;
import org.robolectric.util.ReflectionHelpers;

/** Runs the library against real Android code on a computer (Robolectric). */
@RunWith(RobolectricTestRunner.class)
@Config(sdk = 34, manifest = Config.NONE)
public class ExitInfoTest {
    private Context context;

    @Before
    public void setUp() {
        context = RuntimeEnvironment.getApplication();
    }

    @Test
    public void saysWhyItClosed() {
        assertEquals("none", ExitInfo.last(context, "0"));
        add(context.getPackageName(), ApplicationExitInfo.REASON_CRASH_NATIVE, 11, 5000);
        assertEquals("native 11", ExitInfo.last(context, "5"));
        assertEquals("none", ExitInfo.last(context, "6"));
        add(context.getPackageName(), ApplicationExitInfo.REASON_ANR, 0, 6000);
        assertEquals("frozen", ExitInfo.last(context, "5"));
        add(context.getPackageName(), ApplicationExitInfo.REASON_LOW_MEMORY, 0, 7000);
        assertEquals("memory", ExitInfo.last(context, "5"));
        add(context.getPackageName(), ApplicationExitInfo.REASON_CRASH, 0, 8000);
        assertEquals("java", ExitInfo.last(context, "5"));
        add(context.getPackageName(), ApplicationExitInfo.REASON_USER_REQUESTED, 0, 9000);
        assertEquals("other", ExitInfo.last(context, "5"));
    }

    @Test
    public void onlyLooksAtTheGame() {
        add(context.getPackageName() + ":other", ApplicationExitInfo.REASON_CRASH, 0, 5000);
        assertEquals("none", ExitInfo.last(context, "0"));
    }

    @Test
    public void cannotSayBeforeAndroid11() {
        // Not @Config(sdk = 29): that downloads a whole extra Android
        int now = Build.VERSION.SDK_INT;
        ReflectionHelpers.setStaticField(Build.VERSION.class, "SDK_INT", 29);
        try {
            assertEquals("", ExitInfo.last(context, "0"));
        } finally {
            ReflectionHelpers.setStaticField(Build.VERSION.class, "SDK_INT", now);  // the other tests share it
        }
    }

    private void add(String process, int reason, int status, long at) {
        ActivityManager manager = (ActivityManager) context.getSystemService(Context.ACTIVITY_SERVICE);
        shadowOf(manager).addApplicationExitInfo(ShadowActivityManager.ApplicationExitInfoBuilder.newBuilder()
                .setProcessName(process).setReason(reason).setStatus(status).setTimestamp(at).build());
    }
}
