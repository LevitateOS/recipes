// lockscreen.rhai: the Plasma lock screen look (kscreenlocker's LockScreen.qml,
// in plasma-desktop), restyled to read as the login screen (tools/reclogin,
// docs/reclogin-design/README.md): one of the login's background photographs
// (random at every lock), the login header's OS with the clock and date, the
// login's LOG IN button, and the login's wrong-password line. Everything security stays the packaged QML: apply
// edits only presentation strings and adds one header file, and every colour
// and name comes from the OS facts (os-facts.rhai), none is written out.
// Kept: Switch user, the media controls, the on-screen keyboard, the layout
// label, the OSD, the idle fade and the fallback theme. Defaults stay (the
// kcfg's own: lock after 5 minutes idle, lock on resume); the guest is never
// locked (plasma.rhai already writes that).

// The login's LOG IN button fill: the brand's action red, which is the light
// palette's bad in every variant.
fn button_fill(os) {
    let light = os["light"];
    light["bad"]
}

// The login's light button text: the dark palette's text.
fn button_text(os) {
    let dark = os["dark"];
    dark["text"]
}

// The login header (docs/reclogin-design/README.md) as lock screen QML: the
// OS on the left, the clock and date on the right, at the login's size and
// margins (the login draws a 1920x1080 design scaled as a whole and centred;
// the same scale is taken from the screen here). The time and date read the
// same clock source as the packaged clock; the host line the login shows is
// not available to lock screen QML and is left out. Only modules the packaged
// lock screen already imports, so unlocking gains no new dependency.
//
// The login's fonts (Newsreader, Newsreader Display, Instrument Sans) are the
// login-screen group's files in /usr/share/reclogin/fonts, not system fonts:
// fontconfig does not know them. The FontLoaders below register them for this
// process (the lock screen's own greeter), which is all that needs them.
// Without the login-screen group the files are absent, the loaders stay
// empty and the system's serif and sans are used; unlocking never depends on
// them. The login-screen group's fonts also reach the password field and the
// button through the same process-wide registration (a family named in QML
// resolves once any loader has added it).
fn header_qml(os, pal) {
    let icon = "distributor-logo-" + os["id"];
    let name = os["name"];
    let text = pal["text"];
    let secondary = pal["text_secondary"];
    let accent = pal["accent"];
    let t = "import QtQuick\n";
    t += "import QtQuick.Layouts\n";
    t += "\n";
    t += "import org.kde.plasma.clock as PlasmaClock\n";
    t += "import org.kde.plasma.components as PlasmaComponents3\n";
    t += "import org.kde.kirigami as Kirigami\n";
    t += "\n";
    t += "// The login screen's header for the lock screen (lockscreen.rhai).\n";
    t += "RowLayout {\n";
    t += "    id: header\n";
    t += "\n";
    t += "    // Set by the lock screen to the clock's drop shadow, so the packaged\n";
    t += "    // fade logic that drives it keeps working.\n";
    t += "    property Item shadow\n";
    t += "\n";
    t += "    // The login's design is 1920x1080, scaled as a whole and centred.\n";
    t += "    readonly property real designScale: parent ? Math.max(0.3, Math.min(parent.width / 1920, parent.height / 1080)) : 1\n";
    t += "    readonly property real sideMargin: parent ? (parent.width - 1920 * designScale) / 2 + 250 * designScale : 0\n";
    t += "    readonly property real topOffset: parent ? (parent.height - 1080 * designScale) / 2 + 136 * designScale : 0\n";
    t += "\n";
    t += "    spacing: 14 * designScale\n";
    t += "\n";
    t += "    FontLoader { id: serif; source: \"file:///usr/share/reclogin/fonts/Newsreader.ttf\" }\n";
    t += "    FontLoader { id: serifDisplay; source: \"file:///usr/share/reclogin/fonts/NewsreaderDisplay.ttf\" }\n";
    t += "    FontLoader { id: sans; source: \"file:///usr/share/reclogin/fonts/InstrumentSans.ttf\" }\n";
    t += "\n";
    t += "    PlasmaClock.Clock {\n";
    t += "        id: timeSource\n";
    t += "        trackSeconds: Qt.locale().timeFormat(Locale.ShortFormat).includes(\"s\")\n";
    t += "    }\n";
    t += "\n";
    t += "    Kirigami.Icon {\n";
    t += "        source: \"" + icon + "\"\n";
    t += "        isMask: true\n";
    t += "        color: \"" + accent + "\"\n";
    t += "        implicitWidth: 34 * header.designScale\n";
    t += "        implicitHeight: 34 * header.designScale\n";
    t += "        Layout.alignment: Qt.AlignTop\n";
    t += "    }\n";
    t += "\n";
    t += "    PlasmaComponents3.Label {\n";
    t += "        text: \"" + name + "\"\n";
    t += "        font.family: serif.status === FontLoader.Ready ? serif.name : \"serif\"\n";
    t += "        font.pixelSize: 30 * header.designScale\n";
    t += "        font.letterSpacing: -0.6 * header.designScale\n";
    t += "        color: \"" + text + "\"\n";
    t += "        textFormat: Text.PlainText\n";
    t += "        Layout.alignment: Qt.AlignTop\n";
    t += "        Layout.topMargin: 2 * header.designScale\n";
    t += "    }\n";
    t += "\n";
    t += "    Item {\n";
    t += "        Layout.fillWidth: true\n";
    t += "    }\n";
    t += "\n";
    t += "    ColumnLayout {\n";
    t += "        spacing: 4 * header.designScale\n";
    t += "        Layout.alignment: Qt.AlignTop\n";
    t += "\n";
    t += "        PlasmaComponents3.Label {\n";
    t += "            text: Qt.formatTime(timeSource.dateTime, Qt.locale(), Locale.ShortFormat)\n";
    t += "            font.family: serifDisplay.status === FontLoader.Ready ? serifDisplay.name : \"serif\"\n";
    t += "            font.pixelSize: 52 * header.designScale\n";
    t += "            font.letterSpacing: -1.5 * header.designScale\n";
    t += "            lineHeight: 1.0\n";
    t += "            lineHeightMode: Text.ProportionalHeight\n";
    t += "            color: \"" + text + "\"\n";
    t += "            textFormat: Text.PlainText\n";
    t += "            renderType: Text.NativeRendering\n";
    t += "            Layout.alignment: Qt.AlignRight\n";
    t += "        }\n";
    t += "\n";
    t += "        PlasmaComponents3.Label {\n";
    t += "            text: Qt.formatDate(timeSource.dateTime, Qt.locale(), Locale.LongFormat)\n";
    t += "            font.family: sans.status === FontLoader.Ready ? sans.name : Kirigami.Theme.defaultFont.family\n";
    t += "            font.pixelSize: Math.max(12, 14 * header.designScale)\n";
    t += "            color: \"" + secondary + "\"\n";
    t += "            textFormat: Text.PlainText\n";
    t += "            renderType: Text.NativeRendering\n";
    t += "            Layout.alignment: Qt.AlignRight\n";
    t += "        }\n";
    t += "    }\n";
    t += "}\n";
    t
}

// The password field's look for MainBlock.qml: the login's square field, a
// sunken fill with a one pixel border (the accent while it has focus, the rule
// otherwise), in the login's sans. Only presentation: the id, the text
// binding, the signals and the keys stay the packaged ones.
fn field_qml(os, pal) {
    let sunken = pal["surface_sunken"];
    let rule = pal["rule"];
    let accent = pal["accent"];
    let text = pal["text"];
    let t = "        PlasmaExtras.PasswordField {\n";
    t += "            id: passwordBox\n";
    t += "            FontLoader { id: loginSans; source: \"file:///usr/share/reclogin/fonts/InstrumentSans.ttf\" }\n";
    t += "            font.family: loginSans.status === FontLoader.Ready ? loginSans.name : Kirigami.Theme.defaultFont.family\n";
    t += "            font.pixelSize: Math.max(14, 18 * sessionManager.designScale)\n";
    t += "            color: \"" + text + "\"\n";
    t += "            Layout.preferredHeight: Math.max(36, 56 * sessionManager.designScale)\n";
    t += "            leftPadding: Math.max(10, 20 * sessionManager.designScale)\n";
    t += "            background: Rectangle {\n";
    t += "                color: \"" + sunken + "\"\n";
    t += "                border.width: 1\n";
    t += "                border.color: passwordBox.activeFocus ? \"" + accent + "\" : \"" + rule + "\"\n";
    t += "            }\n";
    t
}

// The login's LOG IN button for MainBlock.qml's password row, as the lock
// screen's UNLOCK button: the same id and handlers, only the presentation
// changes. The word is the packaged "Unlock" (the string the button already
// carries as its accessible name, so it keeps its translations), upper-cased
// like the login's button: a lock screen unlocks, it does not log in, and the
// login's own rule (docs/reclogin.md) is that the screen never offers an
// unlock prompt for a running session, so its "LOG IN" would be the wrong
// word here. Colours are the facts above.
fn login_button_qml(os, pal) {
    let fill = button_fill(os);
    let on_fill = button_text(os);
    let accent = pal["accent"];
    let t = "        PlasmaComponents3.Button {\n";
    t += "            id: loginButton\n";
    t += "            Accessible.name: i18ndc(\"plasma_shell_org.kde.plasma.desktop\", \"@action:button accessible only\", \"Unlock\")\n";
    t += "            text: i18ndc(\"plasma_shell_org.kde.plasma.desktop\", \"@action:button accessible only\", \"Unlock\").toLocaleUpperCase(Qt.locale())\n";
    t += "            font.family: loginSans.status === FontLoader.Ready ? loginSans.name : Kirigami.Theme.defaultFont.family\n";
    t += "            font.pixelSize: Math.max(12, 13 * sessionManager.designScale)\n";
    t += "            font.weight: Font.DemiBold\n";
    t += "            font.letterSpacing: 1.5\n";
    t += "            Layout.preferredHeight: passwordBox.Layout.preferredHeight\n";
    t += "            Layout.alignment: Qt.AlignLeft\n";
    t += "            Layout.preferredWidth: Math.max(implicitWidth, 118 * sessionManager.designScale)\n";
    t += "            Layout.topMargin: 12 * sessionManager.designScale\n";
    t += "            opacity: loginButton.down ? 0.85 : 1\n";
    t += "\n";
    t += "            background: Rectangle {\n";
    t += "                color: \"" + fill + "\"\n";
    t += "                border.width: loginButton.activeFocus ? 2 : 0\n";
    t += "                border.color: \"" + accent + "\"\n";
    t += "            }\n";
    t += "\n";
    t += "            contentItem: PlasmaComponents3.Label {\n";
    t += "                text: loginButton.text\n";
    t += "                font: loginButton.font\n";
    t += "                color: \"" + on_fill + "\"\n";
    t += "                horizontalAlignment: Text.AlignHCenter\n";
    t += "                verticalAlignment: Text.AlignVCenter\n";
    t += "                elide: Text.ElideRight\n";
    t += "            }\n";
    t += "\n";
    t += "            onClicked: sessionManager.startLogin()\n";
    t += "            Keys.onEnterPressed: clicked()\n";
    t += "            Keys.onReturnPressed: clicked()\n";
    t += "        }\n";
    t
}

fn apply(tree, os, mode) {
    let pal = os[mode];
    let lockdir = "usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/";
    // The header is ours; everything else stays packaged logic.
    put(tree, lockdir + "LevitateHeader.qml", header_qml(os, pal), 0o644);

    // The wallpaper is one of the login's own background photographs (the
    // login-screen group's /usr/share/reclogin/backgrounds: three per OS,
    // the same ones the login page picks from), through the packaged
    // slideshow wallpaper plugin of plasma-workspace (org.kde.slideshow),
    // so the two screens share their pictures. The keys are the plugin's own
    // (contents/config/main.xml): SlidePaths (the folder), SlideshowMode=0
    // (random order) and SlideInterval (seconds between pictures; about 23
    // days, so the picture chosen when the screen locks stays while it is
    // locked: a lock screen is a new process at every lock, so the choice is
    // new every time). The art is the login's, not the desktop's: where the
    // login-screen group is not installed the folder does not exist and the
    // plugin shows the system's default wallpaper (the OS's, which
    // plasma.rhai points the Global Theme at). kscreenlockerrc is read from
    // /etc/xdg like any KDE configuration; a person's own choice in System
    // Settings (Screen Locking, Appearance) is written to their own file,
    // which wins key by key: another plugin or another folder replaces these.
    let rc = "[Greeter]\nWallpaperPlugin=org.kde.slideshow\n\n";
    rc += "[Greeter][Wallpaper][org.kde.slideshow][General]\n";
    rc += "SlidePaths=/usr/share/reclogin/backgrounds\n";
    rc += "SlideshowMode=0\n";
    rc += "SlideInterval=2000000\n";
    put(tree, "etc/xdg/kscreenlockerrc", rc, 0o644);

    let ui = lockdir + "LockScreenUi.qml";
    let text = tree_text(tree, ui);
    // The strings the lock screen says ("Unlocking failed", "Caps Lock is on")
    // stay the packaged, translated ones: the login's English wording is the
    // same meaning, and replacing them would drop their translations.
    // The clock moves from the middle of the screen to the login's header:
    // the OS on the left, the time and date on the right. The id stays and the
    // header declares the shadow property itself, so the packaged fade logic
    // (WallpaperFader drives clock.opacity and clock.shadow.opacity, and
    // honours hideClockWhenIdle) keeps working on the whole header.
    let clock = "        Clock {\n";
    clock += "            id: clock\n";
    clock += "            property Item shadow: clockShadow\n";
    clock += "            visible: y > 0 && config.alwaysShowClock\n";
    clock += "            anchors.horizontalCenter: parent.horizontalCenter\n";
    clock += "            y: (mainBlock.userList.y + mainStack.y)/2 - height/2\n";
    clock += "            Layout.alignment: Qt.AlignBaseline\n";
    clock += "        }\n";
    if !text.contains(clock) { throw "plasma: the lock screen no longer centres its clock"; }
    let header = "        LevitateHeader {\n";
    header += "            id: clock\n";
    header += "            shadow: clockShadow\n";
    header += "            visible: config.alwaysShowClock\n";
    header += "            anchors.top: parent.top\n";
    header += "            anchors.left: parent.left\n";
    header += "            anchors.right: parent.right\n";
    header += "            anchors.topMargin: clock.topOffset\n";
    header += "            anchors.leftMargin: clock.sideMargin\n";
    header += "            anchors.rightMargin: clock.sideMargin\n";
    header += "            height: implicitHeight\n";
    header += "        }\n";
    text = text.replace(clock, header);
    put(tree, ui, text, 0o644);

    let main = lockdir + "MainBlock.qml";
    let body = tree_text(tree, main);
    // Window's attached type (the screen's size, for the login's scale) comes
    // from QtQuick.Window.
    let layouts = "import QtQuick.Layouts\n";
    if !body.contains(layouts) { throw "plasma: the lock screen main block no longer imports QtQuick.Layouts"; }
    body = body.replace(layouts, layouts + "import QtQuick.Window\n");
    // The login's scale for the field and the button. (Their font loader sits
    // inside the field: a main block's own children must be items. It is a
    // second loader of the header's file; the family is registered once for the
    // process, and where the login-screen group is absent it stays empty and the
    // theme's own font is used.)
    let alias = "    property alias showPassword: passwordBox.showPassword\n";
    if !body.contains(alias) { throw "plasma: the lock screen main block no longer has its showPassword alias"; }
    let scale = alias;
    scale += "    // The login's 1920x1080 design, scaled as a whole (lockscreen.rhai).\n";
    scale += "    readonly property real designScale: Window.window ? Math.max(0.3, Math.min(Window.window.width / 1920, Window.window.height / 1080)) : 1\n";
    body = body.replace(alias, scale);
    // The login puts its button under the field, left-aligned; the packaged
    // row (field and round button side by side) becomes a column, same id.
    let row = "    RowLayout {\n        id: passwordLayout\n";
    if !body.contains(row) { throw "plasma: the lock screen password row no longer is a RowLayout named passwordLayout"; }
    body = body.replace(row, "    ColumnLayout {\n        id: passwordLayout\n");
    // The password field: the login's square field in the login's sans.
    let field = "        PlasmaExtras.PasswordField {\n";
    field += "            id: passwordBox\n";
    field += "            font.pointSize: Kirigami.Theme.defaultFont.pointSize + 1\n";
    if !body.contains(field) { throw "plasma: the lock screen password field no longer sets its size"; }
    body = body.replace(field, field_qml(os, pal));
    // The round icon button becomes the login's button.
    let button = "        PlasmaComponents3.Button {\n";
    button += "            id: loginButton\n";
    button += "            Accessible.name: i18ndc(\"plasma_shell_org.kde.plasma.desktop\", \"@action:button accessible only\", \"Unlock\")\n";
    button += "            Layout.preferredHeight: passwordBox.implicitHeight\n";
    button += "            Layout.preferredWidth: loginButton.Layout.preferredHeight\n";
    button += "\n";
    button += "            icon.name: LayoutMirroring.enabled ? \"go-previous\" : \"go-next\"\n";
    button += "\n";
    button += "            onClicked: sessionManager.startLogin()\n";
    button += "            Keys.onEnterPressed: clicked()\n";
    button += "            Keys.onReturnPressed: clicked()\n";
    button += "        }\n";
    if !body.contains(button) { throw "plasma: the lock screen no longer has the round unlock button"; }
    body = body.replace(button, login_button_qml(os, pal));
    put(tree, main, body, 0o644);
}
