# Derived from Submersion (https://github.com/submersion-app/submersion), commit e78a87cb, GPL-3.0. Modified for DiveDown.

Pod::Spec.new do |s|
  s.name             = 'libdivecomputer_plugin'
  s.version          = '0.1.0'
  s.summary          = 'Flutter plugin wrapping libdivecomputer'
  # DiveDown: homepage, licence and author corrected (ADR 0001, rule 4).
  s.homepage         = 'https://github.com/wessleph/DiveDown'
  s.license          = { :type => 'GPL-3.0-or-later' }
  s.author           = 'DiveDown'
  s.source           = { :path => '.' }

  s.source_files     = 'Classes/**/*.{swift,c,h}'
  s.resource_bundles = { 'libdivecomputer_plugin_privacy' => ['Resources/PrivacyInfo.xcprivacy'] }
  # Matches the macOS podspec so the shared Swift sources compile identically.
  # No IOKit framework here: iOS has no USB host support, so ftdi_usb_darwin.c
  # compiles to stubs (issue #732).
  s.public_header_files = 'Classes/{libdc_wrapper,ftdi_usb_darwin}.h'
  s.dependency 'Flutter'
  s.platform         = :ios, '15.0'
  s.swift_version    = '5.9'

  # Preserve libdivecomputer source and config for build script
  s.preserve_paths   = '../third_party/libdivecomputer/**/*', 'config/**/*', 'build_libdc.sh'

  s.pod_target_xcconfig = {
    'DEFINES_MODULE' => 'YES',
    'HEADER_SEARCH_PATHS' => [
      '"$(PODS_TARGET_SRCROOT)/../third_party/libdivecomputer/include"',
      '"$(PODS_TARGET_SRCROOT)/config"',
    ].join(' '),
    'LIBRARY_SEARCH_PATHS' => '"$(PODS_TARGET_SRCROOT)/build"',
    'OTHER_LDFLAGS' => '-ldivecomputer',
    'CLANG_ALLOW_NON_MODULAR_INCLUDES_IN_FRAMEWORK_MODULES' => 'YES',
    # DiveDown (T14.1): libdivecomputer logs only warnings in release builds.
    'GCC_PREPROCESSOR_DEFINITIONS[config=Release]' => '$(inherited) NDEBUG=1',
    'GCC_PREPROCESSOR_DEFINITIONS[config=Profile]' => '$(inherited) NDEBUG=1',
  }

  # Build libdivecomputer from source before compiling Swift.
  # No :output_files on purpose: with an output declared and no inputs, Xcode
  # skips this phase whenever build/libdivecomputer.a already exists, so a
  # patched source (e.g. the Swift GPS exit fix) would never be recompiled.
  # build_libdc.sh does its own source-freshness check, so always running it is
  # cheap when nothing changed.
  s.script_phase = {
    :name => 'Build libdivecomputer',
    :script => '"${PODS_TARGET_SRCROOT}/build_libdc.sh"',
    :execution_position => :before_compile,
  }
end
