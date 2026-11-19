package com.retroweather.tv;

import android.Manifest;
import android.content.pm.PackageManager;
import android.location.Address;
import android.location.Geocoder;
import android.location.Location;
import android.location.LocationManager;
import android.os.Build;
import android.os.Handler;
import android.os.Looper;
import android.service.dreams.DreamService;
import android.speech.tts.TextToSpeech;
import android.speech.tts.UtteranceProgressListener;
import android.util.Log;
import android.webkit.JavascriptInterface;
import android.webkit.WebChromeClient;
import android.webkit.WebSettings;
import android.webkit.WebView;

import org.json.JSONObject;

import java.io.ByteArrayOutputStream;
import java.io.InputStream;
import java.net.HttpURLConnection;
import java.net.URL;
import java.util.List;
import java.util.Locale;

/**
 * Retro Weather as an Android screen saver ("Daydream"): pick it under Settings > Display >
 * Screen saver, and it shows whenever the device is charging (or docked) and idle.
 * It runs the same web app (assets/index.html) as MainActivity, with the same bridge to the page.
 * A touch ends the screen saver, like any other.
 */
public class WeatherDream extends DreamService {
    private static final String TAG = "RetroWeather";
    private static final String USER_AGENT = "RetroWeather/1.1 (personal app)";

    private WebView web;
    private TextToSpeech tts;
    private final Handler ui = new Handler(Looper.getMainLooper());
    private volatile String lastLocationJson = "";

    @Override
    public void onAttachedToWindow() {
        super.onAttachedToWindow();
        setInteractive(false);   // a touch wakes the device, as with any screen saver
        setFullscreen(true);
        setScreenBright(true);   // the app does its own night dimming

        web = new WebView(this);
        web.setBackgroundColor(0xFF0A1450);
        WebSettings s = web.getSettings();
        s.setJavaScriptEnabled(true);
        s.setDomStorageEnabled(true);
        s.setMediaPlaybackRequiresUserGesture(false);
        s.setAllowFileAccess(true);
        s.setUseWideViewPort(true);
        s.setLoadWithOverviewMode(true);
        web.setWebChromeClient(new WebChromeClient());
        web.addJavascriptInterface(new Bridge(), "Android");
        setContentView(web);
        web.loadUrl("file:///android_asset/index.html");

        tts = new TextToSpeech(this, new TextToSpeech.OnInitListener() {
            @Override
            public void onInit(int status) {
                if (status != TextToSpeech.SUCCESS) return;
                tts.setLanguage(Locale.US);
                tts.setOnUtteranceProgressListener(new UtteranceProgressListener() {
                    @Override public void onStart(String id) { }
                    @Override public void onDone(String id) { js("window.onSpeechDone && onSpeechDone()"); }
                    @Override public void onError(String id) { js("window.onSpeechDone && onSpeechDone()"); }
                });
            }
        });
        findLocation();
    }

    @Override
    public void onDetachedFromWindow() {
        if (tts != null) tts.shutdown();
        if (web != null) { web.destroy(); web = null; }
        super.onDetachedFromWindow();
    }

    // The location the device already knows (a screen saver can't ask for permission; the app does that)
    private void findLocation() {
        if (Build.VERSION.SDK_INT >= 23
                && checkSelfPermission(Manifest.permission.ACCESS_FINE_LOCATION) != PackageManager.PERMISSION_GRANTED
                && checkSelfPermission(Manifest.permission.ACCESS_COARSE_LOCATION) != PackageManager.PERMISSION_GRANTED) {
            return;   // the page falls back to Milton after a few seconds
        }
        try {
            LocationManager lm = (LocationManager) getSystemService(LOCATION_SERVICE);
            Location best = null;
            for (String p : lm.getProviders(true)) {
                Location l = lm.getLastKnownLocation(p);
                if (l != null && (best == null || l.getTime() > best.getTime())) best = l;
            }
            if (best == null) return;
            final Location l = best;
            new Thread(new Runnable() {
                @Override public void run() {
                    String city = "", region = "";
                    try {
                        if (Geocoder.isPresent()) {
                            List<Address> found = new Geocoder(WeatherDream.this, Locale.US).getFromLocation(l.getLatitude(), l.getLongitude(), 1);
                            if (found != null && !found.isEmpty()) {
                                Address a = found.get(0);
                                city = a.getLocality() != null ? a.getLocality() : (a.getSubAdminArea() != null ? a.getSubAdminArea() : "");
                                region = a.getAdminArea() != null ? a.getAdminArea() : "";
                            }
                        }
                    } catch (Exception e) {
                        Log.w(TAG, "geocoder failed: " + e);
                    }
                    String json = "{\"lat\":" + l.getLatitude() + ",\"lon\":" + l.getLongitude()
                            + ",\"city\":" + JSONObject.quote(city) + ",\"region\":" + JSONObject.quote(region) + "}";
                    lastLocationJson = json;
                    js("window.onLocation && onLocation(" + json + ")");
                }
            }).start();
        } catch (SecurityException e) {
            Log.w(TAG, "location not permitted: " + e);
        }
    }

    private void js(final String code) {
        ui.post(new Runnable() {
            @Override public void run() { if (web != null) web.evaluateJavascript(code, null); }
        });
    }

    /** The same calls the page makes in the app (Android.xxx) */
    private class Bridge {
        @JavascriptInterface
        public void fetch(final String id, final String url) {
            new Thread(new Runnable() {
                @Override public void run() {
                    int code = 0;
                    String body = "";
                    HttpURLConnection c = null;
                    try {
                        c = (HttpURLConnection) new URL(url).openConnection();
                        c.setConnectTimeout(15000);
                        c.setReadTimeout(15000);
                        c.setRequestProperty("User-Agent", USER_AGENT);
                        c.setRequestProperty("Accept", "application/geo+json, application/json, */*");
                        code = c.getResponseCode();
                        InputStream in = code < 400 ? c.getInputStream() : c.getErrorStream();
                        if (in != null) {
                            ByteArrayOutputStream out = new ByteArrayOutputStream();
                            byte[] buf = new byte[16384];
                            int n;
                            while ((n = in.read(buf)) > 0) out.write(buf, 0, n);
                            in.close();
                            body = out.toString("UTF-8");
                        }
                    } catch (Exception ex) {
                        Log.w(TAG, "fetch failed " + url + ": " + ex);
                    } finally {
                        if (c != null) c.disconnect();
                    }
                    js("window.onFetch && onFetch(" + JSONObject.quote(id) + "," + code + "," + JSONObject.quote(body) + ")");
                }
            }).start();
        }

        @JavascriptInterface
        public void speak(String text) {
            if (tts == null) { js("window.onSpeechDone && onSpeechDone()"); return; }
            if (tts.speak(text, TextToSpeech.QUEUE_FLUSH, null, "alert") != TextToSpeech.SUCCESS) js("window.onSpeechDone && onSpeechDone()");
        }

        @JavascriptInterface
        public boolean usesDeviceLocation() { return true; }

        @JavascriptInterface
        public String getLocation() { return lastLocationJson; }

        @JavascriptInterface
        public void setMenuOpen(boolean open) { }

        @JavascriptInterface
        public String version() {
            try {
                return getPackageManager().getPackageInfo(getPackageName(), 0).versionName;
            } catch (PackageManager.NameNotFoundException e) {
                return "";
            }
        }

        @JavascriptInterface
        public void log(String msg) { Log.i(TAG, msg); }
    }
}
