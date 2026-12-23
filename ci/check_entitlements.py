#!/usr/bin/env python3
"""Stops a TestFlight upload if signing dropped any of the app's permissions.

Every part of the app (iPhone app, widget, watch app, watch widget) must come out of signing with
everything its .entitlements file asks for. Without them the app still installs, but Apple Health,
the widgets and friend invites quietly stop working.

Usage, from the repository's top folder: ci/check_entitlements.py path/to/CheetahSteps.app
"""
import pathlib
import plistlib
import subprocess
import sys

APP = pathlib.Path(sys.argv[1])
WATCH = APP / "Watch/CheetahStepsWatch.app"
PARTS = {
    "CheetahSteps.entitlements": APP,
    "CheetahStepsWidget.entitlements": APP / "PlugIns/CheetahStepsWidget.appex",
    "CheetahStepsWatch.entitlements": WATCH,
    "CheetahStepsWatchWidget.entitlements": WATCH / "PlugIns/CheetahStepsWatchWidget.appex",
}
ICLOUD_ENVIRONMENT = "com.apple.developer.icloud-container-environment"


def as_set(value):
    return set(value) if isinstance(value, list) else {value}


def signed_entitlements(bundle):
    result = subprocess.run(
        ["codesign", "-d", "--entitlements", "-", "--xml", str(bundle)],
        check=True, capture_output=True)
    return plistlib.loads(result.stdout) if result.stdout.strip() else {}


problems = []
for source, bundle in PARTS.items():
    wanted = plistlib.loads(pathlib.Path(source).read_bytes())
    if "com.apple.developer.icloud-services" in wanted:
        # Store builds must use the live iCloud database, or invites can't find each other.
        wanted[ICLOUD_ENVIRONMENT] = "Production"
    signed = signed_entitlements(bundle)

    print(f"{bundle.name}:")
    for key in sorted(signed):
        print(f"    {key} = {signed[key]}")

    for key, value in wanted.items():
        # An empty list asks for nothing, so it may be left out.
        if value != [] and not as_set(value) <= as_set(signed.get(key, [])):
            problems.append(f"{bundle.name} lost {key}")
    if signed.get("get-task-allow"):
        problems.append(f"{bundle.name} is signed for development, not for the App Store")

for problem in problems:
    print(f"::error::{problem}")
sys.exit(1 if problems else 0)
