# Keep Flutter's reflection-loaded plugin registrant and registered plugins under R8.
-keep class io.flutter.plugins.GeneratedPluginRegistrant { *; }
-keep class * implements io.flutter.embedding.engine.plugins.FlutterPlugin { *; }
