# ⚡ Makey Makey Birthday Party

Party games for a [Makey Makey](https://makeymakey.com) on the big screen (laptop → TV over HDMI), made for 6-year-olds. Hebrew and English.

**▶️ Play: https://ses100.github.io/makey-makey-party/**

## Games
1. **🤝 Human chain:** kids hold hands to close the circuit and the screen explodes with lightning. Add more kids each round.
2. **🕺 Glow freeze dance:** the music plays only while the chain is connected. Let go and everyone freezes!
3. **🖐️ Hand piano:** each kid holds a clip and is a "key". The player holds EARTH and high-fives them to play *Happy Birthday*.
4. **🔔 Buzzer quiz:** two teams guess blurred logos (kids' shows and brands), animal sounds, or your own pictures.
5. **🙌 High-five race:** how many high-fives can a pair do in 10 seconds?
6. **⬆️ Stomp dance:** a dance-pad game on 4 foil pads.

The **🔌 How to connect** screen has a wiring diagram for every game (printable).

## Setup
- Open the link above in Chrome, press **⚙️ Setup** and enter the birthday kid's name. You can add photos of the kid (they're saved only in your browser), fun pictures, and music (MP3 files or YouTube links).
- The Makey Makey works like a keyboard, so you can try everything with the arrow keys and Space before plugging it in.
- **M** returns to the menu. Every screen shows its keys at the bottom.

### Running it offline
Download the repo and double-click `Start Party.command` (Mac). It starts a tiny local web server, which YouTube needs; everything else also works by opening `index.html` directly.

### Built-in pictures (optional)
To bake pictures into your own copy, copy `images/images.example.js` to `images/images.js` and fill it in (it's git-ignored). `tools/cutout.swift` (Mac) cuts people out of photos locally: `swift tools/cutout.swift <photos-folder> <output-folder>`.

## עברית
משחקי מסיבה ל-Makey Makey על מסך הטלוויזיה: שרשרת אנושית, ריקוד הקפאה זוהר, פסנתר ידיים, חידון זריז, מרוץ כיפים וריקוד החצים. פותחים את הקישור למעלה ב-Chrome, נכנסים ל-⚙️ הגדרות ומכניסים את השם (ואם רוצים גם תמונות ומוזיקה). המסך "🔌 איך מחברים" מראה איך לחבר כל משחק.

## Credits
- Animal sounds: Wikimedia Commons (public domain / Creative Commons). Authors and licenses are listed in the site's Setup screen and in `sounds/credits.json`.
- Logos are trademarks of their owners, shown for a non-commercial party quiz. The source of each file is in `logos/logos.js`.
