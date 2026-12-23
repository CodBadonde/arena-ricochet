package com.codbadonde.playgames;

import android.app.Activity;
import android.util.Log;

import com.google.android.gms.games.AuthenticationResult;
import com.google.android.gms.games.GamesSignInClient;
import com.google.android.gms.games.PlayGames;
import com.google.android.gms.tasks.Task;

/**
 * Gets a one-time code from Google Play that the game's server can check. Called
 * from GDScript (autoload GooglePlay), which starts it and then asks for state()
 * until it is no longer WORKING. Google answers on Android's main thread and the
 * game asks from its own, hence the locks.
 */
public final class PlayGamesBridge {
    private static final String TAG = "PlayGames";
    private static final int IDLE = 0;
    private static final int WORKING = 1;

    private static int state = IDLE;
    private static String code = "";
    /** Counts requests, so a late answer to an old one is ignored. */
    private static int request = 0;

    private PlayGamesBridge() {}

    public static synchronized int state() {
        return state;
    }

    /** The code, once; "" if the player isn't signed in or it failed. */
    public static synchronized String takeCode() {
        String out = code;
        code = "";
        return out;
    }

    /** With ask, a player who isn't signed in sees Google's sign-in page. */
    public static void start(Activity activity, String clientId, boolean ask) {
        final int mine;
        synchronized (PlayGamesBridge.class) {
            mine = ++request;
            code = "";
            state = WORKING;
        }
        if (!PlayGamesStarter.started) {
            finish(mine, "");
            return;
        }
        activity.runOnUiThread(() -> {
            try {
                GamesSignInClient client = PlayGames.getGamesSignInClient(activity);
                client.isAuthenticated().addOnCompleteListener(task -> {
                    if (signedIn(task)) {
                        requestCode(mine, client, clientId);
                    } else if (ask) {
                        client.signIn().addOnCompleteListener(asked -> {
                            if (signedIn(asked)) {
                                requestCode(mine, client, clientId);
                            } else {
                                finish(mine, "");
                            }
                        });
                    } else {
                        finish(mine, "");
                    }
                });
            } catch (RuntimeException e) {
                Log.w(TAG, "Google Play sign-in failed", e);
                finish(mine, "");
            }
        });
    }

    private static boolean signedIn(Task<AuthenticationResult> task) {
        return task.isSuccessful() && task.getResult().isAuthenticated();
    }

    private static void requestCode(int mine, GamesSignInClient client, String clientId) {
        client.requestServerSideAccess(clientId, /* forceRefreshToken= */ false).addOnCompleteListener(task -> {
            if (!task.isSuccessful()) {
                Log.w(TAG, "No code from Google Play", task.getException());
            }
            finish(mine, task.isSuccessful() ? task.getResult() : "");
        });
    }

    private static synchronized void finish(int mine, String result) {
        if (mine != request) {
            return;
        }
        code = result == null ? "" : result;
        state = IDLE;
    }
}
