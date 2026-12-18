# R8 (full mode) strips the reflectively-instantiated Room database that
# androidx.work (pulled in by ML Kit) creates at app startup, crashing with
# "Failed to create an instance of androidx.work.impl.WorkDatabase".
-keep class * extends androidx.room.RoomDatabase { <init>(); }
-keep class androidx.work.impl.WorkDatabase_Impl { *; }

# ML Kit pose detection loads its pipeline classes reflectively.
-keep class com.google.mlkit.** { *; }
-dontwarn com.google.mlkit.**
