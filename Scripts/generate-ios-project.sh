#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")/.."

mkdir -p MusicPlayerSrc
cp *.swift MusicPlayerSrc/
cp PortableCore/Sources/PortableCore/*.swift MusicPlayerSrc/
cp -R Assets.xcassets MusicPlayerSrc/
echo "Sources:"
ls MusicPlayerSrc/

cat > MusicPlayerSrc/Info.plist << 'EOS'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>CFBundleDevelopmentRegion</key><string>en</string>
  <key>CFBundleExecutable</key><string>MusicPlayer</string>
  <key>CFBundleIdentifier</key><string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>
  <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
  <key>CFBundleName</key><string>MusicPlayer</string>
  <key>CFBundlePackageType</key><string>APPL</string>
  <key>CFBundleIconName</key><string>AppIcon</string>
  <key>CFBundleIcons</key>
  <dict>
    <key>CFBundlePrimaryIcon</key>
    <dict>
      <key>CFBundleIconFiles</key>
      <array><string>AppIcon</string></array>
      <key>CFBundleIconName</key><string>AppIcon</string>
    </dict>
  </dict>
  <key>CFBundleShortVersionString</key><string>$(MARKETING_VERSION)</string>
  <key>CFBundleVersion</key><string>$(CURRENT_PROJECT_VERSION)</string>
  <key>LSRequiresIPhoneOS</key><true/>
  <key>NSCameraUsageDescription</key><string>Take a picture to use as a playlist icon.</string>
  <key>UIFileSharingEnabled</key><true/>
  <key>LSSupportsOpeningDocumentsInPlace</key><true/>
  <key>CFBundleURLTypes</key>
  <array>
    <dict>
      <key>CFBundleTypeRole</key><string>Viewer</string>
      <key>CFBundleURLName</key><string>$(PRODUCT_BUNDLE_IDENTIFIER)</string>
      <key>CFBundleURLSchemes</key>
      <array><string>musicplayer</string></array>
    </dict>
  </array>
  <key>UTExportedTypeDeclarations</key>
  <array>
    <dict>
      <key>UTTypeIdentifier</key><string>app.musicplayer.vxmusic</string>
      <key>UTTypeDescription</key><string>MusicPlayer Backup</string>
      <key>UTTypeConformsTo</key><array><string>public.data</string><string>public.content</string></array>
      <key>UTTypeTagSpecification</key>
      <dict>
        <key>public.filename-extension</key><array><string>vxmusic</string></array>
      </dict>
    </dict>
  </array>
  <key>UILaunchScreen</key><dict/>
  <key>UISupportedInterfaceOrientations</key>
  <array>
    <string>UIInterfaceOrientationPortrait</string>
  </array>
  <key>UIBackgroundModes</key>
  <array>
    <string>audio</string>
  </array>
</dict>
</plist>
EOS

mkdir -p MusicPlayer.xcodeproj
cat > MusicPlayer.xcodeproj/project.pbxproj << 'PBXEOF'
// !$*UTF8*$!
{
  archiveVersion = 1;
  classes = {};
  objectVersion = 56;
  objects = {

/* Begin PBXBuildFile section */
  AA000001 = {isa = PBXBuildFile; fileRef = BB000001; };
  AA000002 = {isa = PBXBuildFile; fileRef = BB000002; };
  AA000003 = {isa = PBXBuildFile; fileRef = BB000003; };
  AA000006 = {isa = PBXBuildFile; fileRef = BB000006; };
  AA000007 = {isa = PBXBuildFile; fileRef = BB000007; };
  AA000008 = {isa = PBXBuildFile; fileRef = BB000008; };
  AA000009 = {isa = PBXBuildFile; fileRef = BB000009; };
  AA000010 = {isa = PBXBuildFile; fileRef = BB000010; };
  AA000011 = {isa = PBXBuildFile; fileRef = BB000011; };
  AA000012 = {isa = PBXBuildFile; fileRef = BB000012; };
  AA000013 = {isa = PBXBuildFile; fileRef = BB000013; };
  AA000014 = {isa = PBXBuildFile; fileRef = BB000014; };
  AA000015 = {isa = PBXBuildFile; fileRef = BB000015; };
  AA000019 = {isa = PBXBuildFile; fileRef = BB000019; };
  AA000028 = {isa = PBXBuildFile; fileRef = BB000022; settings = {ATTRIBUTES = (CodeSignOnCopy, RemoveHeadersOnCopy, ); }; };
  /* Flattened lib sources */
  AA000040 = {isa = PBXBuildFile; fileRef = BB000040; };
  AA000041 = {isa = PBXBuildFile; fileRef = BB000041; };
  AA000042 = {isa = PBXBuildFile; fileRef = BB000042; };
  AA000043 = {isa = PBXBuildFile; fileRef = BB000043; };
  AA000044 = {isa = PBXBuildFile; fileRef = BB000044; };
  AA000045 = {isa = PBXBuildFile; fileRef = BB000045; };
  AA000046 = {isa = PBXBuildFile; fileRef = BB000046; };
  AA000047 = {isa = PBXBuildFile; fileRef = BB000047; };
  AA000048 = {isa = PBXBuildFile; fileRef = BB000048; };
  AA000049 = {isa = PBXBuildFile; fileRef = BB000049; };
  AA000050 = {isa = PBXBuildFile; fileRef = BB000050; };
  AA000051 = {isa = PBXBuildFile; fileRef = BB000051; };
  AA000052 = {isa = PBXBuildFile; fileRef = BB000052; };
  AA000052 = {isa = PBXBuildFile; fileRef = BB000052; };
/* End PBXBuildFile section */

/* Begin PBXFileReference section */
  BB000001 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = MusicPlayerApp.swift; sourceTree = "<group>"; };
  BB000002 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ContentView.swift; sourceTree = "<group>"; };
  BB000003 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = MusicPlayer.swift; sourceTree = "<group>"; };
  BB000006 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = DesignSystem.swift; sourceTree = "<group>"; };
  BB000007 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ArtworkView.swift; sourceTree = "<group>"; };
  BB000008 = {isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = Assets.xcassets; sourceTree = "<group>"; };
  BB000009 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = SettingsView.swift; sourceTree = "<group>"; };
  BB000010 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = UpdateService.swift; sourceTree = "<group>"; };
  BB000011 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = PlayerView.swift; sourceTree = "<group>"; };
  BB000012 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = PresetStore.swift; sourceTree = "<group>"; };
  BB000013 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = SessionModel.swift; sourceTree = "<group>"; };
  BB000014 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = SuperPresetStore.swift; sourceTree = "<group>"; };
  BB000015 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = ShortcutsCommands.swift; sourceTree = "<group>"; };
  BB000019 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = VolumeWarning.swift; sourceTree = "<group>"; };
  /* Flattened lib sources */
  BB000040 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = Song.swift; sourceTree = "<group>"; };
  BB000041 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = SongLibrary.swift; sourceTree = "<group>"; };
  BB000042 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = DeBlytes.swift; sourceTree = "<group>"; };
  BB000043 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = FocusOnMe.swift; sourceTree = "<group>"; };
  BB000044 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = BetterMusic.swift; sourceTree = "<group>"; };
  BB000045 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = SuitcaseService.swift; sourceTree = "<group>"; };
  BB000046 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = VirtualListStore.swift; sourceTree = "<group>"; };
  BB000047 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = TelemetryAspalt.swift; sourceTree = "<group>"; };
  BB000048 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = AspaltVision.swift; sourceTree = "<group>"; };
  BB000049 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = SongSession.swift; sourceTree = "<group>"; };
  CC000001 = {isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = MusicPlayer.app; sourceTree = BUILT_PRODUCTS_DIR; };
  BB000050 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = BackupView.swift; sourceTree = "<group>"; };
  BB000051 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = PlaylistView.swift; sourceTree = "<group>"; };
  BB000052 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = FavoritesStore.swift; sourceTree = "<group>"; };
  BB000052 = {isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = Tests/iOSSmoke/MusicPlayerSmokeTests.swift; sourceTree = "<group>"; };
  CC000002 = {isa = PBXFileReference; explicitFileType = wrapper.cfbundle; path = MusicPlayerSmokeTests.xctest; sourceTree = BUILT_PRODUCTS_DIR; };
/* End PBXFileReference section */

/* Begin PBXFrameworksBuildPhase section */
  DD000001 = {
    isa = PBXFrameworksBuildPhase;
    buildActionMask = 2147483647;
    files = ();
    runOnlyForDeploymentPostprocessing = 0;
  };
/* End PBXFrameworksBuildPhase section */

/* Begin PBXCopyFilesBuildPhase section */
  DD000002 = {
    isa = PBXCopyFilesBuildPhase;
    buildActionMask = 2147483647;
    dstPath = "";
    dstSubfolderSpec = 10;
    files = ();
    name = "Embed Frameworks";
    runOnlyForDeploymentPostprocessing = 0;
  };
/* End PBXCopyFilesBuildPhase section */

/* Begin PBXGroup section */
  EE000001 = {
    isa = PBXGroup;
    children = (EE000002, EE000003, BB000052);
    sourceTree = "<group>";
  };
  EE000002 = {
    isa = PBXGroup;
    children = (BB000001, BB000002, BB000003, BB000006, BB000007, BB000008, BB000009, BB000010, BB000011, BB000012, BB000013, BB000014, BB000015, BB000019, BB000040, BB000041, BB000042, BB000043, BB000044, BB000045, BB000046, BB000047, BB000048, BB000049, BB000050, BB000051, BB000052);

    path = MusicPlayerSrc;
    sourceTree = "<group>";
  };
  EE000003 = {
    isa = PBXGroup;
    children = (CC000001, CC000002);
    name = Products;
    sourceTree = "<group>";
  };
/* End PBXGroup section */

/* Begin PBXNativeTarget section */
  FF000001 = {
    isa = PBXNativeTarget;
    buildConfigurationList = FF000010;
    buildPhases = (FF000002, DD000001, DD000002, FF000003);
    buildRules = ();
    dependencies = ();
    name = MusicPlayer;
    productName = MusicPlayer;
    productReference = CC000001;
    productType = "com.apple.product-type.application";
  };
  FF000004 = {
    isa = PBXNativeTarget;
    buildConfigurationList = FF000030;
    buildPhases = (FF000005);
    buildRules = ();
    dependencies = (FF000006);
    name = MusicPlayerSmokeTests;
    productName = MusicPlayerSmokeTests;
    productReference = CC000002;
    productType = "com.apple.product-type.bundle.ui-testing";
  };
/* End PBXNativeTarget section */

  FF000006 = {
    isa = PBXTargetDependency;
    target = FF000001;
    targetProxy = FF000007;
  };
  FF000007 = {
    isa = PBXContainerItemProxy;
    containerPortal = FF000000;
    proxyType = 1;
    remoteGlobalIDString = FF000001;
    remoteInfo = MusicPlayer;
  };

/* Begin PBXProject section */
  FF000000 = {
    isa = PBXProject;
    attributes = {
      LastSwiftUpdateCheck = 1540;
      LastUpgradeCheck = 1540;
      TargetAttributes = { FF000001 = { CreatedOnToolsVersion = 15.4; }; FF000004 = { TestTargetID = FF000001; }; };
    };
    buildConfigurationList = FF000020;
    compatibilityVersion = "Xcode 14.0";
    developmentRegion = en;
    hasScannedForEncodings = 0;
    knownRegions = (en, Base);
    mainGroup = EE000001;
    productRefGroup = EE000003;
    projectDirPath = "";
    projectRoot = "";
    targets = (FF000001, FF000004);
  };
/* End PBXProject section */

/* Begin PBXResourcesBuildPhase section */
  FF000003 = {
    isa = PBXResourcesBuildPhase;
    buildActionMask = 2147483647;
    files = (AA000008);
    runOnlyForDeploymentPostprocessing = 0;
  };
/* End PBXResourcesBuildPhase section */

/* Begin PBXSourcesBuildPhase section */
  FF000002 = {
    isa = PBXSourcesBuildPhase;
    buildActionMask = 2147483647;
    files = (AA000001, AA000002, AA000003, AA000006, AA000007, AA000009, AA000010, AA000011, AA000012, AA000013, AA000014, AA000015, AA000019, AA000040, AA000041, AA000042, AA000043, AA000044, AA000045, AA000046, AA000047, AA000048, AA000049, AA000050, AA000051, AA000052);
    runOnlyForDeploymentPostprocessing = 0;
  };
  FF000005 = {
    isa = PBXSourcesBuildPhase;
    buildActionMask = 2147483647;
    files = (AA000052);
    runOnlyForDeploymentPostprocessing = 0;
  };
/* End PBXSourcesBuildPhase section */

/* Begin XCBuildConfiguration section */
  FF000011 = {
    isa = XCBuildConfiguration;
    buildSettings = {
      ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
      CODE_SIGN_IDENTITY = "";
      CODE_SIGNING_ALLOWED = NO;
      CODE_SIGNING_REQUIRED = NO;
      CURRENT_PROJECT_VERSION = 1;
      DEVELOPMENT_TEAM = "";
      FRAMEWORK_SEARCH_PATHS = ("$(inherited)", "$(BUILT_PRODUCTS_DIR)");
      GENERATE_INFOPLIST_FILE = NO;
      INFOPLIST_FILE = MusicPlayerSrc/Info.plist;
      IPHONEOS_DEPLOYMENT_TARGET = 17.0;
      LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/Frameworks");
      MARKETING_VERSION = 1.0;
      PRODUCT_BUNDLE_IDENTIFIER = "com.example.MusicPlayer";
      PRODUCT_NAME = "$(TARGET_NAME)";
      SDKROOT = iphoneos;
      SWIFT_VERSION = 5.0;
      TARGETED_DEVICE_FAMILY = "1,2";
    };
    name = Debug;
  };
  FF000012 = {
    isa = XCBuildConfiguration;
    buildSettings = {
      ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
      CODE_SIGN_IDENTITY = "";
      CODE_SIGNING_ALLOWED = NO;
      CODE_SIGNING_REQUIRED = NO;
      CURRENT_PROJECT_VERSION = 1;
      DEVELOPMENT_TEAM = "";
      FRAMEWORK_SEARCH_PATHS = ("$(inherited)", "$(BUILT_PRODUCTS_DIR)");
      GENERATE_INFOPLIST_FILE = NO;
      INFOPLIST_FILE = MusicPlayerSrc/Info.plist;
      IPHONEOS_DEPLOYMENT_TARGET = 17.0;
      LD_RUNPATH_SEARCH_PATHS = ("$(inherited)", "@executable_path/Frameworks");
      MARKETING_VERSION = 1.0;
      PRODUCT_BUNDLE_IDENTIFIER = "com.example.MusicPlayer";
      PRODUCT_NAME = "$(TARGET_NAME)";
      SDKROOT = iphoneos;
      SWIFT_VERSION = 5.0;
      TARGETED_DEVICE_FAMILY = "1,2";
    };
    name = Release;
  };
  FF000021 = {
    isa = XCBuildConfiguration;
    buildSettings = {
      ALWAYS_SEARCH_USER_PATHS = NO;
      ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
      CODE_SIGN_IDENTITY = "";
      CODE_SIGNING_ALLOWED = NO;
      CODE_SIGNING_REQUIRED = NO;
      ONLY_ACTIVE_ARCH = YES;
      SDKROOT = iphoneos;
      SWIFT_ACTIVE_COMPILATION_CONDITIONS = DEBUG;
      SWIFT_OPTIMIZATION_LEVEL = "-Onone";
    };
    name = Debug;
  };
  FF000022 = {
    isa = XCBuildConfiguration;
    buildSettings = {
      ALWAYS_SEARCH_USER_PATHS = NO;
      ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
      CODE_SIGN_IDENTITY = "";
      CODE_SIGNING_ALLOWED = NO;
      CODE_SIGNING_REQUIRED = NO;
      SDKROOT = iphoneos;
      SWIFT_COMPILATION_MODE = wholemodule;
      SWIFT_OPTIMIZATION_LEVEL = "-O";
      VALIDATE_PRODUCT = YES;
    };
    name = Release;
  };
  FF000031 = {
    isa = XCBuildConfiguration;
    buildSettings = {
      GENERATE_INFOPLIST_FILE = YES;
      IPHONEOS_DEPLOYMENT_TARGET = 17.0;
      PRODUCT_BUNDLE_IDENTIFIER = "com.example.MusicPlayer.SmokeTests";
      PRODUCT_NAME = "$(TARGET_NAME)";
      SWIFT_VERSION = 5.0;
      TARGETED_DEVICE_FAMILY = "1,2";
      TEST_TARGET_NAME = MusicPlayer;
    };
    name = Debug;
  };
/* End XCBuildConfiguration section */

/* Begin XCConfigurationList section */
  FF000010 = {
    isa = XCConfigurationList;
    buildConfigurations = (FF000011, FF000012);
    defaultConfigurationIsVisible = 0;
    defaultConfigurationName = Release;
  };
  FF000020 = {
    isa = XCConfigurationList;
    buildConfigurations = (FF000021, FF000022);
    defaultConfigurationIsVisible = 0;
    defaultConfigurationName = Release;
  };
  FF000030 = {
    isa = XCConfigurationList;
    buildConfigurations = (FF000031);
    defaultConfigurationIsVisible = 0;
    defaultConfigurationName = Debug;
  };
/* End XCConfigurationList section */

  };
  rootObject = FF000000;
}
PBXEOF

mkdir -p "MusicPlayer.xcodeproj/xcshareddata/xcschemes"
cat > "MusicPlayer.xcodeproj/xcshareddata/xcschemes/MusicPlayer.xcscheme" << 'SCHEME'
<?xml version="1.0" encoding="UTF-8"?>
<Scheme LastUpgradeVersion="1540" version="1.7">
  <BuildAction parallelizeBuildables="YES" buildImplicitDependencies="YES">
    <BuildActionEntries>
      <BuildActionEntry buildForArchiving="YES" buildForRunning="YES" buildForTesting="YES" buildForProfiling="YES" buildForAnalyzing="YES">
        <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="FF000001"
          BuildableName="MusicPlayer.app" BlueprintName="MusicPlayer"
          ReferencedContainer="container:MusicPlayer.xcodeproj"/>
      </BuildActionEntry>
    </BuildActionEntries>
  </BuildAction>
  <ArchiveAction buildConfiguration="Release" revealArchiveInOrganizer="YES"/>
  <LaunchAction buildConfiguration="Debug" selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB"
    selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB">
    <BuildableProductRunnable runnableDebuggingMode="0">
      <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="FF000001"
        BuildableName="MusicPlayer.app" BlueprintName="MusicPlayer"
        ReferencedContainer="container:MusicPlayer.xcodeproj"/>
    </BuildableProductRunnable>
  </LaunchAction>
  <TestAction buildConfiguration="Debug"
    selectedDebuggerIdentifier="Xcode.DebuggerFoundation.Debugger.LLDB"
    selectedLauncherIdentifier="Xcode.DebuggerFoundation.Launcher.LLDB">
    <Testables>
      <TestableReference skipped="NO">
        <BuildableReference BuildableIdentifier="primary" BlueprintIdentifier="FF000004"
          BuildableName="MusicPlayerSmokeTests.xctest" BlueprintName="MusicPlayerSmokeTests"
          ReferencedContainer="container:MusicPlayer.xcodeproj"/>
      </TestableReference>
    </Testables>
  </TestAction>
  <ProfileAction buildConfiguration="Release"/>
  <AnalyzeAction buildConfiguration="Debug"/>
</Scheme>
SCHEME
echo "Done. xcodeproj contents:"
ls -R MusicPlayer.xcodeproj
