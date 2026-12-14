# Resto Fany Android WebView project generator
# Run this script from D:\resto-fani-apk in VS Code PowerShell.

$ErrorActionPreference = "Stop"

$ProjectRoot = (Get-Location).Path
$ExpectedRoot = "D:\resto-fani-apk"
$RepoUrl = "https://github.com/fanyy-can/resto-fani-apk.git"

if ($ProjectRoot.TrimEnd('\') -ne $ExpectedRoot.TrimEnd('\')) {
    throw "Folder salah. Buka D:\resto-fani-apk di VS Code, lalu jalankan skrip ini dari terminal folder tersebut. Lokasi saat ini: $ProjectRoot"
}

function Write-Utf8NoBom {
    param(
        [Parameter(Mandatory=$true)][string]$RelativePath,
        [Parameter(Mandatory=$true)][string]$Content
    )
    $FullPath = Join-Path $ProjectRoot $RelativePath
    $Parent = Split-Path $FullPath -Parent
    if (-not (Test-Path $Parent)) {
        New-Item -ItemType Directory -Path $Parent -Force | Out-Null
    }
    $Utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($FullPath, $Content, $Utf8NoBom)
    Write-Host "Dibuat: $RelativePath" -ForegroundColor Green
}

Write-Host "Membuat proyek Android Kotlin WebView Resto Fany..." -ForegroundColor Cyan

Write-Utf8NoBom "settings.gradle.kts" @'
pluginManagement {
    repositories {
        google()
        mavenCentral()
        gradlePluginPortal()
    }
}

dependencyResolutionManagement {
    repositoriesMode.set(RepositoriesMode.FAIL_ON_PROJECT_REPOS)
    repositories {
        google()
        mavenCentral()
    }
}

rootProject.name = "RestoFany"
include(":app")
'@

Write-Utf8NoBom "build.gradle.kts" @'
plugins {
    id("com.android.application") version "8.6.1" apply false
    id("org.jetbrains.kotlin.android") version "2.0.21" apply false
}
'@

Write-Utf8NoBom "gradle.properties" @'
org.gradle.jvmargs=-Xmx2048m -Dfile.encoding=UTF-8
org.gradle.parallel=true
android.useAndroidX=true
kotlin.code.style=official
'@

Write-Utf8NoBom "app/build.gradle.kts" @'
plugins {
    id("com.android.application")
    id("org.jetbrains.kotlin.android")
}

android {
    namespace = "com.resto.fani"
    compileSdk = 35

    defaultConfig {
        applicationId = "com.resto.fani"
        minSdk = 23
        targetSdk = 35
        versionCode = 1
        versionName = "1.0"
    }

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    kotlinOptions {
        jvmTarget = "17"
    }
}

dependencies {
    implementation("androidx.activity:activity-ktx:1.9.3")
}
'@

Write-Utf8NoBom "app/src/main/AndroidManifest.xml" @'
<?xml version="1.0" encoding="utf-8"?>
<manifest xmlns:android="http://schemas.android.com/apk/res/android">

    <uses-permission android:name="android.permission.INTERNET" />

    <application
        android:allowBackup="true"
        android:label="Resto Fani"
        android:supportsRtl="true"
        android:theme="@android:style/Theme.Material.Light.NoActionBar"
        android:usesCleartextTraffic="true">

        <activity
            android:name=".MainActivity"
            android:configChanges="orientation|screenSize|keyboardHidden"
            android:exported="true">

            <intent-filter>
                <action android:name="android.intent.action.MAIN" />
                <category android:name="android.intent.category.LAUNCHER" />
            </intent-filter>

        </activity>
    </application>
</manifest>
'@

Write-Utf8NoBom "app/src/main/java/com/resto/fani/MainActivity.kt" @'
package com.resto.fani

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.webkit.ValueCallback
import android.webkit.WebChromeClient
import android.webkit.WebResourceRequest
import android.webkit.WebView
import android.webkit.WebViewClient
import androidx.activity.ComponentActivity
import androidx.activity.OnBackPressedCallback
import androidx.activity.result.contract.ActivityResultContracts

class MainActivity : ComponentActivity() {

    companion object {
        // Ganti alamat ini jika IP laptop berubah atau website sudah online.
        private const val START_URL = "http://192.168.110.187/Fany_Resto/"
        private const val LOCAL_HOST = "192.168.110.187"
    }

    private lateinit var webView: WebView
    private var filePathCallback: ValueCallback<Array<Uri>>? = null

    private val filePicker =
        registerForActivityResult(ActivityResultContracts.StartActivityForResult()) { result ->
            val callback = filePathCallback
            filePathCallback = null

            if (callback != null) {
                val uris = if (result.resultCode == Activity.RESULT_OK) {
                    val data = result.data
                    val clipData = data?.clipData
                    when {
                        clipData != null -> Array(clipData.itemCount) { index ->
                            clipData.getItemAt(index).uri
                        }
                        data?.data != null -> arrayOf(data.data!!)
                        else -> null
                    }
                } else {
                    null
                }
                callback.onReceiveValue(uris)
            }
        }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        webView = WebView(this)
        setContentView(webView)

        webView.settings.javaScriptEnabled = true
        webView.settings.domStorageEnabled = true
        webView.settings.loadsImagesAutomatically = true
        webView.settings.javaScriptCanOpenWindowsAutomatically = true
        webView.settings.allowFileAccess = true
        webView.settings.allowContentAccess = true

        webView.webViewClient = object : WebViewClient() {
            override fun shouldOverrideUrlLoading(
                view: WebView,
                request: WebResourceRequest
            ): Boolean {
                return handleUrl(request.url)
            }
        }

        webView.webChromeClient = object : WebChromeClient() {
            override fun onShowFileChooser(
                webView: WebView?,
                filePathCallback: ValueCallback<Array<Uri>>?,
                fileChooserParams: FileChooserParams?
            ): Boolean {
                this@MainActivity.filePathCallback?.onReceiveValue(null)
                this@MainActivity.filePathCallback = filePathCallback

                val intent = fileChooserParams?.createIntent()
                    ?: Intent(Intent.ACTION_GET_CONTENT).apply {
                        addCategory(Intent.CATEGORY_OPENABLE)
                        type = "*/*"
                    }

                return try {
                    filePicker.launch(Intent.createChooser(intent, "Pilih file"))
                    true
                } catch (_: ActivityNotFoundException) {
                    this@MainActivity.filePathCallback?.onReceiveValue(null)
                    this@MainActivity.filePathCallback = null
                    false
                }
            }
        }

        onBackPressedDispatcher.addCallback(this, object : OnBackPressedCallback(true) {
            override fun handleOnBackPressed() {
                if (webView.canGoBack()) {
                    webView.goBack()
                } else {
                    finish()
                }
            }
        })

        if (savedInstanceState == null) {
            webView.loadUrl(START_URL)
        } else {
            webView.restoreState(savedInstanceState)
        }
    }

    private fun handleUrl(uri: Uri): Boolean {
        val scheme = uri.scheme?.lowercase() ?: return false
        val host = uri.host?.lowercase().orEmpty()

        if (scheme == "http" || scheme == "https") {
            if (host == LOCAL_HOST) return false

            val isWhatsApp = host == "wa.me" ||
                host.endsWith("whatsapp.com") ||
                host == "api.whatsapp.com"

            val isMaps = host == "maps.google.com" ||
                host == "maps.app.goo.gl" ||
                (host.contains("google.") && uri.path.orEmpty().startsWith("/maps"))

            if (isWhatsApp || isMaps) {
                openExternal(uri)
                return true
            }

            openExternal(uri)
            return true
        }

        if (scheme == "intent") {
            return try {
                val intent = Intent.parseUri(uri.toString(), Intent.URI_INTENT_SCHEME)
                startActivity(intent)
                true
            } catch (_: Exception) {
                true
            }
        }

        if (scheme == "whatsapp" || scheme == "geo" ||
            scheme == "tel" || scheme == "mailto" || scheme == "sms"
        ) {
            openExternal(uri)
            return true
        }

        return false
    }

    private fun openExternal(uri: Uri) {
        try {
            startActivity(Intent(Intent.ACTION_VIEW, uri))
        } catch (_: ActivityNotFoundException) {
            // Jika aplikasi tujuan tidak tersedia, Android akan menampilkan kegagalan
            // secara normal; tidak memaksa URL eksternal dimuat di WebView.
        }
    }

    override fun onSaveInstanceState(outState: Bundle) {
        webView.saveState(outState)
        super.onSaveInstanceState(outState)
    }

    override fun onDestroy() {
        filePathCallback?.onReceiveValue(null)
        filePathCallback = null
        webView.stopLoading()
        webView.destroy()
        super.onDestroy()
    }
}
'@

Write-Utf8NoBom ".github/workflows/build-apk.yml" @'
name: Build Resto Fani APK

on:
  push:
    branches: [ "main", "master" ]
  workflow_dispatch:

permissions:
  contents: read

jobs:
  build:
    runs-on: ubuntu-latest

    steps:
      - name: Checkout source
        uses: actions/checkout@v4

      - name: Set up Java 17
        uses: actions/setup-java@v4
        with:
          distribution: temurin
          java-version: "17"

      - name: Set up Android SDK
        uses: android-actions/setup-android@v3

      - name: Set up Gradle 8.7
        uses: gradle/actions/setup-gradle@v4
        with:
          gradle-version: "8.7"

      - name: Install Android SDK components
        run: sdkmanager "platforms;android-35" "build-tools;35.0.0"

      - name: Build debug APK
        run: gradle --no-daemon assembleDebug

      - name: Upload APK
        uses: actions/upload-artifact@v4
        with:
          name: resto-fani-debug-apk
          path: app/build/outputs/apk/debug/app-debug.apk
          if-no-files-found: error
'@

Write-Utf8NoBom ".gitignore" @'
.gradle/
.idea/
local.properties
.DS_Store
build/
app/build/
*.iml
'@

Write-Utf8NoBom "README.md" @'
# Resto Fani Android WebView

Aplikasi Android Kotlin WebView untuk website Resto Fani.

- Package: `com.resto.fani`
- Website lokal: `http://192.168.110.187/Fany_Resto/`
- Build APK: GitHub Actions, Java 17, Gradle 8.7.

Jika IP laptop berubah, ubah `START_URL` dan `LOCAL_HOST` pada:
`app/src/main/java/com/resto/fani/MainActivity.kt`

Untuk akses dari HP saat website masih di XAMPP:
1. Laptop dan HP harus berada pada Wi-Fi/LAN yang sama.
2. Apache XAMPP harus berjalan.
3. Windows Firewall harus mengizinkan Apache/port 80.
4. Gunakan IP LAN laptop, bukan `localhost`.
'@

# Siapkan Git dan remote repository.
if (Get-Command git -ErrorAction SilentlyContinue) {
    if (-not (Test-Path (Join-Path $ProjectRoot ".git"))) {
        git init -b main
    }

    $ExistingRemote = git remote get-url origin 2>$null
    if ($LASTEXITCODE -eq 0 -and $ExistingRemote) {
        git remote set-url origin $RepoUrl
    } else {
        git remote add origin $RepoUrl
    }

    Write-Host "Remote GitHub: $RepoUrl" -ForegroundColor Green
} else {
    Write-Warning "Git belum terpasang/terdeteksi. File proyek tetap dibuat; pasang Git for Windows sebelum push."
}

Write-Host ""
Write-Host "SELESAI: Kerangka proyek Android Resto Fani sudah dibuat." -ForegroundColor Green
Write-Host "Periksa file di panel Explorer VS Code." -ForegroundColor Cyan
Write-Host "Berikutnya jalankan: git add . ; git commit -m 'Initial Android WebView project' ; git push -u origin main" -ForegroundColor Yellow
