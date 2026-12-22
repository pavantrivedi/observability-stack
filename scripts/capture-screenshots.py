"""Photograph the provisioned Grafana dashboard of a running stack, in dark and light themes.

Used by .github/workflows/screenshots.yml, so the images in the README always come from a real run.
Run from the repository root with GRAFANA_ADMIN_PASSWORD set and the stack up.
"""

import os
import sys

from playwright.sync_api import sync_playwright

GRAFANA = os.environ.get("GRAFANA", "http://127.0.0.1:3000")
PASSWORD = os.environ["GRAFANA_ADMIN_PASSWORD"]
OUT = sys.argv[1] if len(sys.argv) > 1 else "docs/assets"
WINDOW = os.environ.get("WINDOW", "10m")

with sync_playwright() as p:
    browser = p.chromium.launch()
    context = browser.new_context(viewport={"width": 1440, "height": 780}, device_scale_factor=1.5)
    page = context.new_page()

    login = page.request.post(f"{GRAFANA}/login", data={"user": "admin", "password": PASSWORD})
    if not login.ok:
        sys.exit(f"Grafana login failed: HTTP {login.status}")

    for theme in ("dark", "light"):
        url = f"{GRAFANA}/d/obs-overview/?orgId=1&from=now-{WINDOW}&to=now&kiosk&theme={theme}"
        page.goto(url, wait_until="networkidle")
        page.wait_for_timeout(5000)  # let every panel finish its query and draw
        path = f"{OUT}/grafana-{theme}.png"
        page.screenshot(path=path)
        print(f"saved {path}")

    browser.close()
