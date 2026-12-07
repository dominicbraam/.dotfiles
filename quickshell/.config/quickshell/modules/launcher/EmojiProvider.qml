import QtQuick
import Quickshell
import Quickshell.Io

Item {
    id: root

    property var emojis: []
    property var filteredEmojis: []
    readonly property string databasePath: "/usr/share/rofi-emoji/all_emojis.txt"

    function refresh() {
        emojiDatabase.reload();
    }

    function loadEmojis() {
        const lines = emojiDatabase.text().split("\n");
        const results = [];
        for (const line of lines) {
            if (!line.trim())
                continue;

            const fields = line.split("\t");
            if (fields.length < 5)
                continue;

            results.push({
                "emoji": fields[0],
                "group": fields[1],
                "subgroup": fields[2],
                "name": fields[3],
                "keywords": fields[4].split(" | ").map((keyword) => {
                    return keyword.trim().toLowerCase();
                }).filter((keyword) => {
                    return keyword.length > 0;
                })
            });
        }
        emojis = results;
        filter("");
    }

    function filter(query) {
        const normalizedQuery = query.trim().toLowerCase();
        filteredEmojis = normalizedQuery === "" ? emojis : emojis.filter((item) => {
            const searchable = [item.name, item.group, item.subgroup].concat(item.keywords).join(" ").toLowerCase();
            return searchable.includes(normalizedQuery);
        });
    }

    function selectEmoji(item) {
        pasteProcess.command = ["sh", "-c", 'printf %s "$1" | wl-copy && wtype -M ctrl -P v -p v -m ctrl', "emoji-paste", item.emoji];
        pasteProcess.running = true;
    }

    FileView {
        id: emojiDatabase

        path: root.databasePath
        watchChanges: true
        onLoaded: root.loadEmojis()
        onFileChanged: reload()
        onLoadFailed: (error) => {
            console.error("Failed to load emoji database:", error);
        }
    }

    Process {
        id: pasteProcess
    }

}
