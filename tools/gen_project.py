# -*- coding: utf-8 -*-
"""生成 WaterClear.xcodeproj（单 target，手写 pbxproj）。"""
import os
import re

APP = "WaterClear"
SOURCES = ["App.swift", "EditorView.swift", "ImageLoader.swift", "Inpainter.swift"]
RESOURCES = ["Assets.xcassets"]

def u(prefix, i):
    return f"{prefix}{i:022d}"

out = []
w = out.append

ID = {
    "project": u("PJ", 1),
    "target": u("TA", 1),
    "product": u("PR", 1),
    "root_group": u("GR", 1),
    "src_group": u("GR", 2),
    "products_group": u("GR", 3),
    "sources_phase": u("PH", 1),
    "frameworks_phase": u("PH", 2),
    "resources_phase": u("PH", 3),
    "proj_cfg_list": u("CL", 1),
    "target_cfg_list": u("CL", 2),
    "proj_dbg": u("XC", 1),
    "proj_rel": u("XC", 2),
    "target_dbg": u("XC", 3),
    "target_rel": u("XC", 4),
    "plist": u("FP", 1),
}
for i, f in enumerate(SOURCES, 1):
    ID[f"fref_{f}"] = u("FA", i)
    ID[f"bf_{f}"] = u("BA", i)
for i, f in enumerate(RESOURCES, 1):
    ID[f"fref_res_{f}"] = u("FC", i)
    ID[f"bf_res_{f}"] = u("BC", i)

w("// !$*UTF8*$!")
w("{")
w("\tarchiveVersion = 1;")
w("\tclasses = {")
w("\t};")
w("\tobjectVersion = 56;")
w("\tobjects = {")

w("\n/* Begin PBXBuildFile section */")
for f in SOURCES:
    w(f'\t\t{ID[f"bf_{f}"]} /* {f} in Sources */ = {{isa = PBXBuildFile; fileRef = {ID[f"fref_{f}"]} /* {f} */; }};')
for f in RESOURCES:
    w(f'\t\t{ID[f"bf_res_{f}"]} /* {f} in Resources */ = {{isa = PBXBuildFile; fileRef = {ID[f"fref_res_{f}"]} /* {f} */; }};')
w("/* End PBXBuildFile section */")

w("\n/* Begin PBXFileReference section */")
for f in SOURCES:
    w(f'\t\t{ID[f"fref_{f}"]} /* {f} */ = {{isa = PBXFileReference; lastKnownFileType = sourcecode.swift; path = {f}; sourceTree = "<group>"; }};')
for f in RESOURCES:
    w(f'\t\t{ID[f"fref_res_{f}"]} /* {f} */ = {{isa = PBXFileReference; lastKnownFileType = folder.assetcatalog; path = {f}; sourceTree = "<group>"; }};')
w(f'\t\t{ID["plist"]} /* Info.plist */ = {{isa = PBXFileReference; lastKnownFileType = text.plist.xml; path = Info.plist; sourceTree = "<group>"; }};')
w(f'\t\t{ID["product"]} /* {APP}.app */ = {{isa = PBXFileReference; explicitFileType = wrapper.application; includeInIndex = 0; path = {APP}.app; sourceTree = BUILT_PRODUCTS_DIR; }};')
w("/* End PBXFileReference section */")

w("\n/* Begin PBXFrameworksBuildPhase section */")
w(f'\t\t{ID["frameworks_phase"]} /* Frameworks */ = {{')
w("\t\t\tisa = PBXFrameworksBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w("/* End PBXFrameworksBuildPhase section */")

w("\n/* Begin PBXGroup section */")
w(f'\t\t{ID["root_group"]} = {{')
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
w(f'\t\t\t\t{ID["src_group"]} /* {APP} */,')
w(f'\t\t\t\t{ID["products_group"]} /* Products */,')
w("\t\t\t);")
w('\t\t\tsourceTree = "<group>";')
w("\t\t};")
w(f'\t\t{ID["src_group"]} /* {APP} */ = {{')
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
for f in SOURCES:
    w(f'\t\t\t\t{ID[f"fref_{f}"]} /* {f} */,')
for f in RESOURCES:
    w(f'\t\t\t\t{ID[f"fref_res_{f}"]} /* {f} */,')
w(f'\t\t\t\t{ID["plist"]} /* Info.plist */,')
w("\t\t\t);")
w(f"\t\t\tpath = {APP};")
w('\t\t\tsourceTree = "<group>";')
w("\t\t};")
w(f'\t\t{ID["products_group"]} /* Products */ = {{')
w("\t\t\tisa = PBXGroup;")
w("\t\t\tchildren = (")
w(f'\t\t\t\t{ID["product"]} /* {APP}.app */,')
w("\t\t\t);")
w("\t\t\tname = Products;")
w('\t\t\tsourceTree = "<group>";')
w("\t\t};")
w("/* End PBXGroup section */")

w("\n/* Begin PBXNativeTarget section */")
w(f'\t\t{ID["target"]} /* {APP} */ = {{')
w("\t\t\tisa = PBXNativeTarget;")
w(f'\t\t\tbuildConfigurationList = {ID["target_cfg_list"]};')
w("\t\t\tbuildPhases = (")
w(f'\t\t\t\t{ID["sources_phase"]} /* Sources */,')
w(f'\t\t\t\t{ID["frameworks_phase"]} /* Frameworks */,')
w(f'\t\t\t\t{ID["resources_phase"]} /* Resources */,')
w("\t\t\t);")
w("\t\t\tbuildRules = (")
w("\t\t\t);")
w("\t\t\tdependencies = (")
w("\t\t\t);")
w(f"\t\t\tname = {APP};")
w(f"\t\t\tproductName = {APP};")
w(f'\t\t\tproductReference = {ID["product"]} /* {APP}.app */;')
w('\t\t\tproductType = "com.apple.product-type.application";')
w("\t\t};")
w("/* End PBXNativeTarget section */")

w("\n/* Begin PBXProject section */")
w(f'\t\t{ID["project"]} = {{')
w("\t\t\tisa = PBXProject;")
w("\t\t\tattributes = {")
w("\t\t\t\tBuildIndependentTargetsInParallel = 1;")
w("\t\t\t\tLastSwiftUpdateCheck = 1500;")
w("\t\t\t\tLastUpgradeCheck = 1500;")
w("\t\t\t\tTargetAttributes = {")
w(f'\t\t\t\t\t{ID["target"]} = {{')
w("\t\t\t\t\t\tCreatedOnToolsVersion = 15.0;")
w("\t\t\t\t\t};")
w("\t\t\t\t};")
w("\t\t\t};")
w(f'\t\t\tbuildConfigurationList = {ID["proj_cfg_list"]};')
w('\t\t\tcompatibilityVersion = "Xcode 14.0";')
w('\t\t\tdevelopmentRegion = "zh-Hans";')
w("\t\t\thasScannedForEncodings = 0;")
w("\t\t\tknownRegions = (")
w('\t\t\t\t"zh-Hans",')
w("\t\t\t\ten,")
w("\t\t\t\tBase,")
w("\t\t\t);")
w(f'\t\t\tmainGroup = {ID["root_group"]};')
w(f'\t\t\tproductRefGroup = {ID["products_group"]} /* Products */;')
w('\t\t\tprojectDirPath = "";')
w('\t\t\tprojectRoot = "";')
w("\t\t\ttargets = (")
w(f'\t\t\t\t{ID["target"]} /* {APP} */,')
w("\t\t\t);")
w("\t\t};")
w("/* End PBXProject section */")

w("\n/* Begin PBXResourcesBuildPhase section */")
w(f'\t\t{ID["resources_phase"]} /* Resources */ = {{')
w("\t\t\tisa = PBXResourcesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
for f in RESOURCES:
    w(f'\t\t\t\t{ID[f"bf_res_{f}"]} /* {f} in Resources */,')
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w("/* End PBXResourcesBuildPhase section */")

w("\n/* Begin PBXSourcesBuildPhase section */")
w(f'\t\t{ID["sources_phase"]} /* Sources */ = {{')
w("\t\t\tisa = PBXSourcesBuildPhase;")
w("\t\t\tbuildActionMask = 2147483647;")
w("\t\t\tfiles = (")
for f in SOURCES:
    w(f'\t\t\t\t{ID[f"bf_{f}"]} /* {f} in Sources */,')
w("\t\t\t);")
w("\t\t\trunOnlyForDeploymentPostprocessing = 0;")
w("\t\t};")
w("/* End PBXSourcesBuildPhase section */")

COMMON = """\t\t\t\tALWAYS_SEARCH_USER_PATHS = NO;
\t\t\t\tCLANG_ENABLE_MODULES = YES;
\t\t\t\tCLANG_ENABLE_OBJC_ARC = YES;
\t\t\t\tCOPY_PHASE_STRIP = NO;
\t\t\t\tENABLE_STRICT_OBJC_MSGSEND = YES;
\t\t\t\tGCC_C_LANGUAGE_STANDARD = gnu17;
\t\t\t\tGCC_NO_COMMON_BLOCKS = YES;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.4;
\t\t\t\tMTL_FAST_MATH = YES;
\t\t\t\tSDKROOT = iphoneos;"""

TARGET = """\t\t\t\tASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;
\t\t\t\tASSETCATALOG_COMPILER_GLOBAL_ACCENT_COLOR_NAME = AccentColor;
\t\t\t\tCODE_SIGN_STYLE = Automatic;
\t\t\t\tCURRENT_PROJECT_VERSION = 2;
\t\t\t\tENABLE_PREVIEWS = YES;
\t\t\t\tGENERATE_INFOPLIST_FILE = YES;
\t\t\t\tINFOPLIST_FILE = WaterClear/Info.plist;
\t\t\t\tINFOPLIST_KEY_CFBundleDisplayName = "净水印";
\t\t\t\tINFOPLIST_KEY_LSSupportsOpeningDocumentsInPlace = YES;
\t\t\t\tINFOPLIST_KEY_UIApplicationSceneManifest_Generation = YES;
\t\t\t\tINFOPLIST_KEY_UIApplicationSupportsIndirectInputEvents = YES;
\t\t\t\tINFOPLIST_KEY_UILaunchScreen_Generation = YES;
\t\t\t\tINFOPLIST_KEY_UISupportedInterfaceOrientations_iPhone = UIInterfaceOrientationPortrait;
\t\t\t\tIPHONEOS_DEPLOYMENT_TARGET = 16.4;
\t\t\t\tLD_RUNPATH_SEARCH_PATHS = (
\t\t\t\t\t"$(inherited)",
\t\t\t\t\t"@executable_path/Frameworks",
\t\t\t\t);
\t\t\t\tMARKETING_VERSION = 1.1.0;
\t\t\t\tPRODUCT_BUNDLE_IDENTIFIER = com.example.waterclear;
\t\t\t\tPRODUCT_NAME = "$(TARGET_NAME)";
\t\t\t\tSWIFT_EMIT_LOC_STRINGS = YES;
\t\t\t\tSWIFT_VERSION = 5.0;
\t\t\t\tTARGETED_DEVICE_FAMILY = 1;"""

DEBUG_EXTRA = """\t\t\t\tDEBUG_INFORMATION_FORMAT = dwarf;
\t\t\t\tENABLE_TESTABILITY = YES;
\t\t\t\tGCC_OPTIMIZATION_LEVEL = 0;
\t\t\t\tONLY_ACTIVE_ARCH = YES;
\t\t\t\tSWIFT_ACTIVE_COMPILATION_CONDITIONS = "DEBUG $(inherited)";
\t\t\t\tSWIFT_OPTIMIZATION_LEVEL = "-Onone";"""
RELEASE_EXTRA = """\t\t\t\tDEBUG_INFORMATION_FORMAT = "dwarf-with-dsym";
\t\t\t\tENABLE_NS_ASSERTIONS = NO;
\t\t\t\tSWIFT_COMPILATION_MODE = wholemodule;
\t\t\t\tVALIDATE_PRODUCT = YES;"""

def emit(cid, name, settings, extra=None):
    w(f'\t\t{cid} /* {name} */ = {{')
    w("\t\t\tisa = XCBuildConfiguration;")
    w("\t\t\tbuildSettings = {")
    w(settings)
    if extra:
        w(extra)
    w("\t\t\t};")
    w(f"\t\t\tname = {name};")
    w("\t\t};")

w("\n/* Begin XCBuildConfiguration section */")
emit(ID["proj_dbg"], "Debug", COMMON, DEBUG_EXTRA)
emit(ID["proj_rel"], "Release", COMMON, RELEASE_EXTRA)
emit(ID["target_dbg"], "Debug", TARGET)
emit(ID["target_rel"], "Release", TARGET)
w("/* End XCBuildConfiguration section */")

w("\n/* Begin XCConfigurationList section */")
for key, dbg, rel, note in (
        ("proj_cfg_list", "proj_dbg", "proj_rel", f'Build configuration list for PBXProject "{APP}"'),
        ("target_cfg_list", "target_dbg", "target_rel", f'Build configuration list for PBXNativeTarget "{APP}"')):
    w(f'\t\t{ID[key]} /* {note} */ = {{')
    w("\t\t\tisa = XCConfigurationList;")
    w("\t\t\tbuildConfigurations = (")
    w(f'\t\t\t\t{ID[dbg]} /* Debug */,')
    w(f'\t\t\t\t{ID[rel]} /* Release */,')
    w("\t\t\t);")
    w("\t\t\tdefaultConfigurationIsVisible = 0;")
    w("\t\t\tdefaultConfigurationName = Release;")
    w("\t\t};")
w("/* End XCConfigurationList section */")

w("\t};")
w(f'\trootObject = {ID["project"]} /* Project object */;')
w("}")

root = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
proj_dir = os.path.join(root, f"{APP}.xcodeproj")
os.makedirs(proj_dir, exist_ok=True)
target = os.path.join(proj_dir, "project.pbxproj")
text = "\n".join(out) + "\n"
with open(target, "w") as fp:
    fp.write(text)

defined = set(re.findall(r'^\t\t([A-Z]{2}[0-9]{22})', text, re.M))
used = set(re.findall(r'\b([A-Z]{2}[0-9]{22})\b', text))
print("bytes:", os.path.getsize(target), "objects:", len(defined))
print("undefined:", sorted(used - defined))
print("braces:", text.count("{"), text.count("}"))
