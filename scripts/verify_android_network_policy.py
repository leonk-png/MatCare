"""Check Android's shipped and debug-only cleartext network policy."""

from pathlib import Path
import sys
import xml.etree.ElementTree as ET


ROOT = Path(__file__).resolve().parents[1]
MANIFEST = ROOT / "android/app/src/main/AndroidManifest.xml"
MAIN_CONFIG = ROOT / "android/app/src/main/res/xml/network_security_config.xml"
DEBUG_CONFIG = ROOT / "android/app/src/debug/res/xml/network_security_config.xml"
RELEASE_CONFIG = ROOT / "android/app/src/release/res/xml/network_security_config.xml"
ANDROID_NS = "{http://schemas.android.com/apk/res/android}"


def cleartext_policy(path: Path) -> str:
    root = ET.parse(path).getroot()
    base = root.find("base-config")
    if base is None:
        raise AssertionError(f"{path.relative_to(ROOT)} must define base-config")
    value = base.get("cleartextTrafficPermitted")
    if value not in {"true", "false"}:
        raise AssertionError(
            f"{path.relative_to(ROOT)} must explicitly set cleartextTrafficPermitted"
        )
    return value


def main() -> int:
    manifest = ET.parse(MANIFEST).getroot()
    application = manifest.find("application")
    if application is None:
        raise AssertionError("Android manifest has no application element")
    if application.get(ANDROID_NS + "usesCleartextTraffic") != "false":
        raise AssertionError("Main Android manifest must deny cleartext traffic")
    if (
        application.get(ANDROID_NS + "networkSecurityConfig")
        != "@xml/network_security_config"
    ):
        raise AssertionError("Main manifest must reference the network security config")
    if cleartext_policy(MAIN_CONFIG) != "false":
        raise AssertionError("Main/release network policy must deny cleartext traffic")
    if cleartext_policy(DEBUG_CONFIG) != "true":
        raise AssertionError("Debug network policy must permit local HTTP development")
    if RELEASE_CONFIG.exists():
        raise AssertionError("Release source set must not override the main network policy")
    print("Android main/release denies cleartext; debug-only local HTTP override is present.")
    return 0


if __name__ == "__main__":
    try:
        raise SystemExit(main())
    except (AssertionError, ET.ParseError) as error:
        print(f"Android network policy check failed: {error}", file=sys.stderr)
        raise SystemExit(1) from error
