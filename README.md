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