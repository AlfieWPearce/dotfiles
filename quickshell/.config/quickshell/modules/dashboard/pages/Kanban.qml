import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

import "../../../theme"

Item {
    id: root

    readonly property real boardWidth: Math.max(900, columns.length * 240)
    implicitWidth: boardWidth
    implicitHeight: 540

    property var destinations: []
    property var columns: []
    property string noteText: ""
    property string statusText: ""
    property int destinationIndex: -1
    property bool pendingNoteSave: false
    property bool loadingDestination: false
    property string writeKind: ""
    property string writePath: ""
    property int editingColumn: -1
    property int editingCard: -1
    property bool noteEditing: false
    property string createKind: "note"
    property string pendingDestinationPath: ""
    property string createError: ""
    property int deletingColumnIndex: -1
    property int renamingColumnIndex: -1

    readonly property var selectedDestination: destinationIndex >= 0
        && destinationIndex < destinations.length
            ? destinations[destinationIndex] : null

    readonly property string backendScript:
        "import json, re, sys\n" +
        "from pathlib import Path\n" +
        "vault = Path.home() / 'vault'\n" +
        "mode = sys.argv[1]\n" +
        "heading_re = re.compile(r'^##[ \\t]+(.+?)[ \\t]*$', re.M)\n" +
        "card_re = re.compile(r'^-\\s+\\[([ xX])\\]\\s+(?:###\\s+)?(.+?)\\s*$')\n" +
        "def columns_from(text):\n" +
        "    lines = text.splitlines()\n" +
        "    headings = [(i, m.group(1)) for i, line in enumerate(lines) if (m := heading_re.match(line))]\n" +
        "    result = []\n" +
        "    for number, (start, name) in enumerate(headings):\n" +
        "        end = headings[number + 1][0] if number + 1 < len(headings) else len(lines)\n" +
        "        for i in range(start + 1, end):\n" +
        "            if re.match(r'^%%\\s*kanban:settings', lines[i]):\n" +
        "                end = i\n" +
        "                break\n" +
        "        cards = []\n" +
        "        for line in lines[start + 1:end]:\n" +
        "            card = card_re.match(line)\n" +
        "            if card:\n" +
        "                cards.append({'title': card.group(2), 'checked': card.group(1).lower() == 'x'})\n" +
        "        result.append({'name': name, 'cards': cards})\n" +
        "    return result\n" +
        "if mode == 'discover':\n" +
        "    files = list(vault.glob('*.md')) + list((vault / 'Kanban').glob('*.md'))\n" +
        "    result = []\n" +
        "    for path in sorted(set(files)):\n" +
        "        text = path.read_text(encoding='utf-8')\n" +
        "        kind = 'kanban' if re.search(r'(?m)^kanban-plugin:\\s*board\\s*$', text) else 'note'\n" +
        "        relative = str(path.relative_to(vault))\n" +
        "        result.append({'label': ('Kanban · ' if kind == 'kanban' else 'Note · ') + relative, 'path': str(path), 'kind': kind})\n" +
        "    print(json.dumps(result))\n" +
        "elif mode == 'load':\n" +
        "    path, kind = sys.argv[2:4]\n" +
        "    text = Path(path).read_text(encoding='utf-8')\n" +
        "    print(json.dumps({'text': text} if kind == 'note' else {'columns': columns_from(text)}))\n" +
        "elif mode == 'save-note':\n" +
        "    Path(sys.argv[2]).write_text(sys.argv[3], encoding='utf-8')\n" +
        "elif mode in ('create-note', 'create-board'):\n" +
        "    name = re.sub(r'[\\\\/:*?\"<>|]+', '-', sys.argv[2]).strip(' .')\n" +
        "    if name.lower().endswith('.md'):\n" +
        "        name = name[:-3].strip(' .')\n" +
        "    if not name or name in ('.', '..'):\n" +
        "        raise ValueError('Enter a valid file name')\n" +
        "    directory = vault / 'Kanban' if mode == 'create-board' else vault\n" +
        "    directory.mkdir(parents=True, exist_ok=True)\n" +
        "    path = directory / (name + '.md')\n" +
        "    if path.exists():\n" +
        "        raise FileExistsError('A Markdown file with that name already exists')\n" +
        "    if mode == 'create-board':\n" +
        "        content = '---\\nkanban-plugin: board\\n---\\n\\n## Backlog\\n\\n## In Progress\\n\\n## Done\\n'\n" +
        "        path.write_text(content, encoding='utf-8')\n" +
        "    else:\n" +
        "        path.write_text('', encoding='utf-8')\n" +
        "    print(path)\n" +
        "elif mode == 'add-column':\n" +
        "    path, name = Path(sys.argv[2]), sys.argv[3].strip()\n" +
        "    if not name or '\\n' in name or '\\r' in name:\n" +
        "        raise ValueError('Enter a valid column name')\n" +
        "    text = path.read_text(encoding='utf-8')\n" +
        "    if not re.search(r'(?m)^kanban-plugin:\\s*board\\s*$', text):\n" +
        "        raise ValueError('Selected file is not a Kanban board')\n" +
        "    headings = [m.group(1).strip() for m in heading_re.finditer(text)]\n" +
        "    if any(heading.casefold() == name.casefold() for heading in headings):\n" +
        "        raise ValueError('A column with that name already exists')\n" +
        "    settings = re.search(r'(?m)^%%\\s*kanban:settings', text)\n" +
        "    insertion = settings.start() if settings else len(text)\n" +
        "    before = text[:insertion].rstrip()\n" +
        "    after = text[insertion:].lstrip('\\r\\n')\n" +
        "    separator = '\\n\\n' if before else ''\n" +
        "    text = before + separator + '## ' + name + '\\n'\n" +
        "    if after:\n" +
        "        text += '\\n\\n' + after\n" +
        "    path.write_text(text, encoding='utf-8')\n" +
        "    print(path)\n" +
        "elif mode == 'rename-column':\n" +
        "    path, old_name, new_name = Path(sys.argv[2]), sys.argv[3], sys.argv[4].strip()\n" +
        "    if not new_name or '\\n' in new_name or '\\r' in new_name:\n" +
        "        raise ValueError('Enter a valid column name')\n" +
        "    text = path.read_text(encoding='utf-8')\n" +
        "    headings = list(heading_re.finditer(text))\n" +
        "    if any(m.group(1).strip().casefold() == new_name.casefold() and m.group(1).strip() != old_name for m in headings):\n" +
        "        raise ValueError('A column with that name already exists')\n" +
        "    for heading in headings:\n" +
        "        if heading.group(1).strip() == old_name:\n" +
        "            text = text[:heading.start(1)] + new_name + text[heading.end(1):]\n" +
        "            path.write_text(text, encoding='utf-8')\n" +
        "            print(path)\n" +
        "            break\n" +
        "    else:\n" +
        "        raise ValueError('Could not find Kanban column: ' + old_name)\n" +
        "elif mode == 'delete-column':\n" +
        "    path, name = Path(sys.argv[2]), sys.argv[3]\n" +
        "    text = path.read_text(encoding='utf-8')\n" +
        "    headings = list(heading_re.finditer(text))\n" +
        "    for number, heading in enumerate(headings):\n" +
        "        if heading.group(1).strip() != name:\n" +
        "            continue\n" +
        "        end = headings[number + 1].start() if number + 1 < len(headings) else len(text)\n" +
        "        settings = re.search(r'(?m)^%%\\s*kanban:settings', text[heading.end():end])\n" +
        "        if settings:\n" +
        "            end = heading.end() + settings.start()\n" +
        "        text = text[:heading.start()] + text[end:]\n" +
        "        path.write_text(text, encoding='utf-8')\n" +
        "        print(path)\n" +
        "        break\n" +
        "    else:\n" +
        "        raise ValueError('Could not find Kanban column: ' + name)\n" +
        "elif mode == 'move-card':\n" +
        "    path, source_name, source_card, target_name, expected_title = sys.argv[2:7]\n" +
        "    source_card = int(source_card)\n" +
        "    lines = Path(path).read_text(encoding='utf-8').splitlines(keepends=True)\n" +
        "    def bounds(name):\n" +
        "        starts = [(i, m.group(1)) for i, line in enumerate(lines) if (m := heading_re.match(line.rstrip('\\r\\n')))]\n" +
        "        for number, (start, heading) in enumerate(starts):\n" +
        "            if heading == name:\n" +
        "                end = starts[number + 1][0] if number + 1 < len(starts) else len(lines)\n" +
        "                for i in range(start + 1, end):\n" +
        "                    if re.match(r'^%%\\s*kanban:settings', lines[i]):\n" +
        "                        end = i\n" +
        "                        break\n" +
        "                return start, end\n" +
        "        raise ValueError('Could not find Kanban column: ' + name)\n" +
        "    start, end = bounds(source_name)\n" +
        "    card_starts = [i for i in range(start + 1, end) if card_re.match(lines[i].rstrip('\\r\\n'))]\n" +
        "    if source_card < 0 or source_card >= len(card_starts):\n" +
        "        raise ValueError('The selected card no longer exists')\n" +
        "    block_start = card_starts[source_card]\n" +
        "    card_match = card_re.match(lines[block_start].rstrip('\\r\\n'))\n" +
        "    if not card_match or card_match.group(2) != expected_title:\n" +
        "        raise ValueError('The selected card changed; reload the board before moving it')\n" +
        "    block_end = card_starts[source_card + 1] if source_card + 1 < len(card_starts) else end\n" +
        "    block = lines[block_start:block_end]\n" +
        "    del lines[block_start:block_end]\n" +
        "    target_start, target_end = bounds(target_name)\n" +
        "    while target_end > target_start + 1 and not lines[target_end - 1].strip():\n" +
        "        target_end -= 1\n" +
        "    while block and not block[-1].strip():\n" +
        "        block.pop()\n" +
        "    if block and not block[-1].endswith(('\\n', '\\r')):\n" +
        "        block[-1] += '\\n'\n" +
        "    if target_end > target_start + 1 and lines[target_end - 1].strip():\n" +
        "        block.insert(0, '\\n')\n" +
        "    lines[target_end:target_end] = block\n" +
        "    Path(path).write_text(''.join(lines), encoding='utf-8')\n" +
        "elif mode == 'edit-card':\n" +
        "    path, column_name, card_index, expected_title, new_title = sys.argv[2:7]\n" +
        "    card_index = int(card_index)\n" +
        "    lines = Path(path).read_text(encoding='utf-8').splitlines(keepends=True)\n" +
        "    starts = [(i, m.group(1)) for i, line in enumerate(lines) if (m := heading_re.match(line.rstrip('\\r\\n')))]\n" +
        "    for number, (start, name) in enumerate(starts):\n" +
        "        if name != column_name:\n" +
        "            continue\n" +
        "        end = starts[number + 1][0] if number + 1 < len(starts) else len(lines)\n" +
        "        for i in range(start + 1, end):\n" +
        "            if re.match(r'^%%\\s*kanban:settings', lines[i]):\n" +
        "                end = i\n" +
        "                break\n" +
        "        cards = [i for i in range(start + 1, end) if card_re.match(lines[i].rstrip('\\r\\n'))]\n" +
        "        if card_index < 0 or card_index >= len(cards):\n" +
        "            raise ValueError('The selected card no longer exists')\n" +
        "        line_index = cards[card_index]\n" +
        "        line = lines[line_index]\n" +
        "        match = card_re.match(line.rstrip('\\r\\n'))\n" +
        "        if not match or match.group(2) != expected_title:\n" +
        "            raise ValueError('The selected card changed; reload the board before editing it')\n" +
        "        lines[line_index] = line[:match.start(2)] + new_title + line[match.end(2):]\n" +
        "        break\n" +
        "    else:\n" +
        "        raise ValueError('Could not find Kanban column: ' + column_name)\n" +
        "    Path(path).write_text(''.join(lines), encoding='utf-8')\n" +
        "elif mode == 'add-card':\n" +
        "    path, column_name, title = sys.argv[2:5]\n" +
        "    lines = Path(path).read_text(encoding='utf-8').splitlines(keepends=True)\n" +
        "    starts = [(i, m.group(1)) for i, line in enumerate(lines) if (m := heading_re.match(line.rstrip('\\r\\n')))]\n" +
        "    for number, (start, name) in enumerate(starts):\n" +
        "        if name != column_name:\n" +
        "            continue\n" +
        "        end = starts[number + 1][0] if number + 1 < len(starts) else len(lines)\n" +
        "        for i in range(start + 1, end):\n" +
        "            if re.match(r'^%%\\s*kanban:settings', lines[i]):\n" +
        "                end = i\n" +
        "                break\n" +
        "        while end > start + 1 and not lines[end - 1].strip():\n" +
        "            end -= 1\n" +
        "        newline = '\\r\\n' if any(line.endswith('\\r\\n') for line in lines) else '\\n'\n" +
        "        if end > start + 1 and lines[end - 1].strip():\n" +
        "            lines.insert(end, newline)\n" +
        "            end += 1\n" +
        "        lines.insert(end, '- [ ] ### ' + title + newline)\n" +
        "        break\n" +
        "    else:\n" +
        "        raise ValueError('Could not find Kanban column: ' + column_name)\n" +
        "    Path(path).write_text(''.join(lines), encoding='utf-8')\n" +
        "else:\n" +
        "    raise ValueError('Unknown command: ' + mode)\n"

    function loadSelected() {
        const destination = selectedDestination
        statusText = ""
        pendingNoteSave = false
        saveTimer.stop()
        loadingDestination = Boolean(destination)
        noteEditing = false

        if (!destination) {
            columns = []
            noteText = ""
            loadingDestination = false
            return
        }

        columns = []
        noteText = ""
        loadProcess.running = false
        loadProcess.command = [
            "python3", "-c", backendScript,
            "load", destination.path, destination.kind
        ]
        loadProcess.running = true
    }

    function saveNote() {
        const destination = selectedDestination
        if (!destination || destination.kind !== "note")
            return

        if (saveProcess.running) {
            pendingNoteSave = true
            return
        }

        writeKind = "note"
        writePath = destination.path
        saveProcess.command = [
            "python3", "-c", backendScript,
            "save-note", destination.path, noteText
        ]
        saveProcess.running = true
    }

    function moveCard(sourceColumn, sourceCard, targetColumn) {
        const destination = selectedDestination
        if (!destination || destination.kind !== "kanban" || saveProcess.running)
            return
        if (sourceColumn < 0 || sourceColumn >= columns.length
                || targetColumn < 0 || targetColumn >= columns.length
                || sourceCard < 0 || sourceCard >= columns[sourceColumn].cards.length)
            return

        const sourceName = columns[sourceColumn].name
        const targetName = columns[targetColumn].name
        if (sourceColumn === targetColumn
                && sourceCard === columns[sourceColumn].cards.length - 1)
            return

        statusText = ""
        writeKind = "kanban"
        writePath = destination.path
        saveProcess.command = [
            "python3", "-c", backendScript,
            "move-card", destination.path, sourceName, String(sourceCard), targetName,
            columns[sourceColumn].cards[sourceCard].title
        ]
        saveProcess.running = true
    }

    function editCard(columnIndex, cardIndex) {
        if (saveProcess.running || columnIndex < 0 || columnIndex >= columns.length
                || cardIndex < 0 || cardIndex >= columns[columnIndex].cards.length)
            return

        editingColumn = columnIndex
        editingCard = cardIndex
        cardTitleEditor.text = columns[columnIndex].cards[cardIndex].title
        cardEditor.title = "Edit card"
        cardEditor.open()
    }

    function openNewCard(columnIndex) {
        if (saveProcess.running || columnIndex < 0 || columnIndex >= columns.length)
            return

        editingColumn = columnIndex
        editingCard = -1
        cardTitleEditor.text = ""
        cardEditor.title = "Add card to " + columns[columnIndex].name
        cardEditor.open()
    }

    function saveEditedCard() {
        const destination = selectedDestination
        if (!destination || destination.kind !== "kanban" || saveProcess.running
                || editingColumn < 0 || editingColumn >= columns.length
                || (editingCard >= 0
                    && editingCard >= columns[editingColumn].cards.length))
            return false

        const title = cardTitleEditor.text.trim()
        if (!title.length) {
            statusText = "Card title cannot be empty."
            return false
        }

        writeKind = "kanban"
        writePath = destination.path
        if (editingCard < 0) {
            saveProcess.command = [
                "python3", "-c", backendScript,
                "add-card", destination.path, columns[editingColumn].name, title
            ]
        } else {
            saveProcess.command = [
                "python3", "-c", backendScript,
                "edit-card", destination.path, columns[editingColumn].name,
                String(editingCard), columns[editingColumn].cards[editingCard].title,
                title
            ]
        }
        saveProcess.running = true
        return true
    }

    function openCreateDialog(kind) {
        createKind = kind === "file" ? "note" : kind
        createError = ""
        pendingDestinationPath = ""
        createNameField.text = kind === "rename-column"
            && renamingColumnIndex >= 0
            && renamingColumnIndex < columns.length
                ? columns[renamingColumnIndex].name : ""
        createDialog.title = kind === "rename-column" ? "Rename column group"
            : kind === "column" ? "New column group"
            : kind === "board" ? "New Kanban file" : "New file"
        createDialog.open()
    }

    function createDestination() {
        const name = createNameField.text.trim()
        if (!name.length) {
            createError = createKind === "column" || createKind === "rename-column"
                ? "Enter a column name." : "Enter a name for the new file."
            return false
        }

        if (createProcess.running)
            return false

        createError = ""
        if (createKind === "column") {
            createProcess.command = [
                "python3", "-c", backendScript,
                "add-column", selectedDestination.path, name
            ]
        } else if (createKind === "rename-column") {
            if (renamingColumnIndex < 0
                    || renamingColumnIndex >= columns.length) {
                createError = "The selected column is no longer available."
                return false
            }
            createProcess.command = [
                "python3", "-c", backendScript,
                "rename-column", selectedDestination.path,
                columns[renamingColumnIndex].name, name
            ]
        } else {
            createProcess.command = [
                "python3", "-c", backendScript,
                createKind === "board" ? "create-board" : "create-note", name
            ]
        }
        createProcess.running = true
        return true
    }

    function requestRenameColumn(columnIndex) {
        if (saveProcess.running || !selectedDestination
                || selectedDestination.kind !== "kanban"
                || columnIndex < 0 || columnIndex >= columns.length)
            return

        renamingColumnIndex = columnIndex
        openCreateDialog("rename-column")
    }

    function activateSecondaryAction() {
        if (selectedDestination && selectedDestination.kind === "kanban") {
            openCreateDialog("column")
        } else if (selectedDestination && selectedDestination.kind === "note") {
            noteEditing = !noteEditing
            if (noteEditing)
                noteEditor.forceActiveFocus()
            else if (saveTimer.running) {
                saveTimer.stop()
                saveNote()
            }
        } else {
            openCreateDialog("board")
        }
    }

    function requestDeleteColumn(columnIndex) {
        if (saveProcess.running || columnIndex < 0 || columnIndex >= columns.length)
            return

        deletingColumnIndex = columnIndex
        deleteColumnDialog.open()
    }

    function deleteColumn() {
        const destination = selectedDestination
        if (!destination || destination.kind !== "kanban" || saveProcess.running
                || deletingColumnIndex < 0
                || deletingColumnIndex >= columns.length)
            return

        writeKind = "kanban"
        writePath = destination.path
        statusText = "Deleting column..."
        saveProcess.command = [
            "python3", "-c", backendScript,
            "delete-column", destination.path,
            columns[deletingColumnIndex].name
        ]
        saveProcess.running = true
    }

    Component.onCompleted: {
        discoveryProcess.running = true
    }

    Process {
        id: discoveryProcess

        command: ["python3", "-c", root.backendScript, "discover"]

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    root.destinations = JSON.parse(text)
                    let selectedIndex = -1
                    if (root.pendingDestinationPath.length > 0) {
                        selectedIndex = root.destinations.findIndex(
                            destination => destination.path === root.pendingDestinationPath)
                        root.pendingDestinationPath = ""
                    }
                    root.destinationIndex = selectedIndex >= 0
                        ? selectedIndex : root.destinations.length > 0 ? 0 : -1
                    root.loadSelected()
                    if (root.destinations.length === 0)
                        root.statusText = "No Markdown files found in ~/vault."
                } catch (error) {
                    root.statusText = "Failed to read Markdown destinations."
                    console.error(error)
                }
            }
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.statusText = "Could not scan ~/vault (exit code: " + exitCode + ")."
                console.error("Kanban destination discovery failed:", exitCode, exitStatus)
            }
        }
    }

    Process {
        id: loadProcess

        stdout: StdioCollector {
            onStreamFinished: {
                try {
                    const result = JSON.parse(text)
                    if (root.selectedDestination
                            && root.selectedDestination.kind === "note") {
                        root.noteText = result.text
                    } else {
                        root.columns = result.columns || []
                    }
                    root.loadingDestination = false
                } catch (error) {
                    root.loadingDestination = false
                    root.statusText = "Failed to read the selected Markdown file."
                    console.error(error)
                }
            }
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode !== 0) {
                root.loadingDestination = false
                root.statusText = "Could not open the selected Markdown file (exit code: "
                    + exitCode + ")."
                console.error("Kanban destination load failed:", exitCode, exitStatus)
            }
        }
    }

    Process {
        id: createProcess

        stdout: StdioCollector {
            onStreamFinished: {
                const path = text.trim()
                if (!path.length) {
                    root.createError = "File was created, but its path was not returned."
                    console.error("New Markdown file creation returned an empty path.")
                    return
                }

                root.pendingDestinationPath = path
                root.noteEditing = false
            }
        }

        stderr: StdioCollector {
            onStreamFinished: {
                if (text.trim().length > 0)
                    root.createError = text.trim()
            }
        }

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0 && root.pendingDestinationPath.length > 0) {
                createDialog.close()
                discoveryProcess.running = true
            } else if (exitCode !== 0) {
                root.createError = root.createError.length > 0
                    ? root.createError
                    : "Could not create file (exit code: " + exitCode + ")."
                console.error("Markdown file creation failed:", exitCode, exitStatus)
            }
        }
    }

    Process {
        id: saveProcess

        onExited: (exitCode, exitStatus) => {
            if (exitCode === 0) {
                root.statusText = root.selectedDestination
                    && root.selectedDestination.path === root.writePath
                    && root.writeKind === "note"
                        ? "Saved" : ""
                if (root.selectedDestination
                        && root.selectedDestination.path === root.writePath
                        && root.writeKind === "kanban")
                    root.loadSelected()
            } else {
                root.statusText = "Save failed (exit code: " + exitCode + ")."
                console.error("Kanban Markdown write failed:", exitCode, exitStatus)
            }

            if (root.pendingNoteSave && root.selectedDestination
                    && root.selectedDestination.kind === "note"
                    && root.selectedDestination.path === root.writePath) {
                root.pendingNoteSave = false
                saveTimer.restart()
            } else {
                root.pendingNoteSave = false
            }
        }
    }

    Timer {
        id: saveTimer

        interval: 500
        repeat: false
        onTriggered: root.saveNote()
    }

    Dialog {
        id: cardEditor

        modal: true
        width: 420
        padding: 20
        standardButtons: Dialog.NoButton

        background: Rectangle {
            color: Theme.background
            radius: Theme.radiusLarge
            border.width: 1
            border.color: "#5b5b5b"
        }

        contentItem: ColumnLayout {
            spacing: 16

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Text {
                    Layout.fillWidth: true
                    text: cardEditor.title
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 20
                    font.bold: true
                    elide: Text.ElideRight
                }

                Text {
                    Layout.fillWidth: true
                    text: root.editingCard < 0
                        ? "Create a task in this column."
                        : "Update the task title."
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSmall
                }
            }

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    text: "CARD TITLE"
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSmall
                    font.bold: true
                }

                TextField {
                    id: cardTitleEditor

                    Layout.fillWidth: true
                    Layout.preferredHeight: 46
                    placeholderText: "What needs to be done?"
                    color: Theme.textPrimary
                    placeholderTextColor: "#858585"
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontNormal
                    selectByMouse: true
                    leftPadding: 12
                    rightPadding: 12
                    background: Rectangle {
                        color: "#292929"
                        radius: Theme.radiusMedium
                        border.width: cardTitleEditor.activeFocus ? 1 : 0
                        border.color: "#8b8b8b"
                    }
                    Keys.onReturnPressed: {
                        if (root.saveEditedCard())
                            cardEditor.close()
                    }
                    Keys.onEnterPressed: {
                        if (root.saveEditedCard())
                            cardEditor.close()
                    }
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMedium

                Item {
                    Layout.fillWidth: true
                }

                Button {
                    id: cancelButton

                    text: "Cancel"
                    implicitWidth: 96
                    implicitHeight: 40
                    onClicked: cardEditor.close()

                    contentItem: Text {
                        text: cancelButton.text
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontNormal
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    background: Rectangle {
                        radius: Theme.radiusMedium
                        color: cancelButton.down ? "#4c4c4c"
                            : cancelButton.hovered ? "#505050" : Theme.backgroundSecondary
                        border.width: 1
                        border.color: "#606060"
                    }
                }

                Button {
                    id: saveButton

                    text: "Save"
                    enabled: !saveProcess.running
                    implicitWidth: 96
                    implicitHeight: 40
                    onClicked: {
                        if (root.saveEditedCard())
                            cardEditor.close()
                    }

                    contentItem: Text {
                        text: saveButton.text
                        color: "#ffffff"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontNormal
                        font.bold: true
                        horizontalAlignment: Text.AlignHCenter
                        verticalAlignment: Text.AlignVCenter
                    }

                    background: Rectangle {
                        radius: Theme.radiusMedium
                        color: !saveButton.enabled ? "#555555"
                            : saveButton.down ? "#666666"
                            : saveButton.hovered ? "#777777" : "#626262"
                    }
                }
            }
        }

        onOpened: {
            cardTitleEditor.forceActiveFocus()
            cardTitleEditor.selectAll()
        }
    }

    Dialog {
        id: createDialog

        modal: true
        width: 420
        padding: 20
        standardButtons: Dialog.NoButton

        background: Rectangle {
            color: Theme.background
            radius: Theme.radiusLarge
            border.width: 1
            border.color: "#5b5b5b"
        }

        contentItem: ColumnLayout {
            spacing: 16

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 4

                Text {
                    Layout.fillWidth: true
                    text: createDialog.title
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 20
                    font.bold: true
                }

                Text {
                    Layout.fillWidth: true
                    text: root.createKind === "rename-column"
                        ? "Update this column heading in the selected Kanban file."
                        : root.createKind === "column"
                        ? "Add a new column group to the selected Kanban file."
                        : root.createKind === "board"
                            ? "A new board will be added to ~/vault/Kanban."
                            : "A new Markdown file will be added to ~/vault."
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSmall
                    wrapMode: Text.Wrap
                }
            }

            ComboBox {
                Layout.fillWidth: true
                visible: root.createKind !== "column"
                    && root.createKind !== "rename-column"
                model: ["Markdown file", "Kanban file"]
                currentIndex: root.createKind === "board" ? 1 : 0
                onActivated: index => {
                    root.createKind = index === 1 ? "board" : "note"
                    root.createError = ""
                    createDialog.title = root.createKind === "board"
                        ? "New Kanban file" : "New file"
                }
            }

            TextField {
                id: createNameField

                Layout.fillWidth: true
                Layout.preferredHeight: 46
                placeholderText: root.createKind === "rename-column"
                    || root.createKind === "column"
                    ? "Column name"
                    : root.createKind === "board" ? "Kanban file name" : "Markdown file name"
                color: Theme.textPrimary
                placeholderTextColor: "#858585"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontNormal
                selectByMouse: true
                leftPadding: 12
                rightPadding: 12
                background: Rectangle {
                    color: "#292929"
                    radius: Theme.radiusMedium
                    border.width: createNameField.activeFocus ? 1 : 0
                    border.color: "#8b8b8b"
                }
                Keys.onReturnPressed: {
                    if (root.createDestination())
                        createDialog.close()
                }
                Keys.onEnterPressed: {
                    if (root.createDestination())
                        createDialog.close()
                }
            }

            Text {
                Layout.fillWidth: true
                visible: root.createError.length > 0
                text: root.createError
                color: "#ff7777"
                font.family: Theme.fontFamily
                font.pixelSize: Theme.fontSmall
                wrapMode: Text.Wrap
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMedium

                Item {
                    Layout.fillWidth: true
                }

                Button {
                    text: "Cancel"
                    onClicked: createDialog.close()
                }

                Button {
                    text: createProcess.running ? "Creating..." : "Create"
                    enabled: !createProcess.running
                    onClicked: {
                        if (root.createDestination())
                            createDialog.close()
                    }
                }
            }
        }

        onOpened: createNameField.forceActiveFocus()
    }

    Dialog {
        id: deleteColumnDialog

        modal: true
        width: 420
        padding: 20
        standardButtons: Dialog.NoButton

        background: Rectangle {
            color: Theme.background
            radius: Theme.radiusLarge
            border.width: 1
            border.color: "#5b5b5b"
        }

        contentItem: ColumnLayout {
            spacing: 16

            ColumnLayout {
                Layout.fillWidth: true
                spacing: 6

                Text {
                    Layout.fillWidth: true
                    text: "Delete column group?"
                    color: Theme.textPrimary
                    font.family: Theme.fontFamily
                    font.pixelSize: 20
                    font.bold: true
                }

                Text {
                    Layout.fillWidth: true
                    text: "Delete \"" + (root.deletingColumnIndex >= 0
                        && root.deletingColumnIndex < root.columns.length
                            ? root.columns[root.deletingColumnIndex].name : "")
                        + "\" and all of its cards from this Markdown file?"
                    color: Theme.textSecondary
                    font.family: Theme.fontFamily
                    font.pixelSize: Theme.fontSmall
                    wrapMode: Text.Wrap
                }
            }

            RowLayout {
                Layout.fillWidth: true
                spacing: Theme.spacingMedium

                Item {
                    Layout.fillWidth: true
                }

                Button {
                    text: "Cancel"
                    onClicked: deleteColumnDialog.close()
                }

                Button {
                    text: saveProcess.running ? "Deleting..." : "Delete column"
                    enabled: !saveProcess.running
                    onClicked: {
                        deleteColumnDialog.close()
                        root.deleteColumn()
                    }
                }
            }
        }
    }

    ColumnLayout {
        anchors.fill: parent
        spacing: Theme.spacingMedium

        ComboBox {
            id: destinationSelector

            Layout.fillWidth: true
            model: root.destinations
            textRole: "label"
            currentIndex: root.destinationIndex
            enabled: root.destinations.length > 0
                && !loadProcess.running && !saveProcess.running && !createProcess.running
            onActivated: index => {
                if (root.selectedDestination
                        && root.selectedDestination.kind === "note"
                        && saveTimer.running) {
                    saveTimer.stop()
                    root.saveNote()
                }
                root.destinationIndex = index
                root.loadSelected()
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacingMedium

            Button {
                Layout.fillWidth: true
                text: "New file"
                enabled: !createProcess.running && !loadProcess.running
                    && !saveProcess.running
                onClicked: root.openCreateDialog("file")
            }

            Button {
                Layout.fillWidth: true
                text: root.selectedDestination
                    && root.selectedDestination.kind === "note"
                    ? (root.noteEditing ? "Preview" : "Edit")
                    : root.selectedDestination
                        && root.selectedDestination.kind === "kanban"
                            ? "New column" : "New board"
                enabled: !createProcess.running && !loadProcess.running
                    && !saveProcess.running
                    && (!root.selectedDestination
                        || root.selectedDestination.kind === "kanban"
                        || root.selectedDestination.kind === "note")
                onClicked: root.activateSecondaryAction()
            }
        }

        Item {
            Layout.fillWidth: true
            Layout.fillHeight: true

            ColumnLayout {
                anchors.fill: parent
                visible: root.selectedDestination
                    && root.selectedDestination.kind === "note"
                enabled: !root.loadingDestination && !saveProcess.running

                RowLayout {
                    Layout.fillWidth: true

                    Text {
                        Layout.fillWidth: true
                        text: root.statusText
                        visible: root.statusText.length > 0
                        color: root.statusText.startsWith("Save failed")
                            || root.statusText.startsWith("Failed")
                            || root.statusText.startsWith("Could")
                            ? "#ff7777" : Theme.textSecondary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontSmall
                        elide: Text.ElideRight
                    }
                }

                ScrollView {
                    id: notePreview

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: !root.noteEditing
                    clip: true
                    background: Rectangle {
                        color: Theme.backgroundSecondary
                        radius: Theme.radiusMedium
                    }

                    Text {
                        id: notePreviewText

                        width: notePreview.availableWidth
                        text: root.noteText
                        textFormat: Text.MarkdownText
                        color: Theme.textPrimary
                        linkColor: "#b8c8ff"
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontNormal
                        wrapMode: Text.Wrap
                        MouseArea {
                            anchors.fill: parent
                            acceptedButtons: Qt.LeftButton
                            hoverEnabled: true
                            cursorShape: hoveredLink.length > 0
                                ? Qt.PointingHandCursor : Qt.IBeamCursor
                            property string hoveredLink: ""

                            onPositionChanged: mouse => {
                                hoveredLink = notePreviewText.linkAt(mouse.x, mouse.y)
                            }
                            onExited: hoveredLink = ""
                            onClicked: mouse => {
                                if (mouse.modifiers & Qt.ControlModifier) {
                                    const link = notePreviewText.linkAt(mouse.x, mouse.y)
                                    if (link.length > 0)
                                        Qt.openUrlExternally(link)
                                }
                            }
                        }
                    }
                }

                ScrollView {
                    id: noteEditorScroll

                    Layout.fillWidth: true
                    Layout.fillHeight: true
                    visible: root.noteEditing
                    clip: true
                    background: Rectangle {
                        color: Theme.backgroundSecondary
                        radius: Theme.radiusMedium
                    }

                    TextArea {
                        id: noteEditor

                        width: noteEditorScroll.availableWidth
                        height: Math.max(noteEditorScroll.availableHeight,
                            contentHeight + topPadding + bottomPadding)
                        text: root.noteText
                        placeholderText: "Write your Markdown note..."
                        placeholderTextColor: Theme.textSecondary
                        color: Theme.textPrimary
                        font.family: Theme.fontFamily
                        font.pixelSize: Theme.fontNormal
                        wrapMode: TextEdit.Wrap
                        selectByMouse: true
                        padding: Theme.spacingMedium
                        background: null
                        onTextChanged: {
                            if (!root.loadingDestination
                                    && root.selectedDestination
                                    && root.selectedDestination.kind === "note") {
                                if (root.noteText !== text)
                                    root.noteText = text
                                root.statusText = "Unsaved changes"
                                saveTimer.restart()
                            }
                        }
                    }
                }
            }

            Connections {
                target: root

                function onNoteTextChanged() {
                    if (noteEditor.text !== root.noteText)
                        noteEditor.text = root.noteText
                }
            }

            Flickable {
                id: boardFlick

                anchors.fill: parent
                visible: root.selectedDestination
                    && root.selectedDestination.kind === "kanban"
                clip: true
                contentWidth: Math.max(width, root.columns.length * 220
                    + Math.max(0, root.columns.length - 1) * Theme.spacingMedium)
                contentHeight: height
                boundsBehavior: Flickable.StopAtBounds

                ScrollBar.horizontal: ScrollBar {
                    policy: ScrollBar.AsNeeded
                }

                Row {
                    id: boardColumns

                    width: boardFlick.contentWidth
                    height: boardFlick.height
                    spacing: Theme.spacingMedium

                    Repeater {
                        model: root.columns

                        delegate: Rectangle {
                            id: column

                            required property int index
                            required property var modelData

                            width: Math.max(220,
                                (boardFlick.width
                                    - Math.max(0, root.columns.length - 1)
                                        * Theme.spacingMedium)
                                / Math.max(1, root.columns.length))
                            height: boardColumns.height
                            radius: Theme.radiusMedium
                            color: Theme.backgroundSecondary

                            DropArea {
                                anchors.fill: parent
                                keys: ["kanban-card"]
                                onDropped: drop => {
                                    const source = drop.source
                                    if (source)
                                        root.moveCard(source.columnIndex,
                                                      source.cardIndex, column.index)
                                }
                            }

                            ColumnLayout {
                                anchors.fill: parent
                                anchors.margins: Theme.spacingMedium
                                spacing: Theme.spacingMedium

                                RowLayout {
                                    Layout.fillWidth: true

                                    Text {
                                        Layout.fillWidth: true
                                        text: column.modelData.name
                                        color: Theme.textPrimary
                                        font.family: Theme.fontFamily
                                        font.pixelSize: Theme.fontLarge
                                        font.bold: true
                                        elide: Text.ElideRight

                                        MouseArea {
                                            anchors.fill: parent
                                            cursorShape: Qt.PointingHandCursor
                                            onClicked: root.requestRenameColumn(column.index)
                                        }
                                    }

                                    Button {
                                        text: "Delete"
                                        enabled: !saveProcess.running
                                        onClicked: root.requestDeleteColumn(column.index)
                                    }
                                }

                                Rectangle {
                                    Layout.fillWidth: true
                                    height: 1
                                    color: Theme.background
                                }

                                ListView {
                                    id: cardList

                                    Layout.fillWidth: true
                                    Layout.fillHeight: true
                                    clip: true
                                    spacing: Theme.spacingSmall
                                    model: column.modelData.cards

                                    delegate: Rectangle {
                                        id: card

                                        required property int index
                                        required property var modelData

                                        property int columnIndex: column.index
                                        property int cardIndex: index

                                        width: cardList.width
                                        height: cardText.implicitHeight + 20
                                        radius: Theme.radiusSmall
                                        color: Theme.background
                                        Drag.keys: ["kanban-card"]
                                        Drag.source: card
                                        Drag.active: dragHandler.active

                                        DropArea {
                                            anchors.fill: parent
                                            keys: ["kanban-card"]
                                            onDropped: drop => {
                                                const source = drop.source
                                                if (source)
                                                    root.moveCard(source.columnIndex,
                                                                  source.cardIndex,
                                                                  card.columnIndex)
                                            }
                                        }

                                        Text {
                                            id: cardText

                                            anchors {
                                                left: parent.left
                                                right: parent.right
                                                verticalCenter: parent.verticalCenter
                                                leftMargin: 10
                                                rightMargin: 10
                                            }
                                            text: card.modelData.title
                                            textFormat: Text.MarkdownText
                                            color: card.modelData.checked
                                                ? Theme.textSecondary : Theme.textPrimary
                                            font.family: Theme.fontFamily
                                            font.pixelSize: Theme.fontNormal
                                            linkColor: "#b8c8ff"
                                            wrapMode: Text.Wrap
                                        }

                                        MouseArea {
                                            id: cardClickArea

                                            anchors.fill: parent
                                            acceptedButtons: Qt.LeftButton
                                            hoverEnabled: true
                                            cursorShape: hoveredLink.length > 0
                                                ? Qt.PointingHandCursor
                                                : Qt.ArrowCursor
                                            property string hoveredLink: ""

                                            onPositionChanged: mouse => {
                                                const point = cardText.mapFromItem(
                                                    card, mouse.x, mouse.y)
                                                hoveredLink = cardText.linkAt(
                                                    point.x, point.y)
                                            }
                                            onExited: hoveredLink = ""
                                            onClicked: mouse => {
                                                const point = cardText.mapFromItem(
                                                    card, mouse.x, mouse.y)
                                                const link = cardText.linkAt(
                                                    point.x, point.y)
                                                if (link.length > 0
                                                        && (mouse.modifiers
                                                            & Qt.ControlModifier))
                                                    Qt.openUrlExternally(link)
                                                else
                                                    root.editCard(card.columnIndex,
                                                                  card.cardIndex)
                                            }
                                        }

                                        DragHandler {
                                            id: dragHandler
                                            target: null
                                            grabPermissions: PointerHandler.CanTakeOverFromItems
                                                | PointerHandler.CanTakeOverFromHandlersOfSameType
                                        }
                                    }
                                }

                                Button {
                                    Layout.fillWidth: true
                                    text: "+ Add card"
                                    enabled: !saveProcess.running
                                    onClicked: root.openNewCard(column.index)
                                }
                            }
                        }
                    }
                }
            }
        }

        Text {
            Layout.fillWidth: true
            visible: root.statusText.length > 0
                && !(root.selectedDestination
                    && root.selectedDestination.kind === "note")
            text: root.statusText
            color: root.statusText.startsWith("Could")
                || root.statusText.startsWith("Failed")
                || root.statusText.startsWith("Save failed")
                ? "#ff7777" : Theme.textSecondary
            font.family: Theme.fontFamily
            font.pixelSize: Theme.fontSmall
            elide: Text.ElideRight
        }
    }
}
