//
//  Mmp2App.swift
//  Mmp2
//
//  Created by Michael Livenspargar on 9/13/26.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers
import os

@main
@MainActor
struct Mmp2App: App {
    private static let modelContainer: ModelContainer = {
        let schema = SchemaV1.schema
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        
        do {
            let container = try ModelContainer(for: schema, configurations: [modelConfiguration])
            return container
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()
    
    private var modelContext: ModelContext { Self.modelContainer.mainContext }
    @State private var appRootManager = AppRootManager.shared
    @Environment(\.scenePhase) var scenePhase
    
    @State private var isWorking: Bool = false
    @State private var progress: Double = 0
    @State private var repairTask: Task<Void, Never>? = nil
    private let useImportService = true
    
    
    init() {
        NSWindow.allowsAutomaticWindowTabbing = false
    }
    
    var body: some Scene {
        WindowGroup {
            RootView(appRootManager: appRootManager, modelContext: modelContext)
                .preferredColorScheme(AppTheme.getColorScheme(context: modelContext))
                    .fileImporter(
                        isPresented: $appRootManager.showLocateSources,
                        allowedContentTypes: [.folder],
                        allowsMultipleSelection: false) { result in
                                switch result {
                                case .success(let url):
                                    guard let url = url.first else { return }
                                    do {
                                        try locateSources(using: url)
                                    } catch {
                                        let message = "Error encountered: \(error.localizedDescription)"
                                        Log.filesystem.error("\(message)")
                                        appRootManager.errorMessage = message
                                    }
                                case .failure(let error):
                                    let message = "Error encountered: \(error.localizedDescription)"
                                    Log.filesystem.error("\(message)")
                                    appRootManager.errorMessage = message
                                }
                            }
                        .overlay(alignment: .bottom) {
                            if isWorking {
                                VStack(spacing: 12) {
                                    ProgressView(value: progress)
                                        .progressViewStyle(.linear)
                                        .padding(.horizontal)
                                    
                                    Button("Cancel") {
                                        cancelLocateSources()
                                    }
                                    .buttonStyle(.borderedProminent)
                                }
                                .padding()
                                .background(.thinMaterial)
                                .cornerRadius(12)
                                .padding()
                            }
                        }
                        .fileExporter(
                            isPresented: $appRootManager.showExportCatalog,
                            document: appRootManager.exportDocument,
                            contentType: .json,
                            defaultFilename: "MmpData") {
                                result in
                                    switch result {
                                    case .success(let url):
                                        print("File saved to \(url)")
                                    case .failure(let error):
                                        print("Failed to save file: \(error.localizedDescription)")
                                    }
                            }
                            .alert("Error",
                                   isPresented: Binding(
                                       get: { appRootManager.errorMessage != nil },
                                       set: { if !$0 { appRootManager.errorMessage = nil } }
                                   )) {
                                Button("OK") { }
                            } message: {
                                Text(appRootManager.errorMessage ?? "")
                            }
                            .overlay {
                                Color.clear
                                    .fileImporter(
                                        isPresented: $appRootManager.showImportCatalog,
                                        allowedContentTypes: [.json],
                                        allowsMultipleSelection: false) { result in
                                            if useImportService {
                                                switch result {
                                                case .success(let urls):
                                                    guard let url = urls.first else { return }
                                                    do {
                                                        guard url.startAccessingSecurityScopedResource() else {
                                                            throw CocoaError(.fileReadNoPermission)
                                                        }

                                                        defer {
                                                            url.stopAccessingSecurityScopedResource()
                                                        }
                                                        
                                                        try modelContext.deleteAllData()
                                                        let data = try Data(contentsOf: url)
                                                        let importService = ImportService(context: modelContext)
                                                        try importService.importFile(from: data)
                                                    } catch {
                                                        let message = "Import failed: \(error.localizedDescription)"
                                                        Log.import.error("\(message)")
                                                        appRootManager.errorMessage = message
                                                    }
                                                case .failure(let error):
                                                    let message = "Import failed: \(error.localizedDescription)"
                                                    Log.import.error("\(message)")
                                                    appRootManager.errorMessage = message
                                                }
                                            }
                                        }
                            }
        }
        .modelContainer(Self.modelContainer)
        .environment(appRootManager)
        .commands {
            MyCommands(appRootManager: appRootManager, context: modelContext)
        }
        .windowStyle(.hiddenTitleBar)
        .defaultSize(width: 500, height: 500)
    }
    
//    private func deleteAllData() throws {
////        try modelContext.delete(model: Version.self)
//        try modelContext.delete(model: Settings.self)
//        try modelContext.delete(model: MediaCollection.self)
//        try modelContext.delete(model: PlaylistGroup.self)
//        try modelContext.delete(model: Playlist.self)
//    }
    
    private func locateSources(using folderURL: URL) throws {
        let fetchDescriptor = FetchDescriptor<Source>(predicate: #Predicate { source in
            source.pathIsValid == false
        })
        let sources = try modelContext.fetch(fetchDescriptor)
        guard !sources.isEmpty else { return }
        
        isWorking = true
        progress = 0
        let locator = SourceLocatorActor(modelContainer: Self.modelContainer)
        
        repairTask = Task {
            do {
                try await locator.repairPaths(
                    in: folderURL,
                    sources: sources
                ) { update in
                    // MainActor guaranteed by actor
                    self.progress = Double(update.checked) / Double(update.total)
                }
                
                // Finished
                isWorking = false
                repairTask = nil
                //                loadInvalidPaths()
                
            } catch is CancellationError {
                print("Repair cancelled")
                isWorking = false
                repairTask = nil
                
            } catch {
                print("Repair failed: \(error)")
                isWorking = false
                repairTask = nil
            }
        }
    }
    
    private func cancelLocateSources() {
        repairTask?.cancel()
        repairTask = nil
        isWorking = false
    }
}

struct MyCommands: Commands {
    let appRootManager: AppRootManager
    let context: ModelContext
    
    var body: some Commands {
        CommandGroup(replacing: .newItem) {
            Button("Import Catalog...") {
                appRootManager.showImportCatalog = true
            }
            Button("Export Catalog...") {
                exportJson()
            }
        }
        
        CommandGroup(replacing: .saveItem) {
            Button("Locate Source Files...") {
                appRootManager.showLocateSources = true
            }
        }
        
        CommandGroup(replacing: .printItem) {
            Button("Clear Database") {
                do {
                    try context.deleteAllData()
                } catch {
                    appRootManager.errorMessage =
                    "Failure clearing database: \(error.localizedDescription)"
                }
            }
        }
        
        //        CommandGroup(replacing: .) { }
        //        CommandGroup(replacing: .printItem) { }
        //
        //        CommandMenu("Library") {
        //            Button("Scan Library") {
        //                print("Scan")
        //            }
        //            .keyboardShortcut("s")
        //
        //            Divider()
        //
        //            Button("Refresh Metadata") {
        //                print("Refresh")
        //            }
        //        }
    }
    
    private func exportJson() {
        let exporter = ExportService(context: context)
        do {
            let data = try exporter.export()
            appRootManager.exportDocument = ExchangeDocument(content: data)
            appRootManager.showExportCatalog = true
        } catch {
            Log.persistence.error("Export failed - \(error.localizedDescription)")
        }
    }
}
