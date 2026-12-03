# Room creates each generated *_Impl database through reflection
# (Class.newInstance), so R8 cannot see that the constructor is used.
# Old Room versions ship a keep rule without the constructor, and R8 full mode
# then removes it. WorkManager (pulled in by play-services-ads) opens its Room
# database from androidx.startup at process start, so a missing constructor
# crashes the release app before Flutter runs.
-keep class * extends androidx.room.RoomDatabase { <init>(); }
