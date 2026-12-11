package com.retroweather.tv;

import android.app.PendingIntent;
import android.appwidget.AppWidgetManager;
import android.appwidget.AppWidgetProvider;
import android.content.ComponentName;
import android.content.Context;
import android.content.Intent;
import android.content.SharedPreferences;
import android.os.Bundle;
import android.util.Log;
import android.view.View;
import android.widget.RemoteViews;

import org.json.JSONArray;
import org.json.JSONObject;

import java.text.SimpleDateFormat;
import java.util.Date;
import java.util.Locale;

/**
 * Retro Weather's home-screen widget (phone build; PHONE-WIDGET-ALERTS-PLAN.md, milestone P2).
 * It draws what the background check saved: the temperature, condition, high and low, the town,
 * any weather alert as a red stripe, and the next 3 days when it's tall enough. Tapping it opens the app.
 * (The build has no generated R class, so resources are looked up by name.)
 */
public class WeatherWidget extends AppWidgetProvider {
    private static final String TAG = "RetroWeather";

    /** Redraws every Retro Weather widget on the home screen (after each background check). */
    static void updateAll(Context ctx) {
        AppWidgetManager m = AppWidgetManager.getInstance(ctx);
        int[] ids = m.getAppWidgetIds(new ComponentName(ctx, WeatherWidget.class));
        for (int id : ids) draw(ctx, m, id);
    }

    @Override
    public void onUpdate(Context ctx, AppWidgetManager m, int[] ids) {
        for (int id : ids) draw(ctx, m, id);
        // A widget just added with nothing saved yet: get the weather now
        if (!ctx.getSharedPreferences(BackgroundCheck.PREFS, Context.MODE_PRIVATE).contains("weather")) {
            BackgroundCheck.schedule(ctx, false);
        }
    }

    @Override
    public void onAppWidgetOptionsChanged(Context ctx, AppWidgetManager m, int id, Bundle options) {
        draw(ctx, m, id);   // resized: show more or less
    }

    private static int res(Context ctx, String type, String name) {
        return ctx.getResources().getIdentifier(name, type, ctx.getPackageName());
    }

    private static int id(Context ctx, String name) { return res(ctx, "id", name); }

    static void draw(Context ctx, AppWidgetManager m, int widgetId) {
        SharedPreferences p = ctx.getSharedPreferences(BackgroundCheck.PREFS, Context.MODE_PRIVATE);

        // Size: under ~200dp wide shows only the icon and temperature; 110dp or taller adds 3 days;
        // 200dp tall and 300dp wide or more uses the big layout (everything about twice the size)
        Bundle o = m.getAppWidgetOptions(widgetId);
        int w = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 250);
        int h = o.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 60);
        boolean narrow = w < 200, tall = h >= 110, big = h >= 200 && w >= 300;
        RemoteViews v = new RemoteViews(ctx.getPackageName(), res(ctx, "layout", big ? "widget_big" : "widget"));
        v.setViewVisibility(id(ctx, "w_text"), narrow ? View.GONE : View.VISIBLE);

        String city = p.getString("city", "");
        v.setTextViewText(id(ctx, "w_city"), city.isEmpty() ? "RETRO WEATHER" : city.toUpperCase(Locale.US));
        try {
            String saved = p.getString("weather", null);
            if (saved != null) {
                JSONObject j = new JSONObject(saved);
                JSONObject c = j.getJSONObject("current");
                JSONObject d = j.getJSONObject("daily");
                int code = c.optInt("weather_code", 3);
                boolean day = c.optInt("is_day", 1) == 1;
                v.setTextViewText(id(ctx, "w_temp"), Math.round(c.optDouble("temperature_2m")) + "\u00B0");
                v.setImageViewResource(id(ctx, "w_icon"), res(ctx, "drawable", icon(code, day)));
                JSONArray hi = d.getJSONArray("temperature_2m_max"), lo = d.getJSONArray("temperature_2m_min");
                v.setTextViewText(id(ctx, "w_cond"), describe(code) + "  H " + Math.round(hi.optDouble(0)) + "\u00B0  L " + Math.round(lo.optDouble(0)) + "\u00B0");
                long at = p.getLong("weatherAt", 0);
                v.setTextViewText(id(ctx, "w_updated"), at > 0 ? "UPDATED " + new SimpleDateFormat("h:mm a", Locale.US).format(new Date(at)) : "");
                // The next 3 days
                JSONArray times = d.getJSONArray("time"), codes = d.getJSONArray("weather_code");
                for (int i = 1; i <= 3 && i < times.length(); i++) {
                    Date dd = new SimpleDateFormat("yyyy-MM-dd", Locale.US).parse(times.getString(i));
                    v.setTextViewText(id(ctx, "w_d" + i + "_name"), new SimpleDateFormat("EEE", Locale.US).format(dd).toUpperCase(Locale.US));
                    v.setImageViewResource(id(ctx, "w_d" + i + "_icon"), res(ctx, "drawable", icon(codes.optInt(i, 3), true)));
                    v.setTextViewText(id(ctx, "w_d" + i + "_temps"), Math.round(hi.optDouble(i)) + "\u00B0 / " + Math.round(lo.optDouble(i)) + "\u00B0");
                }
                v.setViewVisibility(id(ctx, "w_days"), tall && !narrow ? View.VISIBLE : View.GONE);
            }
        } catch (Exception e) {
            Log.w(TAG, "widget: couldn't read the saved weather: " + e);
        }

        // A weather alert: warnings first, then watches, then the rest
        String alert = topAlert(p.getString("alerts", "[]"));
        v.setTextViewText(id(ctx, "w_alert"), alert);
        v.setViewVisibility(id(ctx, "w_alert"), alert.isEmpty() || narrow ? View.GONE : View.VISIBLE);

        // Tapping the widget opens Retro Weather
        Intent open = new Intent(ctx, MainActivity.class).setFlags(Intent.FLAG_ACTIVITY_NEW_TASK | Intent.FLAG_ACTIVITY_CLEAR_TOP);
        v.setOnClickPendingIntent(id(ctx, "w_root"),
                PendingIntent.getActivity(ctx, 0, open, PendingIntent.FLAG_UPDATE_CURRENT | PendingIntent.FLAG_IMMUTABLE));
        m.updateAppWidget(widgetId, v);
    }

    /** "TORNADO WARNING" for the most serious alert in effect, or "" */
    private static String topAlert(String json) {
        try {
            JSONArray a = new JSONArray(json);
            String best = "";
            int bestRank = -1;
            for (int i = 0; i < a.length(); i++) {
                String ev = a.getJSONObject(i).optString("event");
                int rank = ev.endsWith("Warning") || ev.endsWith("Emergency") ? 2 : ev.endsWith("Watch") ? 1 : 0;
                if (rank > bestRank) { bestRank = rank; best = ev; }
            }
            if (a.length() > 1) best += "  (+" + (a.length() - 1) + " MORE)";
            return best.toUpperCase(Locale.US);
        } catch (Exception e) {
            return "";
        }
    }

    /** The same icon choice as the app (app.js iconFor) */
    static String icon(int code, boolean day) {
        if (code <= 1) return day ? "wx_sun" : "wx_moon";
        if (code == 2) return day ? "wx_partly" : "wx_partly_night";
        if (code == 3) return "wx_cloudy";
        if (code == 45 || code == 48) return "wx_fog";
        if ((code >= 51 && code <= 67) || (code >= 80 && code <= 82)) return "wx_rain";
        if ((code >= 71 && code <= 77) || code == 85 || code == 86) return "wx_snow";
        if (code >= 95) return "wx_thunder";
        return "wx_cloudy";
    }

    /** The same condition names as the app (app.js CONDITIONS) */
    static String describe(int code) {
        switch (code) {
            case 0: return "CLEAR";
            case 1: return "MOSTLY CLEAR";
            case 2: return "PARTLY CLOUDY";
            case 3: return "CLOUDY";
            case 45: return "FOG";
            case 48: return "FREEZING FOG";
            case 51: return "LIGHT DRIZZLE";
            case 53: return "DRIZZLE";
            case 55: return "HEAVY DRIZZLE";
            case 56: case 57: return "FREEZING DRIZZLE";
            case 61: return "LIGHT RAIN";
            case 63: return "RAIN";
            case 65: return "HEAVY RAIN";
            case 66: case 67: return "FREEZING RAIN";
            case 71: return "LIGHT SNOW";
            case 73: return "SNOW";
            case 75: return "HEAVY SNOW";
            case 77: return "SNOW GRAINS";
            case 80: case 81: return "RAIN SHOWERS";
            case 82: return "HEAVY SHOWERS";
            case 85: case 86: return "SNOW SHOWERS";
            case 95: return "T'STORMS";
            case 96: case 99: return "T'STORMS W/ HAIL";
            default: return "";
        }
    }
}
