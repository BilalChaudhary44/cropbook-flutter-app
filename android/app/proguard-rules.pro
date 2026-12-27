# tflite_flutter references optional GPU delegate classes that are not bundled
# with the CPU-only runtime. Tell R8 to ignore the missing classes.
-dontwarn org.tensorflow.lite.gpu.GpuDelegateFactory$Options
-keep class org.tensorflow.lite.** { *; }
