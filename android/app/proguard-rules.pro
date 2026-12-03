# Blink release rules. Flutter's Gradle plugin adds the embedding rules.
# Components named in the manifest are kept by AAPT2's generated rules;
# Pigeon codecs use no reflection. Keep line numbers for crash reports.
-keepattributes SourceFile,LineNumberTable
-renamesourcefileattribute SourceFile
