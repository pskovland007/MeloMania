#!/usr/bin/env python3
"""CI helper script for patching Android and Windows platform scaffolds."""

import argparse
import re
from pathlib import Path

APP_NAME = "MeloMania"
ANDROID_APP_ID = "com.melomania.app"
WINDOWS_BINARY = "melomania"

FILE_PATHS_XML = """<?xml version="1.0" encoding="utf-8"?>
<paths xmlns:android="http://schemas.android.com/apk/res/android">
    <cache-path name="cache" path="." />
    <external-cache-path name="external_cache" path="." />
    <files-path name="files" path="." />
    <external-files-path name="external_files" path="." />
</paths>
"""

FILE_PROVIDER_SNIPPET = """        <provider
            android:name="androidx.core.content.FileProvider"
            android:authorities="${applicationId}.fileprovider"
            android:exported="false"
            android:grantUriPermissions="true">
            <meta-data
                android:name="android.support.FILE_PROVIDER_PATHS"
                android:resource="@xml/file_paths" />
        </provider>"""


def write_utf8(path: Path, text: str) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(text.replace("\r\n", "\n"), encoding="utf-8", newline="\n")


def patch_android_manifest() -> None:
    manifest_path = Path("android/app/src/main/AndroidManifest.xml")
    if not manifest_path.exists():
        raise FileNotFoundError(f"Missing {manifest_path}")

    content = manifest_path.read_text(encoding="utf-8")
    content = re.sub(r'android:label="[^"]*"', f'android:label="{APP_NAME}"', content, count=1)

    permissions = [
        '<uses-permission android:name="android.permission.INTERNET" />',
        '<uses-permission android:name="android.permission.REQUEST_INSTALL_PACKAGES" />',
    ]
    for perm in permissions:
        if perm not in content:
            content = content.replace("<application", f"    {perm}\n    <application", 1)

    if 'android:authorities="${applicationId}.fileprovider"' not in content:
        content = content.replace("</application>", f"{FILE_PROVIDER_SNIPPET}\n    </application>", 1)

    write_utf8(manifest_path, content)
    write_utf8(Path("android/app/src/main/res/xml/file_paths.xml"), FILE_PATHS_XML)


def patch_android_gradle_kts(gradle_path: Path, has_keystore: bool) -> None:
    content = gradle_path.read_text(encoding="utf-8")
    content = re.sub(r'applicationId\s*=\s*"[^"]*"', f'applicationId = "{ANDROID_APP_ID}"', content)

    if has_keystore and 'create("release")' not in content:
        if "import java.util.Properties" not in content:
            content = "import java.util.Properties\nimport java.io.FileInputStream\n\n" + content

        props_block = (
            'val keystoreProperties = Properties()\n'
            'val keystorePropertiesFile = rootProject.file("key.properties")\n'
            'if (keystorePropertiesFile.exists()) {\n'
            '    keystoreProperties.load(FileInputStream(keystorePropertiesFile))\n'
            '}\n\n'
        )
        content = content.replace("android {", props_block + "android {", 1)

        signing_block = (
            '    signingConfigs {\n'
            '        create("release") {\n'
            '            keyAlias = keystoreProperties.getProperty("keyAlias")\n'
            '            keyPassword = keystoreProperties.getProperty("keyPassword")\n'
            '            storeFile = file(keystoreProperties.getProperty("storeFile"))\n'
            '            storePassword = keystoreProperties.getProperty("storePassword")\n'
            '        }\n'
            '    }\n\n'
            '    buildTypes {'
        )
        content = content.replace("    buildTypes {", signing_block, 1)
        content = content.replace(
            'signingConfig = signingConfigs.getByName("debug")',
            'signingConfig = signingConfigs.getByName("release")',
        )

    write_utf8(gradle_path, content)


def patch_android_gradle_groovy(gradle_path: Path, has_keystore: bool) -> None:
    content = gradle_path.read_text(encoding="utf-8")
    content = re.sub(r'applicationId\s*=\s*"[^"]*"', f'applicationId = "{ANDROID_APP_ID}"', content)
    content = re.sub(r'applicationId\s+"[^"]*"', f'applicationId "{ANDROID_APP_ID}"', content)

    if has_keystore and "signingConfigs {" not in content:
        props_block = (
            'def keystoreProperties = new Properties()\n'
            'def keystorePropertiesFile = rootProject.file("key.properties")\n'
            'if (keystorePropertiesFile.exists()) {\n'
            '    keystoreProperties.load(new FileInputStream(keystorePropertiesFile))\n'
            '}\n\n'
        )
        content = content.replace("android {", props_block + "android {", 1)
        signing_block = (
            '    signingConfigs {\n'
            '        release {\n'
            '            keyAlias keystoreProperties["keyAlias"]\n'
            '            keyPassword keystoreProperties["keyPassword"]\n'
            '            storeFile file(keystoreProperties["storeFile"])\n'
            '            storePassword keystoreProperties["storePassword"]\n'
            '        }\n'
            '    }\n\n'
            '    buildTypes {'
        )
        content = content.replace("    buildTypes {", signing_block, 1)
        content = re.sub(
            r'signingConfig\s*=?\s*signingConfigs\.debug',
            'signingConfig signingConfigs.release',
            content,
        )

    write_utf8(gradle_path, content)


def write_icon_config(platform: str) -> None:
    if platform == "android":
        cfg = (
            "flutter_launcher_icons:\n"
            "  android: true\n"
            "  ios: false\n"
            '  image_path: "assets/icon/app_icon.png"\n'
            '  adaptive_icon_background: "#0E131F"\n'
            '  adaptive_icon_foreground: "assets/icon/app_icon.png"\n'
        )
    else:
        cfg = (
            "flutter_launcher_icons:\n"
            "  android: false\n"
            "  ios: false\n"
            "  windows:\n"
            "    generate: true\n"
            '    image_path: "assets/icon/app_icon.png"\n'
            "    icon_size: 48\n"
        )
    write_utf8(Path("flutter_launcher_icons_ci.yaml"), cfg)


def configure_android() -> None:
    patch_android_manifest()
    has_keystore = (
        Path("android/key.properties").exists()
        and Path("android/app/upload-keystore.jks").exists()
    )
    kts_path = Path("android/app/build.gradle.kts")
    groovy_path = Path("android/app/build.gradle")
    if kts_path.exists():
        patch_android_gradle_kts(kts_path, has_keystore)
    elif groovy_path.exists():
        patch_android_gradle_groovy(groovy_path, has_keystore)
    else:
        raise FileNotFoundError("Android Gradle build file not found.")
    write_icon_config("android")
    print(f"Android configured (release signing: {has_keystore}).")


def configure_windows() -> None:
    cmake_path = Path("windows/CMakeLists.txt")
    if cmake_path.exists():
        text = cmake_path.read_text(encoding="utf-8")
        text = re.sub(r'set\(BINARY_NAME\s+"[^"]*"\)', f'set(BINARY_NAME "{WINDOWS_BINARY}")', text)
        write_utf8(cmake_path, text)

    main_cpp = Path("windows/runner/main.cpp")
    if main_cpp.exists():
        text = main_cpp.read_text(encoding="utf-8")
        text = re.sub(r'window\.Create\(L"[^"]*"', f'window.Create(L"{APP_NAME}"', text)
        write_utf8(main_cpp, text)

    runner_rc = Path("windows/runner/Runner.rc")
    if runner_rc.exists():
        text = runner_rc.read_text(encoding="utf-8", errors="ignore")
        for key in ("FileDescription", "ProductName", "InternalName"):
            text = re.sub(
                rf'(VALUE\s+"{key}",\s+")[^"]*(")',
                rf'\g<1>{APP_NAME}\g<2>',
                text,
            )
        write_utf8(runner_rc, text)

    write_icon_config("windows")
    print("Windows configured.")


def main() -> None:
    parser = argparse.ArgumentParser(description="Configure MeloMania platforms for CI.")
    parser.add_argument("--platform", choices=["android", "windows"], required=True)
    args = parser.parse_args()
    if args.platform == "android":
        configure_android()
    else:
        configure_windows()


if __name__ == "__main__":
    main()
