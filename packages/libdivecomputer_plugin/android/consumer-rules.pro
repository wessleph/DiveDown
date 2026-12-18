# Derived from Submersion (https://github.com/submersion-app/submersion), commit e78a87cb, GPL-3.0. Modified for DiveDown.

# Keep JNI-referenced Android plugin types stable in release builds.
-keep class com.submersion.libdivecomputer.LibdcWrapper { *; }
-keep class com.submersion.libdivecomputer.DescriptorInfo {
    <fields>;
    <init>();
}
-keep interface com.submersion.libdivecomputer.BleIoHandler { *; }
-keep interface com.submersion.libdivecomputer.DownloadCallback { *; }

# libdc_jni.cpp resolves the I/O handler passed to nativeDownloadRun by METHOD
# NAME: GetMethodID(GetObjectClass(handler), "read"/"write"/"purge"/"close"/
# "configure"/"setDtr"/"setRts", ...). R8 cannot see those native call sites,
# so without these rules it DELETES the methods outright (no visible caller)
# and every release-build serial download dies natively right after
# "nativeDownloadRun begin" -- the failed GetMethodID leaves a pending
# NoSuchMethodError and the next JNI call is undefined behavior (issue #318,
# fourth root cause; found via R8's usage.txt listing the stripped methods).
# Keeping the interfaces pins the method names on every implementation, the
# same mechanism that already protected BleIoHandler implementers above; the
# implements-wildcard is belt and braces for the concrete classes
# (UsbSerialIoStream, BleIoStream, and any future handler) and also pins
# their class names. Strictly only the METHOD names need to survive (JNI
# resolves the class via GetObjectClass, never FindClass, so a renamed class
# would be harmless) -- the CI guard in scripts/check_proguard_serial_keep.py
# enforces exactly that minimal contract against the release mapping.txt,
# while these rules are deliberately broader for safety. DO NOT REMOVE.
-keep interface com.submersion.libdivecomputer.IoHandler { *; }
-keep interface com.submersion.libdivecomputer.SerialIoHandler { *; }
-keep class * implements com.submersion.libdivecomputer.IoHandler { *; }

# Keep NativeLogger so libdc_jni.cpp can forward libdivecomputer WARNING/ERROR
# messages via FindClass in release builds (DiveDown).
-keep class com.submersion.libdivecomputer.NativeLogger { *; }
