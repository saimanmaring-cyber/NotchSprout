import AppKit
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Models

struct QuickNoteFolder: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var parentID: UUID?
    var isExpanded: Bool
    var createdAt: Date

    init(id: UUID = UUID(), name: String, parentID: UUID? = nil, isExpanded: Bool = true, createdAt: Date = Date()) {
        self.id = id
        self.name = name
        self.parentID = parentID
        self.isExpanded = isExpanded
        self.createdAt = createdAt
    }
}

struct QuickNoteEntry: Identifiable, Codable, Equatable {
    let id: UUID
    var folderID: UUID
    var title: String
    var updatedAt: Date

    init(id: UUID = UUID(), folderID: UUID, title: String = "Untitled Note", updatedAt: Date = Date()) {
        self.id = id
        self.folderID = folderID
        self.title = title
        self.updatedAt = updatedAt
    }
}

struct QuickNoteAttachedFile: Identifiable, Codable, Equatable {
    let id: UUID
    var folderID: UUID
    var filename: String
    var storedName: String
    var addedAt: Date

    init(id: UUID = UUID(), folderID: UUID, filename: String, storedName: String, addedAt: Date = Date()) {
        self.id = id
        self.folderID = folderID
        self.filename = filename
        self.storedName = storedName
        self.addedAt = addedAt
    }
}

private struct QuickNotesIndexSnapshot: Codable {
    var folders: [QuickNoteFolder]
    var notes: [QuickNoteEntry]
    var files: [QuickNoteAttachedFile]
    var selectedNoteID: UUID?
}

// MARK: - Persistent Store

@MainActor
@Observable
final class QuickNotesStore {
    var folders: [QuickNoteFolder] = []
    var notes: [QuickNoteEntry] = []
    var attachedFiles: [QuickNoteAttachedFile] = []

    var selectedNoteID: UUID? = nil
    var selectedFolderID: UUID? = nil
    var isCreatingFolder: Bool = false
    var newFolderParentID: UUID? = nil
    var newFolderDraftName: String = ""
    var dropTargetFolderID: UUID? = nil
    var editorReloadToken: Int = 0
    var hasUnsavedChanges: Bool = false
    var noteSavedLandingPulse: Double = 0.0
    @ObservationIgnored private var landingPulseTask: Task<Void, Never>? = nil

    // Weak reference to active rich NSTextView for toolbar commands & image insertion
    @ObservationIgnored weak var activeTextView: NSTextView?

    private var rootDirectory: URL {
        let base = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = base.appendingPathComponent("NotchSprout/QuickNotes", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private var filesDirectory: URL {
        let dir = rootDirectory.appendingPathComponent("Files", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    private var indexURL: URL {
        rootDirectory.appendingPathComponent("index.json")
    }

    init() {
        loadFromDisk()
        if folders.isEmpty {
            let general = QuickNoteFolder(name: "General")
            let study = QuickNoteFolder(name: "Study")
            folders = [general, study]
            let welcome = QuickNoteEntry(folderID: general.id, title: "Quick Notes")
            notes = [welcome]
            selectedFolderID = general.id
            selectedNoteID = welcome.id
            saveIndex()
        }
        if selectedNoteID == nil {
            selectedNoteID = notes.first?.id
        }
        if selectedFolderID == nil {
            selectedFolderID = folders.first?.id
        }
    }

    var activeNote: QuickNoteEntry? {
        guard let id = selectedNoteID else { return nil }
        return notes.first(where: { $0.id == id })
    }

    func childFolders(of parentID: UUID?) -> [QuickNoteFolder] {
        folders
            .filter { $0.parentID == parentID }
            .sorted { $0.createdAt < $1.createdAt }
    }

    func notes(in folderID: UUID) -> [QuickNoteEntry] {
        notes
            .filter { $0.folderID == folderID }
            .sorted { $0.updatedAt > $1.updatedAt }
    }

    func files(in folderID: UUID) -> [QuickNoteAttachedFile] {
        attachedFiles
            .filter { $0.folderID == folderID }
            .sorted { $0.addedAt > $1.addedAt }
    }

    func rtfdURL(for noteID: UUID) -> URL {
        rootDirectory.appendingPathComponent("\(noteID.uuidString).rtfd")
    }

    func storedFileURL(for file: QuickNoteAttachedFile) -> URL {
        filesDirectory.appendingPathComponent(file.storedName)
    }

    // MARK: - Folder Operations

    func beginCreatingFolder(parentID: UUID?) {
        newFolderParentID = parentID
        newFolderDraftName = ""
        isCreatingFolder = true
        if let parentID, let idx = folders.firstIndex(where: { $0.id == parentID }) {
            folders[idx].isExpanded = true
        }
    }

    func commitNewFolder() {
        let trimmed = newFolderDraftName.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            isCreatingFolder = false
            return
        }
        let folder = QuickNoteFolder(name: trimmed, parentID: newFolderParentID)
        folders.append(folder)
        selectedFolderID = folder.id
        isCreatingFolder = false
        newFolderDraftName = ""
        newFolderParentID = nil
        saveIndex()
    }

    func toggleFolderExpanded(_ folderID: UUID) {
        if let idx = folders.firstIndex(where: { $0.id == folderID }) {
            folders[idx].isExpanded.toggle()
            saveIndex()
        }
    }

    func deleteFolder(_ folderID: UUID) {
        // Recursively collect folder + all nested subfolders
        var toDelete: Set<UUID> = [folderID]
        var added = true
        while added {
            added = false
            for f in folders where !toDelete.contains(f.id) {
                if let p = f.parentID, toDelete.contains(p) {
                    toDelete.insert(f.id)
                    added = true
                }
            }
        }
        for n in notes where toDelete.contains(n.folderID) {
            try? FileManager.default.removeItem(at: rtfdURL(for: n.id))
        }
        for f in attachedFiles where toDelete.contains(f.folderID) {
            try? FileManager.default.removeItem(at: storedFileURL(for: f))
        }
        notes.removeAll { toDelete.contains($0.folderID) }
        attachedFiles.removeAll { toDelete.contains($0.folderID) }
        folders.removeAll { toDelete.contains($0.id) }

        if folders.isEmpty {
            let general = QuickNoteFolder(name: "General")
            folders.append(general)
        }
        if let sel = selectedNoteID, !notes.contains(where: { $0.id == sel }) {
            selectedNoteID = notes.first?.id
        }
        if let selF = selectedFolderID, !folders.contains(where: { $0.id == selF }) {
            selectedFolderID = folders.first?.id
        }
        saveIndex()
    }

    /// Moves a folder underneath another folder (prevents circular nesting).
    func moveFolder(_ folderID: UUID, under targetParentID: UUID?) {
        guard folderID != targetParentID else { return }
        if let targetParentID, isDescendant(targetParentID, of: folderID) { return }
        if let idx = folders.firstIndex(where: { $0.id == folderID }) {
            folders[idx].parentID = targetParentID
            if let targetParentID, let pIdx = folders.firstIndex(where: { $0.id == targetParentID }) {
                folders[pIdx].isExpanded = true
            }
            saveIndex()
        }
    }

    private func isDescendant(_ candidateID: UUID, of ancestorID: UUID) -> Bool {
        var current: UUID? = candidateID
        while let id = current {
            if id == ancestorID { return true }
            current = folders.first(where: { $0.id == id })?.parentID
        }
        return false
    }

    // MARK: - Note Operations

    func createNote(in folderID: UUID? = nil) {
        let targetFolder = folderID ?? selectedFolderID ?? folders.first?.id
        guard let targetFolder else { return }
        if let idx = folders.firstIndex(where: { $0.id == targetFolder }) {
            folders[idx].isExpanded = true
        }
        let note = QuickNoteEntry(folderID: targetFolder, title: "New Note")
        notes.insert(note, at: 0)
        selectedFolderID = targetFolder
        selectedNoteID = note.id
        hasUnsavedChanges = false
        editorReloadToken += 1
        saveIndex()
    }

    func selectNote(_ note: QuickNoteEntry) {
        selectedNoteID = note.id
        selectedFolderID = note.folderID
        hasUnsavedChanges = false
        editorReloadToken += 1
        saveIndex()
    }

    func updateActiveNoteTitle(_ newTitle: String) {
        guard let id = selectedNoteID, let idx = notes.firstIndex(where: { $0.id == id }) else { return }
        guard notes[idx].title != newTitle else { return }
        notes[idx].title = newTitle
        notes[idx].updatedAt = Date()
        hasUnsavedChanges = true
        saveIndex()
    }

    func commitSaveActiveNote() {
        guard hasUnsavedChanges, selectedNoteID != nil else { return }
        persistFromActiveEditor()
        saveIndex()
        hasUnsavedChanges = false
        triggerNoteSavedLandingPulse()
    }

    private func triggerNoteSavedLandingPulse() {
        landingPulseTask?.cancel()
        noteSavedLandingPulse = 1.0
        landingPulseTask = Task { @MainActor [weak self] in
            let steps = 20
            for i in 1...steps {
                try? await Task.sleep(nanoseconds: 22_000_000)
                if Task.isCancelled { return }
                let t = Double(i) / Double(steps)
                self?.noteSavedLandingPulse = pow(1.0 - t, 2.0)
            }
            if !Task.isCancelled {
                self?.noteSavedLandingPulse = 0.0
                self?.landingPulseTask = nil
            }
        }
    }

    func moveNote(_ noteID: UUID, toFolderID targetFolderID: UUID) {
        if let idx = notes.firstIndex(where: { $0.id == noteID }) {
            notes[idx].folderID = targetFolderID
            notes[idx].updatedAt = Date()
            if let fIdx = folders.firstIndex(where: { $0.id == targetFolderID }) {
                folders[fIdx].isExpanded = true
            }
            saveIndex()
        }
    }

    func moveAttachedFile(_ fileID: UUID, toFolderID targetFolderID: UUID) {
        if let idx = attachedFiles.firstIndex(where: { $0.id == fileID }) {
            attachedFiles[idx].folderID = targetFolderID
            if let fIdx = folders.firstIndex(where: { $0.id == targetFolderID }) {
                folders[fIdx].isExpanded = true
            }
            saveIndex()
        }
    }

    func deleteNote(_ noteID: UUID) {
        try? FileManager.default.removeItem(at: rtfdURL(for: noteID))
        notes.removeAll { $0.id == noteID }
        if selectedNoteID == noteID {
            selectedNoteID = notes.first?.id
            hasUnsavedChanges = false
            editorReloadToken += 1
        }
        saveIndex()
    }

    func deleteAttachedFile(_ file: QuickNoteAttachedFile) {
        try? FileManager.default.removeItem(at: storedFileURL(for: file))
        attachedFiles.removeAll { $0.id == file.id }
        saveIndex()
    }

    // MARK: - Drag & Drop into Folders (supports internal notes, subfolders, files & external files/images!)

    func handleDropIntoFolder(_ folderID: UUID, providers: [NSItemProvider]) -> Bool {
        var handled = false
        for provider in providers {
            // 1. Internal drag (note:<uuid>, folder:<uuid>, file:<uuid>)
            if provider.hasItemConformingToTypeIdentifier(UTType.utf8PlainText.identifier) &&
               !provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                handled = true
                provider.loadItem(forTypeIdentifier: UTType.utf8PlainText.identifier, options: nil) { [weak self] item, _ in
                    let raw = (item as? String) ?? (item as? Data).flatMap { String(data: $0, encoding: .utf8) }
                    guard let raw else { return }
                    Task { @MainActor [weak self] in
                        guard let self else { return }
                        if raw.hasPrefix("qn-note:"), let id = UUID(uuidString: String(raw.dropFirst(8))) {
                            self.moveNote(id, toFolderID: folderID)
                        } else if raw.hasPrefix("qn-folder:"), let id = UUID(uuidString: String(raw.dropFirst(10))) {
                            self.moveFolder(id, under: folderID)
                        } else if raw.hasPrefix("qn-file:"), let id = UUID(uuidString: String(raw.dropFirst(8))) {
                            self.moveAttachedFile(id, toFolderID: folderID)
                        }
                    }
                }
            } else if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                // 2. External file or image dropped directly onto a folder!
                handled = true
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) { [weak self] item, _ in
                    let url: URL?
                    if let data = item as? Data {
                        url = URL(dataRepresentation: data, relativeTo: nil)
                    } else if let u = item as? URL {
                        url = u
                    } else {
                        url = nil
                    }
                    guard let sourceURL = url else { return }
                    Task { @MainActor [weak self] in
                        self?.attachExternalFile(sourceURL, toFolderID: folderID)
                    }
                }
            }
        }
        return handled
    }

    func attachExternalFile(_ sourceURL: URL, toFolderID folderID: UUID) {
        let filename = sourceURL.lastPathComponent
        let storedName = "\(UUID().uuidString.prefix(8))_\(filename)"
        let dest = filesDirectory.appendingPathComponent(storedName)
        do {
            try FileManager.default.copyItem(at: sourceURL, to: dest)
            let item = QuickNoteAttachedFile(folderID: folderID, filename: filename, storedName: storedName)
            attachedFiles.insert(item, at: 0)
            if let idx = folders.firstIndex(where: { $0.id == folderID }) {
                folders[idx].isExpanded = true
            }
            saveIndex()
        } catch {}
    }

    // MARK: - Rich Text Persistence & Formatting Commands

    func loadAttributedString(for noteID: UUID) -> NSAttributedString {
        let url = rtfdURL(for: noteID)
        if FileManager.default.fileExists(atPath: url.path),
           let loaded = try? NSAttributedString(
               url: url,
               options: [.documentType: NSAttributedString.DocumentType.rtfd],
               documentAttributes: nil
           ) {
            return loaded
        }
        return NSAttributedString(string: "", attributes: Self.defaultTypingAttributes)
    }

    func saveAttributedString(_ attr: NSAttributedString, for noteID: UUID) {
        let url = rtfdURL(for: noteID)
        do {
            let wrapper = try attr.fileWrapper(
                from: NSRange(location: 0, length: attr.length),
                documentAttributes: [.documentType: NSAttributedString.DocumentType.rtfd]
            )
            try wrapper.write(to: url, options: .atomic, originalContentsURL: nil)
            if let idx = notes.firstIndex(where: { $0.id == noteID }) {
                notes[idx].updatedAt = Date()
            }
        } catch {}
    }

    static var defaultTypingAttributes: [NSAttributedString.Key: Any] {
        [
            .font: NSFont.systemFont(ofSize: 12, weight: .regular),
            .foregroundColor: NSColor.white.withAlphaComponent(0.92)
        ]
    }

    func toggleBold() {
        applyFontTrait(.boldFontMask)
    }

    func toggleItalic() {
        applyFontTrait(.italicFontMask)
    }

    func toggleUnderline() {
        guard let tv = activeTextView, let storage = tv.textStorage else { return }
        let range = tv.selectedRange()
        if range.length > 0 {
            let existing = storage.attribute(.underlineStyle, at: range.location, effectiveRange: nil) as? Int ?? 0
            let next = existing == 0 ? NSUnderlineStyle.single.rawValue : 0
            storage.addAttribute(.underlineStyle, value: next, range: range)
            hasUnsavedChanges = true
            persistFromActiveEditor()
        } else {
            var attrs = tv.typingAttributes
            let existing = attrs[.underlineStyle] as? Int ?? 0
            attrs[.underlineStyle] = existing == 0 ? NSUnderlineStyle.single.rawValue : 0
            tv.typingAttributes = attrs
        }
    }

    func toggleHeading() {
        guard let tv = activeTextView, let storage = tv.textStorage else { return }
        let range = tv.selectedRange()
        let currentFont = (range.length > 0
            ? storage.attribute(.font, at: range.location, effectiveRange: nil) as? NSFont
            : tv.typingAttributes[.font] as? NSFont) ?? NSFont.systemFont(ofSize: 12)
        let isHeading = currentFont.pointSize >= 15
        let newFont = isHeading
            ? NSFont.systemFont(ofSize: 12, weight: .regular)
            : NSFont.systemFont(ofSize: 16, weight: .bold)

        if range.length > 0 {
            storage.addAttribute(.font, value: newFont, range: range)
            hasUnsavedChanges = true
            persistFromActiveEditor()
        } else {
            var attrs = tv.typingAttributes
            attrs[.font] = newFont
            tv.typingAttributes = attrs
        }
    }

    func insertBullet() {
        guard let tv = activeTextView else { return }
        let prefix = tv.string.isEmpty || tv.string.hasSuffix("\n") ? "• " : "\n• "
        tv.insertText(prefix, replacementRange: tv.selectedRange())
        hasUnsavedChanges = true
        persistFromActiveEditor()
    }

    func pickAndInsertImage() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image, .png, .jpeg, .tiff, .heic]
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.level = .floating
        if panel.runModal() == .OK, let url = panel.url {
            insertImageIntoActiveNote(url: url)
        }
    }

    func insertImageIntoActiveNote(url: URL) {
        if selectedNoteID == nil {
            createNote()
        }
        guard let img = NSImage(contentsOf: url) else { return }
        insertNSImageIntoActiveNote(img)
    }

    func insertTextIntoActiveNote(_ text: String) {
        if selectedNoteID == nil {
            createNote()
        }
        guard let noteID = selectedNoteID else { return }
        hasUnsavedChanges = true
        if let tv = activeTextView {
            let prefix = tv.string.isEmpty || tv.string.hasSuffix("\n") ? "" : "\n"
            tv.insertText(prefix + text, replacementRange: tv.selectedRange())
            persistFromActiveEditor()
        } else {
            let current = NSMutableAttributedString(attributedString: loadAttributedString(for: noteID))
            let prefix = current.length == 0 ? "" : "\n"
            current.append(NSAttributedString(string: prefix + text, attributes: Self.defaultTypingAttributes))
            saveAttributedString(current, for: noteID)
            editorReloadToken += 1
        }
    }

    func insertNSImageIntoActiveNote(_ image: NSImage) {
        guard let noteID = selectedNoteID else { return }
        // Scale down wide screenshots gracefully so they fit cleanly inside the notch note editor
        let maxW: CGFloat = 260
        let origSize = image.size
        let scaledSize: NSSize
        if origSize.width > maxW && origSize.width > 0 {
            let ratio = maxW / origSize.width
            scaledSize = NSSize(width: maxW, height: origSize.height * ratio)
        } else {
            scaledSize = origSize
        }

        let resized = NSImage(size: scaledSize)
        resized.lockFocus()
        image.draw(in: NSRect(origin: .zero, size: scaledSize), from: .zero, operation: .copy, fraction: 1.0)
        resized.unlockFocus()

        let attachment = NSTextAttachment()
        if let tiff = resized.tiffRepresentation,
           let rep = NSBitmapImageRep(data: tiff),
           let png = rep.representation(using: .png, properties: [:]) {
            let wrapper = FileWrapper(regularFileWithContents: png)
            wrapper.preferredFilename = "image_\(UUID().uuidString.prefix(6)).png"
            attachment.fileWrapper = wrapper
        }
        attachment.image = resized

        let imgAttr = NSMutableAttributedString(attachment: attachment)
        imgAttr.append(NSAttributedString(string: "\n", attributes: Self.defaultTypingAttributes))

        hasUnsavedChanges = true
        if let tv = activeTextView, let storage = tv.textStorage {
            let loc = tv.selectedRange().location
            storage.insert(imgAttr, at: min(loc, storage.length))
            tv.setSelectedRange(NSRange(location: min(loc + imgAttr.length, storage.length), length: 0))
            persistFromActiveEditor()
        } else {
            let current = NSMutableAttributedString(attributedString: loadAttributedString(for: noteID))
            if current.length > 0 {
                current.append(NSAttributedString(string: "\n", attributes: Self.defaultTypingAttributes))
            }
            current.append(imgAttr)
            saveAttributedString(current, for: noteID)
            editorReloadToken += 1
        }
    }

    private func applyFontTrait(_ trait: NSFontTraitMask) {
        guard let tv = activeTextView, let storage = tv.textStorage else { return }
        let fm = NSFontManager.shared
        let range = tv.selectedRange()
        if range.length > 0 {
            storage.enumerateAttribute(.font, in: range, options: []) { val, subRange, _ in
                let font = (val as? NSFont) ?? NSFont.systemFont(ofSize: 12)
                let hasTrait = fm.traits(of: font).contains(trait)
                let updated = hasTrait ? fm.convert(font, toNotHaveTrait: trait) : fm.convert(font, toHaveTrait: trait)
                storage.addAttribute(.font, value: updated, range: subRange)
            }
            hasUnsavedChanges = true
            persistFromActiveEditor()
        } else {
            var attrs = tv.typingAttributes
            let font = (attrs[.font] as? NSFont) ?? NSFont.systemFont(ofSize: 12)
            let hasTrait = fm.traits(of: font).contains(trait)
            attrs[.font] = hasTrait ? fm.convert(font, toNotHaveTrait: trait) : fm.convert(font, toHaveTrait: trait)
            tv.typingAttributes = attrs
        }
    }

    private func persistFromActiveEditor() {
        guard let tv = activeTextView, let id = selectedNoteID else { return }
        saveAttributedString(tv.attributedString(), for: id)
    }

    private func saveIndex() {
        let snap = QuickNotesIndexSnapshot(
            folders: folders,
            notes: notes,
            files: attachedFiles,
            selectedNoteID: selectedNoteID
        )
        if let data = try? JSONEncoder().encode(snap) {
            try? data.write(to: indexURL, options: .atomic)
        }
    }

    private func loadFromDisk() {
        guard let data = try? Data(contentsOf: indexURL),
              let snap = try? JSONDecoder().decode(QuickNotesIndexSnapshot.self, from: data) else {
            return
        }
        self.folders = snap.folders
        self.notes = snap.notes
        self.attachedFiles = snap.files
        self.selectedNoteID = snap.selectedNoteID
    }
}

// MARK: - Native Rich Text Editor (supports Bold/Italic/Underline/Headings/Bullets + Inline Images + Paste Screenshots)

struct RichTextEditorView: NSViewRepresentable {
    let noteID: UUID
    let reloadToken: Int
    var store: QuickNotesStore

    func makeCoordinator() -> Coordinator {
        Coordinator(store: store, noteID: noteID)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scroll = NSScrollView()
        scroll.hasVerticalScroller = true
        scroll.hasHorizontalScroller = false
        scroll.drawsBackground = false
        scroll.autohidesScrollers = true

        let tv = NSTextView()
        tv.isRichText = true
        tv.importsGraphics = true
        tv.allowsImageEditing = true
        tv.isEditable = true
        tv.isSelectable = true
        tv.drawsBackground = false
        tv.insertionPointColor = NSColor.white
        tv.textContainerInset = NSSize(width: 6, height: 6)
        tv.autoresizingMask = [.width]
        tv.isVerticallyResizable = true
        tv.isHorizontallyResizable = false
        tv.textContainer?.widthTracksTextView = true
        tv.typingAttributes = QuickNotesStore.defaultTypingAttributes
        tv.delegate = context.coordinator

        let content = store.loadAttributedString(for: noteID)
        tv.textStorage?.setAttributedString(content)
        tv.typingAttributes = QuickNotesStore.defaultTypingAttributes

        scroll.documentView = tv
        context.coordinator.loadedNoteID = noteID
        context.coordinator.loadedToken = reloadToken
        store.activeTextView = tv
        return scroll
    }

    func updateNSView(_ scroll: NSScrollView, context: Context) {
        guard let tv = scroll.documentView as? NSTextView else { return }
        store.activeTextView = tv
        if context.coordinator.loadedNoteID != noteID || context.coordinator.loadedToken != reloadToken {
            context.coordinator.loadedNoteID = noteID
            context.coordinator.loadedToken = reloadToken
            context.coordinator.noteID = noteID
            let content = store.loadAttributedString(for: noteID)
            tv.textStorage?.setAttributedString(content)
            tv.typingAttributes = QuickNotesStore.defaultTypingAttributes
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var store: QuickNotesStore
        var noteID: UUID
        var loadedNoteID: UUID
        var loadedToken: Int = -1

        init(store: QuickNotesStore, noteID: UUID) {
            self.store = store
            self.noteID = noteID
            self.loadedNoteID = noteID
        }

        func textDidChange(_ notification: Notification) {
            guard let tv = notification.object as? NSTextView else { return }
            let snapshot = NSAttributedString(attributedString: tv.attributedString())
            let currentID = noteID
            Task { @MainActor in
                store.hasUnsavedChanges = true
                store.saveAttributedString(snapshot, for: currentID)
            }
        }
    }
}

// MARK: - Quick Notes Portal View (Nested Folder & Subfolder Tree + Rich Text Editor)

struct NotchQuickNotesPortalView: View {
    var store: QuickNotesStore

    var body: some View {
        HStack(spacing: 8) {
            // LEFT RAIL: Folders, Subfolders, Draggable Notes & Attached Files
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 4) {
                    Text("Notes")
                        .font(.system(size: 10, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.75))
                    Spacer()
                    Button {
                        store.beginCreatingFolder(parentID: nil)
                    } label: {
                        Image(systemName: "folder.badge.plus")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(.white.opacity(0.75))
                            .frame(width: 20, height: 18)
                            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 5))
                    }
                    .buttonStyle(.plain)
                    .help("New Folder")

                    Button {
                        store.createNote()
                    } label: {
                        Image(systemName: "square.and.pencil")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Color(red: 0.55, green: 0.91, blue: 0.30))
                            .frame(width: 20, height: 18)
                            .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 5))
                    }
                    .buttonStyle(.plain)
                    .help("New Note")
                }

                // Inline new folder / subfolder creator
                if store.isCreatingFolder {
                    HStack(spacing: 4) {
                        TextField(
                            store.newFolderParentID == nil ? "Folder name..." : "Subfolder...",
                            text: Binding(
                                get: { store.newFolderDraftName },
                                set: { store.newFolderDraftName = $0 }
                            )
                        )
                        .textFieldStyle(.plain)
                        .font(.system(size: 10, design: .rounded))
                        .foregroundStyle(.white)
                        .onSubmit {
                            store.commitNewFolder()
                        }

                        Button {
                            store.commitNewFolder()
                        } label: {
                            Image(systemName: "checkmark")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundStyle(Color(red: 0.55, green: 0.91, blue: 0.30))
                        }
                        .buttonStyle(.plain)

                        Button {
                            store.isCreatingFolder = false
                            store.newFolderDraftName = ""
                        } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 8.5, weight: .bold))
                                .foregroundStyle(.white.opacity(0.55))
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 6)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.10), in: RoundedRectangle(cornerRadius: 6))
                }

                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 2) {
                        ForEach(store.childFolders(of: nil)) { folder in
                            QuickNoteFolderTreeNode(folder: folder, depth: 0, store: store)
                        }
                    }
                }
            }
            .padding(7)
            .frame(width: 158)
            .frame(maxHeight: .infinity)
            .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 11))

            // RIGHT PANE: Rich Text Note Editor with Formatting Toolbar & Image Embedding
            VStack(alignment: .leading, spacing: 5) {
                if let active = store.activeNote {
                    // Title + Delete Note
                    HStack(spacing: 6) {
                        TextField(
                            "Note title...",
                            text: Binding(
                                get: { active.title },
                                set: { store.updateActiveNoteTitle($0) }
                            )
                        )
                        .textFieldStyle(.plain)
                        .font(.system(size: 12, weight: .semibold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.95))

                        if store.hasUnsavedChanges {
                            Button {
                                store.commitSaveActiveNote()
                            } label: {
                                HStack(spacing: 3) {
                                    Image(systemName: "checkmark")
                                        .font(.system(size: 8.5, weight: .bold))
                                    Text("Save")
                                        .font(.system(size: 8.8, weight: .bold, design: .rounded))
                                }
                                .foregroundStyle(Color(red: 0.16, green: 0.10, blue: 0.05))
                                .padding(.horizontal, 7)
                                .padding(.vertical, 3)
                                .background(Color(red: 0.88, green: 0.73, blue: 0.53), in: Capsule())
                            }
                            .buttonStyle(.plain)
                            .help("Save Note")
                        } else {
                            HStack(spacing: 3) {
                                Image(systemName: "checkmark.circle.fill")
                                    .font(.system(size: 8.5, weight: .semibold))
                                Text("Saved")
                                    .font(.system(size: 8.8, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(Color(red: 0.86, green: 0.76, blue: 0.62).opacity(0.68))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.white.opacity(0.06), in: Capsule())
                        }

                        Button {
                            store.deleteNote(active.id)
                        } label: {
                            Image(systemName: "trash")
                                .font(.system(size: 9.5))
                                .foregroundStyle(.white.opacity(0.45))
                        }
                        .buttonStyle(.plain)
                        .help("Delete Note")
                    }

                    // Rich Text Toolbar (Bold, Italic, Underline, Heading, Bullet, Add Image)
                    HStack(spacing: 4) {
                        toolbarBtn("B", bold: true) { store.toggleBold() }
                        toolbarBtn("I", italic: true) { store.toggleItalic() }
                        toolbarBtn("U", underline: true) { store.toggleUnderline() }
                        toolbarBtn("H", bold: true) { store.toggleHeading() }
                        toolbarIconBtn("list.bullet") { store.insertBullet() }
                        Spacer()
                        Button {
                            store.pickAndInsertImage()
                        } label: {
                            HStack(spacing: 3) {
                                Image(systemName: "photo.badge.plus")
                                    .font(.system(size: 9.5, weight: .semibold))
                                Text("Image")
                                    .font(.system(size: 9, weight: .semibold, design: .rounded))
                            }
                            .foregroundStyle(.white.opacity(0.82))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 3)
                            .background(Color.white.opacity(0.09), in: Capsule())
                        }
                        .buttonStyle(.plain)
                    }

                    // Native Rich Text Editor (supports pasting screenshots Cmd+V & dragging images right in!)
                    RichTextEditorView(
                        noteID: active.id,
                        reloadToken: store.editorReloadToken,
                        store: store
                    )
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 8))
                } else {
                    VStack(spacing: 6) {
                        Spacer()
                        Image(systemName: "note.text")
                            .font(.system(size: 18))
                            .foregroundStyle(.white.opacity(0.35))
                        Text("Create or select a note")
                            .font(.system(size: 10.5, design: .rounded))
                            .foregroundStyle(.white.opacity(0.50))
                        Button("New Note") {
                            store.createNote()
                        }
                        .font(.system(size: 10, weight: .semibold, design: .rounded))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.92), in: Capsule())
                        .buttonStyle(.plain)
                        Spacer()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                }
            }
            .padding(8)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color.white.opacity(0.04), in: RoundedRectangle(cornerRadius: 11))
        }
        .frame(height: 340)
        .padding(.horizontal, 12)
        .padding(.bottom, 8)
    }

    private func toolbarBtn(_ label: String, bold: Bool = false, italic: Bool = false, underline: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(label)
                .font(.system(size: 10, weight: bold ? .bold : .medium, design: .serif))
                .italic(italic)
                .underline(underline)
                .foregroundStyle(.white.opacity(0.82))
                .frame(width: 21, height: 19)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 5))
        }
        .buttonStyle(.plain)
    }

    private func toolbarIconBtn(_ symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 9.5, weight: .semibold))
                .foregroundStyle(.white.opacity(0.82))
                .frame(width: 21, height: 19)
                .background(Color.white.opacity(0.08), in: RoundedRectangle(cornerRadius: 5))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Recursive Draggable Folder / Subfolder / Note / File Tree Node

struct QuickNoteFolderTreeNode: View {
    let folder: QuickNoteFolder
    let depth: Int
    var store: QuickNotesStore

    var body: some View {
        let isDropTarget = store.dropTargetFolderID == folder.id
        let isSelected = store.selectedFolderID == folder.id

        VStack(alignment: .leading, spacing: 2) {
            // Folder Row (supports dragging to nest under another folder, AND dropping notes/subfolders/files onto it!)
            HStack(spacing: 4) {
                Button {
                    store.toggleFolderExpanded(folder.id)
                } label: {
                    Image(systemName: folder.isExpanded ? "chevron.down" : "chevron.right")
                        .font(.system(size: 7.5, weight: .bold))
                        .foregroundStyle(.white.opacity(0.45))
                        .frame(width: 10)
                }
                .buttonStyle(.plain)

                Image(systemName: folder.isExpanded ? "folder.fill" : "folder")
                    .font(.system(size: 9.5))
                    .foregroundStyle(Color(red: 1.0, green: 0.82, blue: 0.36))

                Text(folder.name)
                    .font(.system(size: 10, weight: .semibold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.90))
                    .lineLimit(1)

                Spacer(minLength: 2)

                // Add Subfolder directly underneath this folder
                Button {
                    store.beginCreatingFolder(parentID: folder.id)
                } label: {
                    Image(systemName: "plus")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.white.opacity(0.45))
                }
                .buttonStyle(.plain)
                .help("Add Subfolder")
            }
            .padding(.leading, CGFloat(depth * 10) + 4)
            .padding(.trailing, 4)
            .padding(.vertical, 3.5)
            .background(
                isDropTarget
                    ? Color(red: 0.55, green: 0.91, blue: 0.30).opacity(0.24)
                    : (isSelected ? Color.white.opacity(0.08) : Color.clear),
                in: RoundedRectangle(cornerRadius: 6)
            )
            .contentShape(Rectangle())
            .onTapGesture {
                store.selectedFolderID = folder.id
                store.toggleFolderExpanded(folder.id)
            }
            .contextMenu {
                Button("New Note Here") { store.createNote(in: folder.id) }
                Button("New Subfolder") { store.beginCreatingFolder(parentID: folder.id) }
                if store.folders.count > 1 {
                    Divider()
                    Button("Delete Folder", role: .destructive) { store.deleteFolder(folder.id) }
                }
            }
            .onDrag {
                NSItemProvider(object: "qn-folder:\(folder.id.uuidString)" as NSString)
            }
            .onDrop(
                of: [UTType.utf8PlainText, UTType.fileURL],
                isTargeted: Binding(
                    get: { store.dropTargetFolderID == folder.id },
                    set: { targeted in
                        if targeted {
                            store.dropTargetFolderID = folder.id
                        } else if store.dropTargetFolderID == folder.id {
                            store.dropTargetFolderID = nil
                        }
                    }
                )
            ) { providers in
                store.handleDropIntoFolder(folder.id, providers: providers)
            }

            if folder.isExpanded {
                // Nested Subfolders
                ForEach(store.childFolders(of: folder.id)) { sub in
                    AnyView(QuickNoteFolderTreeNode(folder: sub, depth: depth + 1, store: store))
                }

                // Notes inside this folder (draggable to any other folder!)
                ForEach(store.notes(in: folder.id)) { note in
                    let active = store.selectedNoteID == note.id
                    HStack(spacing: 4) {
                        Image(systemName: "doc.text")
                            .font(.system(size: 8.5))
                            .foregroundStyle(active ? Color(red: 0.55, green: 0.91, blue: 0.30) : .white.opacity(0.45))
                        Text(note.title.isEmpty ? "Untitled" : note.title)
                            .font(.system(size: 9.8, weight: active ? .semibold : .regular, design: .rounded))
                            .foregroundStyle(active ? .white : .white.opacity(0.75))
                            .lineLimit(1)
                        Spacer()
                    }
                    .padding(.leading, CGFloat((depth + 1) * 10) + 12)
                    .padding(.trailing, 4)
                    .padding(.vertical, 3)
                    .background(
                        RoundedRectangle(cornerRadius: 5)
                            .fill(active ? Color.white.opacity(0.11) : Color.clear)
                            .overlay(
                                RoundedRectangle(cornerRadius: 5)
                                    .fill(Color(red: 0.88, green: 0.73, blue: 0.53).opacity(active ? store.noteSavedLandingPulse * 0.34 : 0))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 5)
                                    .stroke(Color(red: 0.94, green: 0.81, blue: 0.62).opacity(active ? store.noteSavedLandingPulse * 0.75 : 0), lineWidth: 1)
                            )
                    )
                    .contentShape(Rectangle())
                    .onTapGesture {
                        store.selectNote(note)
                    }
                    .onDrag {
                        NSItemProvider(object: "qn-note:\(note.id.uuidString)" as NSString)
                    }
                }

                // Attached files dropped under this folder (clickable to open, draggable between folders!)
                ForEach(store.files(in: folder.id)) { file in
                    HStack(spacing: 4) {
                        Image(systemName: "paperclip")
                            .font(.system(size: 8.5))
                            .foregroundStyle(Color(red: 0.56, green: 0.80, blue: 1.0))
                        Text(file.filename)
                            .font(.system(size: 9.3, design: .rounded))
                            .foregroundStyle(.white.opacity(0.72))
                            .lineLimit(1)
                        Spacer()
                    }
                    .padding(.leading, CGFloat((depth + 1) * 10) + 12)
                    .padding(.trailing, 4)
                    .padding(.vertical, 2.5)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        NSWorkspace.shared.open(store.storedFileURL(for: file))
                    }
                    .contextMenu {
                        Button("Open File") { NSWorkspace.shared.open(store.storedFileURL(for: file)) }
                        Button("Remove", role: .destructive) { store.deleteAttachedFile(file) }
                    }
                    .onDrag {
                        NSItemProvider(object: "qn-file:\(file.id.uuidString)" as NSString)
                    }
                }
            }
        }
    }
}
