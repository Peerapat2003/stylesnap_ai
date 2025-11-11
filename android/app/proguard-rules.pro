## Auto-added to suppress missing-class warnings from TensorFlow Lite GPU delegate
# See build output: build/app/outputs/mapping/release/missing_rules.txt
-dontwarn org.tensorflow.lite.gpu.GpuDelegateFactory$Options

# Keep TensorFlow classes (conservative); adjust if you prefer narrower rules
-keep class org.tensorflow.** { *; }
