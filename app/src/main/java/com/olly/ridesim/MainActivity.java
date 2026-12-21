package com.olly.ridesim;

import android.app.Activity;
import android.os.Bundle;
import android.os.Build;
import android.view.WindowInsets;
import android.graphics.Insets;
import android.webkit.WebResourceRequest;
import android.webkit.WebView;
import android.webkit.WebViewClient;
import android.webkit.WebChromeClient;

public final class MainActivity extends Activity {
    private static final String PAGE = "file:///android_asset/index.html";
    private WebView game;
    @Override protected void onCreate(Bundle saved) {
        super.onCreate(saved);
        game = new WebView(this);
        game.setBackgroundColor(0xff091821);
        game.getSettings().setJavaScriptEnabled(true);
        game.getSettings().setDomStorageEnabled(true);
        game.getSettings().setAllowFileAccess(false);
        game.getSettings().setAllowContentAccess(false);
        game.getSettings().setBlockNetworkLoads(true);
        game.setWebChromeClient(new WebChromeClient());
        game.setWebViewClient(new WebViewClient() {
            @Override public boolean shouldOverrideUrlLoading(WebView view, String url) {
                return !PAGE.equals(url);
            }
            @Override public boolean shouldOverrideUrlLoading(WebView view, WebResourceRequest request) {
                return !PAGE.equals(request.getUrl().toString());
            }
        });
        if (Build.VERSION.SDK_INT >= 30) {
            game.setOnApplyWindowInsetsListener((view, windowInsets) -> {
                Insets i = windowInsets.getInsets(WindowInsets.Type.systemBars() | WindowInsets.Type.displayCutout());
                view.setPadding(i.left, i.top, i.right, i.bottom);
                return windowInsets;
            });
        }
        setContentView(game);
        game.requestApplyInsets();
        game.loadUrl(PAGE);
    }
    @Override public void onBackPressed() {
        game.evaluateJavascript("typeof androidBack === 'function' ? androidBack() : false", result -> { if ("false".equals(result)) finish(); });
    }
    @Override protected void onPause() {
        game.evaluateJavascript("if (typeof saveShift === 'function') saveShift()", null);
        game.onPause(); super.onPause();
    }
    @Override protected void onResume() {
        super.onResume(); if (game != null) game.onResume();
    }
    @Override protected void onDestroy() {
        if (game != null) game.destroy();
        super.onDestroy();
    }
}
