package com.codbadonde.playgames;

import android.content.ContentProvider;
import android.content.ContentValues;
import android.content.Context;
import android.database.Cursor;
import android.net.Uri;
import android.util.Log;

import com.google.android.gms.games.PlayGamesSdk;

/**
 * Holds no content. Android creates providers before anything else in the app, so
 * this is where Google's library is started; it then signs the player in by
 * itself. Does nothing until the game has its Google project id.
 */
public final class PlayGamesStarter extends ContentProvider {
    static boolean started = false;

    @Override
    public boolean onCreate() {
        Context context = getContext().getApplicationContext();
        int id = context.getResources().getIdentifier("game_services_project_id", "string", context.getPackageName());
        if (id == 0 || context.getString(id).trim().isEmpty()) {
            return true;
        }
        try {
            PlayGamesSdk.initialize(context);
            started = true;
        } catch (RuntimeException e) {
            Log.w("PlayGames", "Google Play sign-in is off", e);  // the game must still open
        }
        return true;
    }

    @Override
    public Cursor query(Uri uri, String[] projection, String selection, String[] args, String order) {
        return null;
    }

    @Override
    public String getType(Uri uri) {
        return null;
    }

    @Override
    public Uri insert(Uri uri, ContentValues values) {
        return null;
    }

    @Override
    public int delete(Uri uri, String selection, String[] args) {
        return 0;
    }

    @Override
    public int update(Uri uri, ContentValues values, String selection, String[] args) {
        return 0;
    }
}
