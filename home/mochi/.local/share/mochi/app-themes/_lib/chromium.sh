# shared by the chromium-family recipes. usage: . chromium.sh; mochi_chromium apply|revert <config dir> <flags file name>
# Writes a Mochi theme extension (toolbar, tabs, new tab page) into the browser's own config
# folder and loads it through the browser's user flags file. Only these two things are touched.
mochi_chromium() {
    act="$1"; cfg="$2"; flags="$cfg/$3"; ext="$cfg/mochi-theme"; ntp="$cfg/mochi-newtab"
    if [ "$act" = revert ]; then
        rm -rf -- "$ext" "$ntp"
        [ -f "$flags" ] && sed -i '/^# mochi-theme start$/,/^# mochi-theme end$/d' "$flags"
        echo "reverted"; return 0
    fi
    mkdir -p "$ext"
    cat > "$ext/manifest.json" <<'J'
{
  "manifest_version": 3,
  "name": "Mochi",
  "version": "1.0",
  "description": "Mochi colours: paper toolbar, dough tabs, ink text (made by mochi-style-apps)",
  "theme": {
    "colors": {
      "frame": [247, 233, 222], "frame_inactive": [247, 233, 222],
      "frame_incognito": [229, 210, 196], "frame_incognito_inactive": [229, 210, 196],
      "toolbar": [255, 250, 245], "toolbar_text": [74, 53, 48], "toolbar_button_icon": [74, 53, 48],
      "tab_text": [74, 53, 48], "tab_background_text": [138, 111, 102],
      "tab_background_text_inactive": [138, 111, 102], "bookmark_text": [74, 53, 48],
      "omnibox_background": [255, 255, 255], "omnibox_text": [74, 53, 48],
      "ntp_background": [255, 250, 245], "ntp_text": [74, 53, 48], "ntp_link": [224, 122, 106],
      "button_background": [255, 250, 245]
    },
    "properties": { "ntp_background_alignment": "bottom" }
  }
}
J
    # the Mochi new tab page (mascot, greeting, clock, search, top sites); name + accent filled in here
    rm -rf -- "$ntp"; cp -r "$(dirname "$MOCHI_RECIPE")/_lib/newtab" "$ntp"
    accent="$(python3 -c "import json;print(json.load(open('$HOME/.local/share/mochi/colors.json')).get('primary','#e07a6a'))" 2>/dev/null || echo '#e07a6a')"
    printf 'window.MOCHI = { name: "%s", accent: "%s" };\n' "${MOCHI_NAME:-$USER}" "$accent" > "$ntp/config.js"
    mkdir -p "$(dirname "$flags")"; touch "$flags"
    sed -i '/# mochi-theme$/d; /^# mochi-theme start$/,/^# mochi-theme end$/d' "$flags"
    {
        echo "# mochi-theme start"
        echo "--load-extension=$ext,$ntp"
        echo "--disable-features=DisableLoadExtensionCommandLineSwitch"
        grep -q -- '--ozone-platform-hint' "$flags" || echo "--ozone-platform-hint=auto"
        echo "# mochi-theme end"
    } >> "$flags"
    echo "theme loads at the next start"
}
