package com.retroweather.tv;

import android.app.Notification;
import android.app.NotificationChannel;
import android.app.NotificationManager;
import android.app.PendingIntent;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Build;
import android.util.Log;

import org.json.JSONArray;
import org.json.JSONObject;

import java.text.SimpleDateFormat;
import java.util.Calendar;
import java.util.Date;
import java.util.HashSet;
import java.util.Locale;
import java.util.Set;

/**
 * Weather alert notifications while Retro Weather is closed (phone build; PHONE-WIDGET-ALERTS-PLAN.md,
 * milestone P3). The background check hands it the alerts in effect; each new one that the PHONE ALERTS
 * setting covers is posted once. Warnings always sound; watches and advisories wait out QUIET HOURS.
 */
public class AlertNotifier {
    private static final String TAG = "RetroWeather";
    private static final String CH_WARN = "rw_warnings", CH_WATCH = "rw_watches";
    /** Engineer's menu choices, saved in BackgroundCheck.PREFS */
    static final String[] MODES = { "OFF", "WARNINGS", "WARNINGS + WATCHES" };
    static final String[] QUIET = { "OFF", "9 PM - 7 AM", "10 PM - 7 AM", "11 PM - 6 AM" };
    private static final int[][] QUIET_HOURS = { null, { 21, 7 }, { 22, 7 }, { 23, 6 } };

    static String pref(Context ctx, String name) {
        SharedPreferences p = ctx.getSharedPreferences(BackgroundCheck.PREFS, Context.MODE_PRIVATE);
        return "alerts".equals(name) ? p.getString("alertMode", MODES[1]) : p.getString("quietHours", QUIET[0]);
    }

    /** Steps a setting to its next choice and returns it */
    static String nextPref(Context ctx, String name) {
        String[] list = "alerts".equals(name) ? MODES : QUIET;
        String cur = pref(ctx, name);
        int i = 0;
        for (int k = 0; k < list.length; k++) if (list[k].equals(cur)) i = k;
        String next = list[(i + 1) % list.length];
        ctx.getSharedPreferences(BackgroundCheck.PREFS, Context.MODE_PRIVATE).edit()
                .putString("alerts".equals(name) ? "alertMode" : "quietHours", next).apply();
        return next;
    }

    /** 2 = warning or emergency, 1 = watch, 0 = advisory and the rest */
    static int rank(String event) {
        return event.endsWith("Warning") || event.endsWith("Emergency") ? 2 : event.endsWith("Watch") ? 1 : 0;
    }

    private static boolean quietNow(Context ctx) {
        String q = pref(ctx, "quiet");
        for (int k = 1; k < QUIET.length; k++) {
            if (QUIET[k].equals(q)) {
                int h = Calendar.getInstance().get(Calendar.HOUR_OF_DAY);
                int from = QUIET_HOURS[k][0], to = QUIET_HOURS[k][1];
                return h >= from || h < to;
            }
        }
        return false;
    }

    /** Called by the background check with the alerts in effect here (id, event, headline, area, ends). */
    static void notifyNew(Context ctx, JSONArray alerts) {
        SharedPreferences p = ctx.getSharedPreferences(BackgroundCheck.PREFS, Context.MODE_PRIVATE);
        String mode = pref(ctx, "alerts");
        int need = MODES[2].equals(mode) ? 1 : MODES[1].equals(mode) ? 2 : 99;
        boolean quiet = quietNow(ctx);
        Set<String> done = new HashSet<String>(p.getStringSet("notified", new HashSet<String>()));
        Set<String> keep = new HashSet<String>();
        for (int i = 0; i < alerts.length(); i++) {
            JSONObject a = alerts.optJSONObject(i);
            if (a == null) continue;
            String id = a.optString("id");
            if (done.contains(id)) { keep.add(id); continue; }
            int r = rank(a.optString("event"));
            if (r < need) continue;            // not covered by PHONE ALERTS (yet)
            if (r < 2 && quiet) continue;      // watches wait for quiet hours to end
            if (post(ctx, a, r)) keep.add(id);
        }
        // Remember only alerts still in effect, so the list never grows
        p.edit().putStringSet("notified", keep).apply();
    }

    /** Engineer's menu: a sample notification, to check they show on this device */
    static void test(Context ctx) {
        try {
            JSONObject a = new JSONObject();
            a.put("id", "test-" + System.currentTimeMillis());
            a.put("event", "Test Alert");
            a.put("area", "Retro Weather");
            a.put("ends", "");
            a.put("headline", "This is a test from the engineer's menu. No alert is in effect.");
            post(ctx, a, 2);
        } catch (Exception e) {
            Log.w(TAG, "test notification failed: " + e);
        }
    }

    private static boolean post(Context ctx, JSONObject a, int rank) {
        try {
            NotificationManager nm = (NotificationManager) ctx.getSystemService(Context.NOTIFICATION_SERVICE);
            if (nm == null) return false;
            if (Build.VERSION.SDK_INT >= 26) {
                nm.createNotificationChannel(new NotificationChannel(CH_WARN, "Weather warnings", NotificationManager.IMPORTANCE_HIGH));
                nm.createNotificationChannel(new NotificationChannel(CH_WATCH, "Weather watches", NotificationManager.IMPORTANCE_DEFAULT));
            }
            if (Build.VERSION.SDK_INT >= 24 && !nm.areNotificationsEnabled()) {
                Log.i(TAG, "alert not shown: notifications are off for Retro Weather");
                return false;   // try again next check, in case they're turned on
            }
            String event = a.optString("event");
            String until = untilText(a.optString("ends"));
            String area = a.optString("area");
            if (area.length() > 60) area = area.substring(0, 57) + "...";
            String text = (until.isEmpty() ? "" : until + " — ") + area;

            // Tapping it opens Retro Weather on its alert page
            Intent open = new Intent(ctx, MainActivity.class)
                    .putExtra(MainActivity.EXTRA_PAGE, "alert")
                    .setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP | Intent.FLAG_ACTIVITY_SINGLE_TOP);
            int nid = a.optString("id").hashCode();
            PendingIntent pi = PendingIntent.getActivity(ctx, nid, open,
                    PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE);

            Notification.Builder b = Build.VERSION.SDK_INT >= 26
                    ? new Notification.Builder(ctx, rank >= 2 ? CH_WARN : CH_WATCH)
                    : new Notification.Builder(ctx);
            b.setSmallIcon(android.R.drawable.stat_sys_warning)
                    .setContentTitle(event)
                    .setContentText(text)
                    .setStyle(new Notification.BigTextStyle().bigText(text + "\n" + a.optString("headline")))
                    .setContentIntent(pi)
                    .setAutoCancel(true)
                    .setColor(0xFFD00000)
                    .setCategory(Notification.CATEGORY_EVENT);
            if (Build.VERSION.SDK_INT < 26) b.setPriority(rank >= 2 ? Notification.PRIORITY_HIGH : Notification.PRIORITY_DEFAULT)
                    .setDefaults(Notification.DEFAULT_ALL);
            nm.notify(nid, b.build());
            Log.i(TAG, "alert notification: " + event);
            return true;
        } catch (Exception e) {
            Log.w(TAG, "alert notification failed: " + e);
            return false;
        }
    }

    /** "until 4:45 PM" (or "until Sat 4:45 PM" if not today) from the alert's ISO end time */
    private static String untilText(String iso) {
        if (iso == null || iso.length() < 19) return "";
        try {
            // "2026-12-11T16:45:00-06:00": drop the colon in the offset for the Z pattern
            String s = iso.length() >= 25 ? iso.substring(0, 22) + iso.substring(23) : iso;
            Date d = new SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ssZ", Locale.US).parse(s);
            Calendar c = Calendar.getInstance(), now = Calendar.getInstance();
            c.setTime(d);
            boolean today = c.get(Calendar.DAY_OF_YEAR) == now.get(Calendar.DAY_OF_YEAR) && c.get(Calendar.YEAR) == now.get(Calendar.YEAR);
            return "until " + new SimpleDateFormat(today ? "h:mm a" : "EEE h:mm a", Locale.US).format(d);
        } catch (Exception e) {
            return "";
        }
    }
}
