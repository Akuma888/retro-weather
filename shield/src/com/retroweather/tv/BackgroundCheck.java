package com.retroweather.tv;

import android.app.job.JobInfo;
import android.app.job.JobParameters;
import android.app.job.JobScheduler;
import android.app.job.JobService;
import android.content.ComponentName;
import android.content.Context;
import android.content.SharedPreferences;
import android.util.Log;

import org.json.JSONArray;
import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.util.Locale;

/**
 * The phone build's check while Retro Weather is closed (PHONE-WIDGET-ALERTS-PLAN.md, milestone P1).
 * About every 15 minutes, with a network, it fetches the weather (at most every 30 minutes) and the
 * National Weather Service's active alerts for the last place the app saw. The results are saved for
 * the widget (P2) and alert notifications (P3). The Shield build never schedules it.
 */
public class BackgroundCheck extends JobService {
    private static final String TAG = "RetroWeather";
    private static final String USER_AGENT = "RetroWeather/1.1 (personal app)";
    static final String PREFS = "rw_background";
    private static final int JOB_PERIODIC = 1;
    private static final int JOB_NOW = 2;
    private static final long PERIOD_MS = 15 * 60 * 1000;
    private static final long WEATHER_EVERY_MS = 30 * 60 * 1000;

    // ---------- scheduling ----------

    /** Starts the 15-minute check if it isn't already scheduled, and runs one check soon (unless one ran
     *  in the last 5 minutes; force = always, for the engineer's menu). */
    static void schedule(Context ctx, boolean force) {
        try {
            scheduleJobs(ctx, force);
        } catch (Exception e) {
            // Never let the background check stop the app from opening
            Log.w(TAG, "couldn't schedule the background check: " + e);
        }
    }

    private static void scheduleJobs(Context ctx, boolean force) {
        JobScheduler js = (JobScheduler) ctx.getSystemService(Context.JOB_SCHEDULER_SERVICE);
        if (js == null) return;
        ComponentName me = new ComponentName(ctx, BackgroundCheck.class);
        boolean have = false;
        for (JobInfo j : js.getAllPendingJobs()) if (j.getId() == JOB_PERIODIC) have = true;
        if (!have) {
            js.schedule(new JobInfo.Builder(JOB_PERIODIC, me)
                    .setPeriodic(PERIOD_MS)
                    .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
                    .setPersisted(true)   // survives a restart (RECEIVE_BOOT_COMPLETED)
                    .build());
            Log.i(TAG, "background check scheduled every 15 minutes");
        }
        // And one right away, so the saved results are fresh for the place just saved
        long last = ctx.getSharedPreferences(PREFS, MODE_PRIVATE).getLong("lastCheck", 0);
        if (!force && System.currentTimeMillis() - last < 5 * 60 * 1000) return;
        js.schedule(new JobInfo.Builder(JOB_NOW, me)
                .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)
                .setOverrideDeadline(60 * 1000)
                .build());
    }

    /** Saves the place the app is showing; the background check uses it while the app is closed. */
    static void savePlace(Context ctx, double lat, double lon, String city, String region) {
        ctx.getSharedPreferences(PREFS, MODE_PRIVATE).edit()
                // 4 decimals (about 10 m): the most the Weather Service's point lookups accept
                .putString("lat", String.format(Locale.US, "%.4f", lat))
                .putString("lon", String.format(Locale.US, "%.4f", lon))
                .putString("city", city)
                .putString("region", region)
                .putLong("placeAt", System.currentTimeMillis())
                .apply();
    }

    /** For the engineer's menu: what the last background check did, as JSON (or "" if none yet). */
    static String status(Context ctx) {
        SharedPreferences p = ctx.getSharedPreferences(PREFS, MODE_PRIVATE);
        if (!p.contains("lastCheck")) return "";
        try {
            JSONObject o = new JSONObject();
            o.put("lastCheck", p.getLong("lastCheck", 0));
            o.put("ok", p.getBoolean("lastOk", false));
            o.put("city", p.getString("city", ""));
            o.put("weatherAt", p.getLong("weatherAt", 0));
            o.put("alertsAt", p.getLong("alertsAt", 0));
            o.put("alertCount", p.getInt("alertCount", 0));
            return o.toString();
        } catch (Exception e) {
            return "";
        }
    }

    // ---------- the job ----------

    @Override
    public boolean onStartJob(final JobParameters params) {
        new Thread(new Runnable() {
            @Override public void run() {
                check(getApplicationContext());
                jobFinished(params, false);
            }
        }).start();
        return true;   // still working, on the thread above
    }

    @Override
    public boolean onStopJob(JobParameters params) {
        return true;   // stopped early (no network any more): try again
    }

    static void check(Context ctx) {
        SharedPreferences p = ctx.getSharedPreferences(PREFS, MODE_PRIVATE);
        String lat = p.getString("lat", null), lon = p.getString("lon", null);
        if (lat == null || lon == null) {
            Log.i(TAG, "background check: no saved place yet (open Retro Weather once)");
            return;
        }
        long now = System.currentTimeMillis();
        SharedPreferences.Editor ed = p.edit();
        boolean ok = true;

        // Weather for the widget: current conditions, today's high and low, and 3 days
        if (now - p.getLong("weatherAt", 0) >= WEATHER_EVERY_MS - 60 * 1000) {
            String w = get("https://api.open-meteo.com/v1/forecast?latitude=" + lat + "&longitude=" + lon
                    + "&current=temperature_2m,weather_code,is_day"
                    + "&daily=weather_code,temperature_2m_max,temperature_2m_min"
                    + "&temperature_unit=fahrenheit&timezone=auto&forecast_days=4");
            if (w != null && w.contains("\"current\"")) {
                ed.putString("weather", w).putLong("weatherAt", now);
            } else {
                ok = false;
            }
        }

        // Active NWS alerts here, kept short: id, event, headline, severity, ends
        String a = get("https://api.weather.gov/alerts/active?point=" + lat + "," + lon);
        if (a != null) {
            try {
                JSONArray feats = new JSONObject(a).getJSONArray("features");
                JSONArray out = new JSONArray();
                for (int i = 0; i < feats.length(); i++) {
                    JSONObject pr = feats.getJSONObject(i).getJSONObject("properties");
                    JSONObject x = new JSONObject();
                    x.put("id", pr.optString("id"));
                    x.put("event", pr.optString("event"));
                    x.put("headline", pr.optString("headline"));
                    x.put("severity", pr.optString("severity"));
                    x.put("area", pr.optString("areaDesc"));
                    x.put("ends", pr.optString("ends", pr.optString("expires")));
                    out.put(x);
                }
                ed.putString("alerts", out.toString()).putLong("alertsAt", now).putInt("alertCount", out.length());
                AlertNotifier.notifyNew(ctx, out);
            } catch (Exception e) {
                Log.w(TAG, "background check: couldn't read alerts: " + e);
                ok = false;
            }
        } else {
            ok = false;
        }

        ed.putLong("lastCheck", now).putBoolean("lastOk", ok).commit();
        // The home-screen widget shows what was just saved
        try { WeatherWidget.updateAll(ctx); } catch (Exception e) { Log.w(TAG, "widget update failed: " + e); }
        Log.i(TAG, String.format(Locale.US, "background check for %s: %s, %d alert(s)",
                p.getString("city", "?"), ok ? "ok" : "partly failed", p.getInt("alertCount", 0)));
    }

    /** The body of a GET, or null on any failure. */
    private static String get(String url) {
        HttpURLConnection c = null;
        try {
            c = (HttpURLConnection) new URL(url).openConnection();
            c.setConnectTimeout(15000);
            c.setReadTimeout(15000);
            c.setRequestProperty("User-Agent", USER_AGENT);
            c.setRequestProperty("Accept", "application/geo+json, application/json");
            if (c.getResponseCode() != 200) {
                Log.w(TAG, "background check: " + url + " -> " + c.getResponseCode());
                return null;
            }
            InputStream in = c.getInputStream();
            ByteArrayOutputStream out = new ByteArrayOutputStream();
            byte[] buf = new byte[16384];
            int n;
            while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
            in.close();
            return out.toString("UTF-8");
        } catch (Exception e) {
            Log.w(TAG, "background check: " + url + " failed: " + e);
            return null;
        } finally {
            if (c != null) c.disconnect();
        }
    }
}
