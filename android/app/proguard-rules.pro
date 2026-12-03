# (BeMain) Workaround suggested by gradle. Required since I added the 'firebase_analytics' package.
-dontwarn com.google.j2objc.annotations.RetainedWith

# google_mobile_ads pulls in Room 2.2.5, whose keep rule omits the constructor that Room
# instantiates reflectively. R8 strict full mode (default since AGP 9) then strips it, and
# WorkManager crashes on startup while creating WorkDatabase_Impl.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
