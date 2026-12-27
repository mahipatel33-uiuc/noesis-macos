"""Regenerate native project metadata after adding Swift source files."""
from pathlib import Path
files = sorted(Path('Sources/Noesis').glob('*.swift'))+[Path('Sources/Noesis/shore.png')]
def key(i): return f'{i:024X}'
objects=[]
def add(i,isa,fields):
    objects.append(f'{key(i)} = {{isa = {isa}; {fields} }};')
def refs(indices):return '('+', '.join(map(key,indices))+')'
for i,src in enumerate(files):
    kind='sourcecode.swift' if src.suffix=='.swift' else 'image.png'
    add(i+100,'PBXFileReference',f'lastKnownFileType = {kind}; path = "{src}"; sourceTree = SOURCE_ROOT;')
    add(i+200,'PBXBuildFile',f'fileRef = {key(i+100)};')
add(1,'PBXProject',f'buildConfigurationList = {key(2)}; compatibilityVersion = "Xcode 14.0"; developmentRegion = en; knownRegions = (en, Base); mainGroup = {key(3)}; productRefGroup = {key(4)}; projectDirPath = ""; targets = {refs([5])};')
add(3,'PBXGroup',f'children = {refs(list(range(100,100+len(files)))+[4])}; sourceTree = "<group>";')
add(4,'PBXGroup',f'children = {refs([6])}; name = Products; sourceTree = "<group>";')
add(6,'PBXFileReference','explicitFileType = wrapper.application; path = NOESIS.app; sourceTree = BUILT_PRODUCTS_DIR;')
add(5,'PBXNativeTarget',f'buildConfigurationList = {key(7)}; buildPhases = {refs([8,9,10,20])}; buildRules = (); dependencies = (); name = NOESIS; productName = NOESIS; productReference = {key(6)}; productType = "com.apple.product-type.application";')
for k,kind,items in [(8,'Sources',range(200,199+len(files))),(9,'Frameworks',[]),(10,'Resources',[199+len(files)])]:
    add(k,'PBX'+kind+'BuildPhase',f'buildActionMask = 2147483647; files = {refs(items)}; runOnlyForDeploymentPostprocessing = 0;')
for index,start,fields in [(2,11,'MACOSX_DEPLOYMENT_TARGET = 14.0; SDKROOT = macosx; SWIFT_VERSION = 5.0; CLANG_ENABLE_MODULES = YES;'),(7,13,'INFOPLIST_FILE = Info.plist; EXECUTABLE_NAME = Noesis; PRODUCT_MODULE_NAME = Noesis; ENABLE_USER_SCRIPT_SANDBOXING = NO; INFOPLIST_KEY_NSCalendarsWriteOnlyAccessUsageDescription = "Add only deadlines you choose to your default calendar."; PRODUCT_BUNDLE_IDENTIFIER = local.noesis.study; PRODUCT_NAME = NOESIS; CODE_SIGN_IDENTITY = "-"; ENABLE_APP_SANDBOX = NO;')]:
    add(index,'XCConfigurationList',f'buildConfigurations = {refs([start,start+1])}; defaultConfigurationIsVisible = 0; defaultConfigurationName = Release;')
    for off,name in enumerate(['Debug','Release']):
        settings=fields+(' SWIFT_OPTIMIZATION_LEVEL = "-Onone";' if off==0 else '')
        add(start+off,'XCBuildConfiguration',f'buildSettings = {{ {settings} }}; name = {name};')
add(20,"PBXShellScriptBuildPhase",r'''alwaysOutOfDate = 1; buildActionMask = 2147483647; files = (); name = "Bundle native extras"; runOnlyForDeploymentPostprocessing = 0; shellPath = /bin/bash; shellScript = "set -eu\nmkdir -p .build\nswift Icon.swift\ncp .build/NOESIS.icns \"$TARGET_BUILD_DIR/$UNLOCALIZED_RESOURCES_FOLDER_PATH/\"\nbash inference.sh \"$TARGET_BUILD_DIR/$CONTENTS_FOLDER_PATH\"\nbash widget.sh \"$TARGET_BUILD_DIR/$CONTENTS_FOLDER_PATH\"\n";''')
Path('NOESIS.xcodeproj/project.pbxproj').write_text('// !$*UTF8*$!\n{ archiveVersion = 1; classes = {}; objectVersion = 56; objects = {\n'+'\n'.join(objects)+'\n}; rootObject = '+key(1)+'; }\n')
