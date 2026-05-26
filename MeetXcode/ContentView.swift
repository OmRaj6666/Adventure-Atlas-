//
//  ContentView.swift
//  MeetXcode
//
//  Created by Om Raj on 26/05/26.
//

import SwiftUI
import MapKit
import CoreLocation
import Combine

// MARK: - Category Enum

enum Category: String, CaseIterable, Identifiable {
    case nature
    case urban
    case food
    case culture

    var id: String { rawValue }

    var title: String { rawValue.capitalized }

    var iconName: String {
        switch self {
        case .nature:
            "leaf.fill"
        case .urban:
            "building.2.fill"
        case .food:
            "fork.knife"
        case .culture:
            "theatermasks.fill"
        }
    }

    var tint: Color {
        switch self {
        case .nature:
            .green
        case .urban:
            .indigo
        case .food:
            .orange
        case .culture:
            .purple
        }
    }
}

// MARK: - Effort Enum

enum Effort: String, CaseIterable, Identifiable {
    case easy
    case moderate
    case hard

    var id: String { rawValue }

    var title: String { rawValue.capitalized }

    var iconName: String {
        switch self {
        case .easy:
            "figure.walk"
        case .moderate:
            "figure.hiking"
        case .hard:
            "mountain.2.fill"
        }
    }
}

// MARK: - Theme Option

enum ThemeOption: String, CaseIterable, Identifiable {
    case system
    case light
    case dark

    var id: String { rawValue }

    var title: String {
        switch self {
        case .system:
            "System"
        case .light:
            "Light"
        case .dark:
            "Dark"
        }
    }

    var iconName: String {
        switch self {
        case .system:
            "circle.lefthalf.filled"
        case .light:
            "sun.max.fill"
        case .dark:
            "moon.fill"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .system:
            nil
        case .light:
            .light
        case .dark:
            .dark
        }
    }
}

// MARK: - Adventure Model

struct Adventure: Identifiable {
    let id = UUID()
    let title: String
    let description: String
    let category: Category
    let effort: Effort
    let locationName: String
    let latitude: Double
    let longitude: Double
    let durationMinutes: Int
    let distanceKilometers: Double
    let rating: Double
    let bestTime: String
    let highlights: [String]
    var isCompleted: Bool

    var coordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }

    var durationText: String {
        durationMinutes >= 60
        ? "\(durationMinutes / 60)h \(durationMinutes % 60)m"
        : "\(durationMinutes)m"
    }

    var distanceText: String {
        String(format: "%.1f km", distanceKilometers)
    }
}

// MARK: - Adventure Search

struct AdventureSearchQuery {
    let query: String
    let category: Category
    let effort: Effort
    let durationMinutes: Int
    let bestTime: String
    let highlights: [String]
}

struct AdventureSearchService {
    static let queries: [AdventureSearchQuery] = [
        AdventureSearchQuery(
            query: "park garden trail viewpoint",
            category: .nature,
            effort: .easy,
            durationMinutes: 45,
            bestTime: "Morning",
            highlights: ["Fresh air", "Walkable route", "Outdoor break"]
        ),
        AdventureSearchQuery(
            query: "museum gallery historic landmark cultural center",
            category: .culture,
            effort: .easy,
            durationMinutes: 75,
            bestTime: "Late morning",
            highlights: ["Local history", "Indoor option", "Slow discovery"]
        ),
        AdventureSearchQuery(
            query: "cafe bakery street food restaurant market",
            category: .food,
            effort: .easy,
            durationMinutes: 50,
            bestTime: "Evening",
            highlights: ["Local flavor", "Quick stop", "Neighborhood pick"]
        ),
        AdventureSearchQuery(
            query: "landmark plaza downtown bridge public art",
            category: .urban,
            effort: .moderate,
            durationMinutes: 80,
            bestTime: "Golden hour",
            highlights: ["Photo walk", "City route", "Architecture"]
        ),
        AdventureSearchQuery(
            query: "hiking trail mountain nature reserve lake",
            category: .nature,
            effort: .hard,
            durationMinutes: 130,
            bestTime: "Early morning",
            highlights: ["Longer route", "Scenic point", "Active plan"]
        )
    ]

    static func adventures(near location: CLLocation) async throws -> [Adventure] {
        let region = MKCoordinateRegion(
            center: location.coordinate,
            latitudinalMeters: 18_000,
            longitudinalMeters: 18_000
        )

        var adventures: [Adventure] = []
        var seenCoordinates: Set<String> = []

        for searchQuery in queries {
            let request = MKLocalSearch.Request(naturalLanguageQuery: searchQuery.query, region: region)
            request.resultTypes = [.pointOfInterest, .physicalFeature]

            let response = try await MKLocalSearch(request: request).start()
            let results = response.mapItems
                .prefix(4)

            for item in results {
                let itemLocation = item.location

                let coordinateKey = String(
                    format: "%.4f,%.4f",
                    itemLocation.coordinate.latitude,
                    itemLocation.coordinate.longitude
                )

                guard seenCoordinates.insert(coordinateKey).inserted else { continue }

                let distanceKilometers = itemLocation.distance(from: location) / 1_000
                let placeName = item.name ?? searchQuery.category.title
                let title = title(for: searchQuery.category, placeName: placeName)

                adventures.append(
                    Adventure(
                        title: title,
                        description: description(for: searchQuery.category, placeName: placeName),
                        category: searchQuery.category,
                        effort: effort(for: searchQuery.effort, distanceKilometers: distanceKilometers),
                        locationName: placeName,
                        latitude: itemLocation.coordinate.latitude,
                        longitude: itemLocation.coordinate.longitude,
                        durationMinutes: duration(for: searchQuery.durationMinutes, distanceKilometers: distanceKilometers),
                        distanceKilometers: max(distanceKilometers, 0.1),
                        rating: rating(for: distanceKilometers),
                        bestTime: searchQuery.bestTime,
                        highlights: searchQuery.highlights,
                        isCompleted: false
                    )
                )
            }
        }

        return adventures
            .sorted { $0.distanceKilometers < $1.distanceKilometers }
            .prefix(16)
            .map { $0 }
    }

    private static func title(for category: Category, placeName: String) -> String {
        switch category {
        case .nature:
            "Explore \(placeName)"
        case .urban:
            "\(placeName) Photo Walk"
        case .food:
            "\(placeName) Taste Stop"
        case .culture:
            "\(placeName) Culture Visit"
        }
    }

    private static func description(for category: Category, placeName: String) -> String {
        switch category {
        case .nature:
            "A nearby outdoor micro adventure around \(placeName), planned from your current location."
        case .urban:
            "A short city discovery route around \(placeName), good for photos, streets, and local details."
        case .food:
            "A local food-focused stop at \(placeName), picked from places near your current location."
        case .culture:
            "A culture-focused visit around \(placeName), useful for learning something about the area you are in."
        }
    }

    private static func effort(for baseEffort: Effort, distanceKilometers: Double) -> Effort {
        if distanceKilometers > 6 {
            return .hard
        }

        if distanceKilometers > 3, baseEffort == .easy {
            return .moderate
        }

        return baseEffort
    }

    private static func duration(for baseDuration: Int, distanceKilometers: Double) -> Int {
        baseDuration + Int(min(distanceKilometers * 8, 45))
    }

    private static func rating(for distanceKilometers: Double) -> Double {
        let score = 4.8 - min(distanceKilometers * 0.04, 0.5)
        return (score * 10).rounded() / 10
    }
}

// MARK: - Sample Data

struct AdventureData {
    static let adventures: [Adventure] = [
        Adventure(
            title: "Morning Forest Walk",
            description: "A peaceful trail with shaded paths, bird calls, and a quiet viewpoint for a slow start to the day.",
            category: .nature,
            effort: .easy,
            locationName: "Redwood Trail",
            latitude: 37.3349,
            longitude: -122.0090,
            durationMinutes: 45,
            distanceKilometers: 2.4,
            rating: 4.7,
            bestTime: "7:00 AM",
            highlights: ["Quiet trail", "Birdwatching", "Shaded route"],
            isCompleted: false
        ),
        Adventure(
            title: "Street Food Hunt",
            description: "Explore local food stalls, compare signature snacks, and find a new favorite bite downtown.",
            category: .food,
            effort: .easy,
            locationName: "Downtown Food Market",
            latitude: 37.3315,
            longitude: -122.0300,
            durationMinutes: 70,
            distanceKilometers: 1.2,
            rating: 4.8,
            bestTime: "6:30 PM",
            highlights: ["Snack stops", "Local vendors", "Dessert finish"],
            isCompleted: true
        ),
        Adventure(
            title: "City Photography Tour",
            description: "Capture glass buildings, narrow streets, murals, and evening reflections across the city center.",
            category: .urban,
            effort: .moderate,
            locationName: "City Center",
            latitude: 37.3400,
            longitude: -122.0150,
            durationMinutes: 95,
            distanceKilometers: 3.8,
            rating: 4.5,
            bestTime: "5:45 PM",
            highlights: ["Murals", "Architecture", "Golden hour"],
            isCompleted: false
        ),
        Adventure(
            title: "Mountain Hiking Challenge",
            description: "A steep climb with switchbacks, open ridgelines, and a wide scenic view from the top.",
            category: .nature,
            effort: .hard,
            locationName: "Eagle Peak",
            latitude: 37.3500,
            longitude: -122.0450,
            durationMinutes: 160,
            distanceKilometers: 7.1,
            rating: 4.9,
            bestTime: "6:00 AM",
            highlights: ["Peak view", "Workout", "Ridgeline"],
            isCompleted: false
        ),
        Adventure(
            title: "Museum Discovery",
            description: "Move through historic exhibits, local artifacts, and rotating cultural collections at your own pace.",
            category: .culture,
            effort: .easy,
            locationName: "History Museum",
            latitude: 37.3200,
            longitude: -122.0200,
            durationMinutes: 80,
            distanceKilometers: 0.8,
            rating: 4.4,
            bestTime: "11:00 AM",
            highlights: ["Exhibits", "Artifacts", "Indoor plan"],
            isCompleted: true
        ),
        Adventure(
            title: "Night Skyline Ride",
            description: "Cycle along the bay path after sunset with skyline views, cool air, and bright waterfront stops.",
            category: .urban,
            effort: .moderate,
            locationName: "Bay Ride Path",
            latitude: 37.3450,
            longitude: -122.0050,
            durationMinutes: 90,
            distanceKilometers: 8.6,
            rating: 4.6,
            bestTime: "8:00 PM",
            highlights: ["Bike route", "Skyline", "Waterfront"],
            isCompleted: false
        ),
        Adventure(
            title: "Cultural Street Walk",
            description: "Walk through older streets with small galleries, handmade shops, music corners, and local performances.",
            category: .culture,
            effort: .moderate,
            locationName: "Old Town",
            latitude: 37.3280,
            longitude: -122.0110,
            durationMinutes: 75,
            distanceKilometers: 2.7,
            rating: 4.3,
            bestTime: "4:00 PM",
            highlights: ["Galleries", "Performers", "Local shops"],
            isCompleted: false
        ),
        Adventure(
            title: "Sunrise Hill Trek",
            description: "Start early, climb steadily, and reach the hilltop in time for the first light over the valley.",
            category: .nature,
            effort: .hard,
            locationName: "Sunrise Hill",
            latitude: 37.3600,
            longitude: -122.0500,
            durationMinutes: 130,
            distanceKilometers: 5.9,
            rating: 4.8,
            bestTime: "5:30 AM",
            highlights: ["Sunrise", "Hilltop", "Fresh air"],
            isCompleted: false
        )
    ]
}

// MARK: - Location Manager

@MainActor
final class LocationManager: NSObject, ObservableObject {
    @Published var authorizationStatus: CLAuthorizationStatus
    @Published var userLocation: CLLocation?
    @Published var locationErrorMessage: String?

    private let manager = CLLocationManager()

    private var hasLocationUsageDescription: Bool {
        Bundle.main.object(forInfoDictionaryKey: "NSLocationWhenInUseUsageDescription") != nil
    }

    override init() {
        authorizationStatus = manager.authorizationStatus
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyHundredMeters
    }

    var canRequestLocation: Bool {
        switch authorizationStatus {
        case .notDetermined, .authorizedAlways, .authorizedWhenInUse:
            true
#if os(macOS)
        case .authorized:
            true
#endif
        case .denied, .restricted:
            false
        @unknown default:
            false
        }
    }

    var statusMessage: String {
        switch authorizationStatus {
        case .notDetermined:
            "Location access not requested"
        case .restricted:
            "Location access is restricted"
        case .denied:
            "Location access denied"
        case .authorizedAlways, .authorizedWhenInUse:
            userLocation == nil ? "Finding your location..." : "Location ready"
#if os(macOS)
        case .authorized:
            userLocation == nil ? "Finding your location..." : "Location ready"
#endif
        @unknown default:
            "Location unavailable"
        }
    }

    func requestLocation() {
        locationErrorMessage = nil

        guard hasLocationUsageDescription else {
            locationErrorMessage = "Add Privacy - Location When In Use Usage Description in the target Info settings."
            return
        }

        guard CLLocationManager.locationServicesEnabled() else {
            locationErrorMessage = "Location Services are turned off on this device."
            return
        }

        switch authorizationStatus {
        case .notDetermined:
            manager.requestWhenInUseAuthorization()
        case .authorizedAlways, .authorizedWhenInUse:
            manager.requestLocation()
#if os(macOS)
        case .authorized:
            manager.requestLocation()
#endif
        case .denied, .restricted:
            locationErrorMessage = "Enable location access in Settings to center the map on you."
        @unknown default:
            locationErrorMessage = "Location is not available on this device."
        }
    }
}

extension LocationManager: CLLocationManagerDelegate {
    nonisolated func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        Task { @MainActor in
            authorizationStatus = manager.authorizationStatus

            if isAuthorized(authorizationStatus) {
                manager.requestLocation()
            }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let latestLocation = locations.last else { return }

        Task { @MainActor in
            userLocation = latestLocation
            locationErrorMessage = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            locationErrorMessage = error.localizedDescription
        }
    }

    private nonisolated func isAuthorized(_ status: CLAuthorizationStatus) -> Bool {
        switch status {
        case .authorizedAlways, .authorizedWhenInUse:
            true
#if os(macOS)
        case .authorized:
            true
#endif
        default:
            false
        }
    }
}

// MARK: - Main View

struct ContentView: View {
    @AppStorage("selectedThemeOption") private var selectedThemeOptionRawValue = ThemeOption.system.rawValue
    @StateObject private var locationManager = LocationManager()
    @State private var position: MapCameraPosition = .automatic
    @State private var adventures = AdventureData.adventures
    @State private var selectedCategories: Set<Category> = Set(Category.allCases)
    @State private var selectedEfforts: Set<Effort> = Set(Effort.allCases)
    @State private var selectedAdventureID: Adventure.ID?
    @State private var searchText = ""
    @State private var showingCompletedOnly = false
    @State private var showingPlanner = false
    @State private var isLoadingLocalAdventures = false
    @State private var localAdventureMessage = "Using sample ideas until your location is ready."
    @State private var lastSearchedLocation: CLLocation?
    @State private var isShowingLaunchAnimation = true

    private var selectedAdventure: Adventure? {
        adventures.first { $0.id == selectedAdventureID }
    }

    private var completionProgress: Double {
        guard !adventures.isEmpty else { return 0 }
        return Double(adventures.filter(\.isCompleted).count) / Double(adventures.count)
    }

    private var nearestAdventure: Adventure? {
        guard let userLocation = locationManager.userLocation else { return nil }

        return adventures.min { first, second in
            let firstLocation = CLLocation(latitude: first.latitude, longitude: first.longitude)
            let secondLocation = CLLocation(latitude: second.latitude, longitude: second.longitude)

            return firstLocation.distance(from: userLocation) < secondLocation.distance(from: userLocation)
        }
    }

    private var selectedThemeOption: ThemeOption {
        get {
            ThemeOption(rawValue: selectedThemeOptionRawValue) ?? .system
        }
        nonmutating set {
            selectedThemeOptionRawValue = newValue.rawValue
        }
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottom) {
                mapView
                    .ignoresSafeArea()

                VStack(spacing: 12) {
                    topControls
                    Spacer()
                    discoveryPanel
                }
                .padding(.horizontal, 16)
                .padding(.bottom, 16)
                .opacity(isShowingLaunchAnimation ? 0 : 1)

                if isShowingLaunchAnimation {
                    LaunchAnimationView {
                        withAnimation(.easeOut(duration: 0.35)) {
                            isShowingLaunchAnimation = false
                        }
                    }
                    .transition(.opacity)
                    .zIndex(10)
                }
            }
            .navigationTitle("Adventure Atlas")
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
#if os(iOS)
                ToolbarItem(placement: .topBarTrailing) {
                    filterMenu
                }

                ToolbarItem(placement: .topBarTrailing) {
                    themeMenu
                }

                ToolbarItem(placement: .topBarTrailing) {
                    locationToolbarButton
                }
#else
                ToolbarItem(placement: .automatic) {
                    filterMenu
                }

                ToolbarItem(placement: .automatic) {
                    themeMenu
                }

                ToolbarItem(placement: .automatic) {
                    locationToolbarButton
                }
#endif
            }
            .sheet(isPresented: Binding(
                get: { selectedAdventure != nil },
                set: { isPresented in
                    if !isPresented {
                        selectedAdventureID = nil
                    }
                }
            )) {
                if let adventure = selectedAdventure {
                    AdventureDetailView(
                        adventure: adventure,
                        onToggleCompleted: { toggleCompleted(for: adventure) },
                        onFocusMap: { focus(on: adventure, span: 0.018) }
                    )
                    .presentationDetents([.medium, .large])
                }
            }
            .onAppear {
                focusInitialRegion()
                locationManager.requestLocation()
            }
            .onChange(of: locationManager.userLocation) { _, newLocation in
                guard let newLocation else { return }
                fetchAdventuresNearUser(newLocation)
            }
            .onChange(of: filteredAdventures.map(\.id)) { _, _ in
                guard selectedAdventureID != nil else { return }
                if selectedAdventure == nil {
                    selectedAdventureID = filteredAdventures.first?.id
                }
            }
        }
        .preferredColorScheme(selectedThemeOption.colorScheme)
    }

    private var mapView: some View {
        Map(position: $position, selection: $selectedAdventureID) {
            UserAnnotation()

            ForEach(filteredAdventures) { adventure in
                Annotation(adventure.title, coordinate: adventure.coordinate) {
                    Button {
                        selectedAdventureID = adventure.id
                        focus(on: adventure, span: 0.018)
                    } label: {
                        MapMarkerView(adventure: adventure, isSelected: selectedAdventureID == adventure.id)
                    }
                    .buttonStyle(.plain)
                }
                .tag(adventure.id)
            }
        }
        .mapStyle(.standard(elevation: .realistic, pointsOfInterest: .including([.park, .museum, .restaurant])))
        .mapControls {
            MapCompass()
            MapScaleView()
            MapUserLocationButton()
        }
    }

    private var topControls: some View {
        VStack(spacing: 10) {
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    HStack(spacing: 8) {
                        StatusDot(color: locationManager.userLocation == nil ? .orange : .green)

                        Text(locationManager.userLocation == nil ? "Location pending" : "Live nearby")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }

                    Text(headerTitle)
                        .font(.title3.weight(.bold))
                        .lineLimit(1)
                        .minimumScaleFactor(0.82)
                }

                Spacer()

                if isLoadingLocalAdventures {
                    ProgressView()
                        .controlSize(.small)
                }

                IconActionButton(
                    systemImage: "arrow.clockwise",
                    tint: .accentColor,
                    isDisabled: isLoadingLocalAdventures,
                    action: refreshLocalAdventures
                )

                IconActionButton(
                    systemImage: showingCompletedOnly ? "checkmark.seal.fill" : "checkmark.seal",
                    tint: showingCompletedOnly ? .green : .accentColor,
                    action: { showingCompletedOnly.toggle() }
                )

                IconActionButton(
                    systemImage: locationManager.userLocation == nil ? "location" : "location.fill",
                    tint: locationManager.userLocation == nil ? .accentColor : .blue,
                    action: centerOnUserLocation
                )
            }

            HStack(spacing: 10) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.secondary)

                TextField("Search places, food, trails", text: $searchText)

                if !searchText.isEmpty {
                    Button {
                        searchText = ""
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 11)
            .background(Color.primary.opacity(0.06))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))

            HStack(spacing: 10) {
                ProgressRing(progress: completionProgress)
                    .frame(width: 38, height: 38)

                VStack(alignment: .leading, spacing: 2) {
                    Text("\(filteredAdventures.count) suggestions")
                        .font(.subheadline.weight(.semibold))

                    Text(statusLine)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                Spacer()
            }

            if let locationErrorMessage = locationManager.locationErrorMessage {
                StatusBanner(
                    iconName: "location.slash",
                    text: locationErrorMessage,
                    tint: .orange
                )
            }
        }
        .padding(14)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.12), radius: 18, y: 8)
        .padding(.top, 8)
    }

    private var discoveryPanel: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Recommended Now")
                        .font(.title3.weight(.bold))

                    Text(panelSubtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }

                Spacer()

                Button {
                    focusRandomAdventure()
                } label: {
                    Label("Next", systemImage: "shuffle")
                }
                .buttonStyle(.borderedProminent)
                .disabled(filteredAdventures.isEmpty)
            }

            if filteredAdventures.isEmpty {
                ContentUnavailableView(
                    "No Adventures",
                    systemImage: "map",
                    description: Text("Try changing your search or filters.")
                )
                .frame(height: 140)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(filteredAdventures) { adventure in
                            AdventureCard(
                                adventure: adventure,
                                isSelected: selectedAdventureID == adventure.id,
                                onSelect: {
                                    selectedAdventureID = adventure.id
                                    focus(on: adventure, span: 0.02)
                                },
                                onToggleCompleted: { toggleCompleted(for: adventure) }
                            )
                        }
                    }
                    .scrollTargetLayout()
                }
                .scrollTargetBehavior(.viewAligned)
            }
        }
        .padding(14)
        .background(.regularMaterial)
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        .shadow(color: .black.opacity(0.16), radius: 18, y: 8)
    }

    private var filteredAdventures: [Adventure] {
        adventures.filter { adventure in
            let matchesCategory = selectedCategories.contains(adventure.category)
            let matchesEffort = selectedEfforts.contains(adventure.effort)
            let matchesCompleted = !showingCompletedOnly || adventure.isCompleted
            let searchableText = "\(adventure.title) \(adventure.locationName) \(adventure.description)"
            let matchesSearch = searchText.isEmpty || searchableText.localizedCaseInsensitiveContains(searchText)

            return matchesCategory && matchesEffort && matchesCompleted && matchesSearch
        }
    }

    private var completedCount: Int {
        adventures.filter(\.isCompleted).count
    }

    private var panelSubtitle: String {
        guard !filteredAdventures.isEmpty else { return "Adjust filters to find a route" }
        if let nearestAdventure {
            return "Nearest: \(nearestAdventure.title) • \(nearestAdventure.distanceText) away"
        }

        let totalMinutes = filteredAdventures.reduce(0) { $0 + $1.durationMinutes }
        return "\(filteredAdventures.count) ideas • \(totalMinutes / 60)h \(totalMinutes % 60)m total"
    }

    private var headerTitle: String {
        if let nearestAdventure {
            return nearestAdventure.locationName
        }

        return "Discover nearby micro adventures"
    }

    private var statusLine: String {
        if isLoadingLocalAdventures {
            return "Searching real places around your current location"
        }

        if locationManager.locationErrorMessage != nil {
            return "Location needs attention before local recommendations can update"
        }

        if locationManager.userLocation == nil {
            return localAdventureMessage
        }

        return "\(completedCount) completed • \(localAdventureMessage)"
    }

    private var filterMenu: some View {
        Menu {
            Section("Categories") {
                Button("Select All") {
                    selectedCategories = Set(Category.allCases)
                }

                Button("Clear All") {
                    selectedCategories.removeAll()
                }

                Divider()

                ForEach(Category.allCases) { category in
                    let isSelected = selectedCategories.contains(category)

                    Button {
                        if isSelected {
                            selectedCategories.remove(category)
                        } else {
                            selectedCategories.insert(category)
                        }
                    } label: {
                        Label(
                            category.title,
                            systemImage: isSelected ? "checkmark.circle.fill" : category.iconName
                        )
                    }
                }
            }

            Section("Effort Levels") {
                Button("Select All") {
                    selectedEfforts = Set(Effort.allCases)
                }

                Button("Clear All") {
                    selectedEfforts.removeAll()
                }

                Divider()

                ForEach(Effort.allCases) { effort in
                    let isSelected = selectedEfforts.contains(effort)

                    Button {
                        if isSelected {
                            selectedEfforts.remove(effort)
                        } else {
                            selectedEfforts.insert(effort)
                        }
                    } label: {
                        Label(
                            effort.title,
                            systemImage: isSelected ? "checkmark.circle.fill" : effort.iconName
                        )
                    }
                }
            }
        } label: {
            Label("Filter", systemImage: "line.3.horizontal.decrease.circle")
        }
    }

    private var themeMenu: some View {
        Menu {
            Picker("Appearance", selection: Binding(
                get: { selectedThemeOption },
                set: { selectedThemeOption = $0 }
            )) {
                ForEach(ThemeOption.allCases) { option in
                    Label(option.title, systemImage: option.iconName)
                        .tag(option)
                }
            }
        } label: {
            Label("Appearance", systemImage: selectedThemeOption.iconName)
        }
    }

    private var locationToolbarButton: some View {
        Button {
            centerOnUserLocation()
        } label: {
            Label("My Location", systemImage: locationManager.userLocation == nil ? "location" : "location.fill")
        }
    }

    private func refreshLocalAdventures() {
        if let userLocation = locationManager.userLocation {
            fetchAdventuresNearUser(userLocation, force: true)
        } else {
            locationManager.requestLocation()
            localAdventureMessage = "Waiting for your location to find nearby micro adventures."
        }
    }

    private func focusInitialRegion() {
        guard let firstAdventure = adventures.first else { return }
        focus(on: firstAdventure, span: 0.08)
    }

    private func focusRandomAdventure() {
        guard let randomAdventure = filteredAdventures.randomElement() else { return }
        selectedAdventureID = randomAdventure.id
        focus(on: randomAdventure, span: 0.025)
    }

    private func centerOnUserLocation() {
        if let coordinate = locationManager.userLocation?.coordinate {
            let region = MKCoordinateRegion(
                center: coordinate,
                span: MKCoordinateSpan(latitudeDelta: 0.025, longitudeDelta: 0.025)
            )

            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                position = .region(region)
            }

            refreshLocalAdventures()
        } else {
            locationManager.requestLocation()
        }
    }

    private func fetchAdventuresNearUser(_ location: CLLocation, force: Bool = false) {
        if let lastSearchedLocation, !force, location.distance(from: lastSearchedLocation) < 500 {
            return
        }

        lastSearchedLocation = location
        isLoadingLocalAdventures = true
        localAdventureMessage = "Finding micro adventures near you..."
        centerMap(on: location.coordinate, span: 0.08)

        Task {
            do {
                let localAdventures = try await AdventureSearchService.adventures(near: location)

                await MainActor.run {
                    isLoadingLocalAdventures = false

                    if localAdventures.isEmpty {
                        localAdventureMessage = "No nearby places found. Try again from another area."
                    } else {
                        adventures = localAdventures
                        selectedAdventureID = localAdventures.first?.id
                        selectedCategories = Set(Category.allCases)
                        selectedEfforts = Set(Effort.allCases)
                        showingCompletedOnly = false
                        localAdventureMessage = "Found \(localAdventures.count) micro adventures near your current location."

                        if let firstAdventure = localAdventures.first {
                            focus(on: firstAdventure, span: 0.035)
                        }
                    }
                }
            } catch {
                await MainActor.run {
                    isLoadingLocalAdventures = false
                    localAdventureMessage = "Could not fetch nearby adventures: \(error.localizedDescription)"
                }
            }
        }
    }

    private func focus(on adventure: Adventure, span: CLLocationDegrees) {
        centerMap(on: adventure.coordinate, span: span)
    }

    private func centerMap(on coordinate: CLLocationCoordinate2D, span: CLLocationDegrees) {
        let region = MKCoordinateRegion(
            center: coordinate,
            span: MKCoordinateSpan(latitudeDelta: span, longitudeDelta: span)
        )

        withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
            position = .region(region)
        }
    }

    private func toggleCompleted(for adventure: Adventure) {
        guard let index = adventures.firstIndex(where: { $0.id == adventure.id }) else { return }
        adventures[index].isCompleted.toggle()
    }
}

// MARK: - Supporting Views

private struct MapMarkerView: View {
    let adventure: Adventure
    let isSelected: Bool

    var body: some View {
        VStack(spacing: 4) {
            ZStack(alignment: .topTrailing) {
                Image(systemName: adventure.category.iconName)
                    .font(.system(size: isSelected ? 22 : 18, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: isSelected ? 48 : 40, height: isSelected ? 48 : 40)
                    .background(adventure.category.tint.gradient)
                    .clipShape(Circle())
                    .shadow(color: adventure.category.tint.opacity(0.35), radius: 10, y: 5)

                if adventure.isCompleted {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.caption)
                        .foregroundStyle(.white, .green)
                        .background(Circle().fill(.white))
                        .offset(x: 2, y: -2)
                }
            }

            Text(adventure.title)
                .font(.caption2.weight(.semibold))
                .lineLimit(1)
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .background(.regularMaterial)
                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
        }
        .scaleEffect(isSelected ? 1.06 : 1)
    }
}

private struct LaunchAnimationView: View {
    let onComplete: () -> Void

    @State private var markerOffset = CGSize(width: -120, height: 90)
    @State private var markerScale = 0.7
    @State private var markerRotation = -18.0
    @State private var ringScale = 0.2
    @State private var ringOpacity = 0.95
    @State private var routeProgress = 0.0
    @State private var titleOpacity = 0.0
    @State private var viewOpacity = 1.0

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color.black.opacity(0.88),
                    Color.blue.opacity(0.76),
                    Color.green.opacity(0.58)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            VStack(spacing: 22) {
                ZStack {
                    Circle()
                        .stroke(.white.opacity(ringOpacity), lineWidth: 2)
                        .frame(width: 132, height: 132)
                        .scaleEffect(ringScale)

                    Circle()
                        .stroke(.white.opacity(ringOpacity * 0.55), lineWidth: 1)
                        .frame(width: 210, height: 210)
                        .scaleEffect(ringScale)

                    RouteShape()
                        .trim(from: 0, to: routeProgress)
                        .stroke(.white.opacity(0.72), style: StrokeStyle(lineWidth: 4, lineCap: .round, lineJoin: .round))
                        .frame(width: 230, height: 150)

                    Image(systemName: "location.north.circle.fill")
                        .font(.system(size: 68, weight: .bold))
                        .foregroundStyle(.white, .blue)
                        .shadow(color: .black.opacity(0.25), radius: 18, y: 10)
                        .scaleEffect(markerScale)
                        .rotationEffect(.degrees(markerRotation))
                        .offset(markerOffset)
                }
                .frame(width: 260, height: 220)

                VStack(spacing: 6) {
                    Text("Adventure Atlas")
                        .font(.title.bold())

                    Text("Locking GPS and finding nearby micro adventures")
                        .font(.subheadline)
                        .foregroundStyle(.white.opacity(0.78))
                }
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .opacity(titleOpacity)
                .padding(.horizontal, 28)
            }
        }
        .opacity(viewOpacity)
        .task {
            runAnimation()
        }
    }

    private func runAnimation() {
        withAnimation(.easeOut(duration: 0.18)) {
            titleOpacity = 1
            markerScale = 1.06
            ringScale = 0.85
        }

        withAnimation(.easeInOut(duration: 0.46)) {
            markerOffset = CGSize(width: 92, height: -48)
            markerRotation = 22
            routeProgress = 0.45
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.46) {
            withAnimation(.interpolatingSpring(stiffness: 280, damping: 12)) {
                markerOffset = CGSize(width: -12, height: -82)
                markerScale = 1.2
                markerRotation = -6
                routeProgress = 0.78
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.82) {
            withAnimation(.interpolatingSpring(stiffness: 340, damping: 10)) {
                markerOffset = .zero
                markerScale = 1
                markerRotation = 0
                routeProgress = 1
                ringScale = 1.15
                ringOpacity = 0.18
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.28) {
            withAnimation(.easeInOut(duration: 0.32)) {
                viewOpacity = 0
                titleOpacity = 0
                markerScale = 0.88
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 1.62) {
            onComplete()
        }
    }
}

private struct RouteShape: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX + 18, y: rect.maxY - 24))
        path.addCurve(
            to: CGPoint(x: rect.midX + 6, y: rect.midY - 36),
            control1: CGPoint(x: rect.minX + 60, y: rect.minY + 110),
            control2: CGPoint(x: rect.midX - 58, y: rect.minY + 12)
        )
        path.addCurve(
            to: CGPoint(x: rect.maxX - 22, y: rect.midY + 46),
            control1: CGPoint(x: rect.midX + 76, y: rect.minY - 4),
            control2: CGPoint(x: rect.maxX - 64, y: rect.midY + 58)
        )
        return path
    }
}

private struct AdventureCard: View {
    let adventure: Adventure
    let isSelected: Bool
    let onSelect: () -> Void
    let onToggleCompleted: () -> Void

    var body: some View {
        Button(action: onSelect) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    Image(systemName: adventure.category.iconName)
                        .foregroundStyle(.white)
                        .frame(width: 38, height: 38)
                        .background(adventure.category.tint.gradient)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))

                    Spacer()

                    Label(String(format: "%.1f", adventure.rating), systemImage: "star.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(.yellow)

                    Button(action: onToggleCompleted) {
                        Image(systemName: adventure.isCompleted ? "checkmark.circle.fill" : "circle")
                            .font(.title3)
                            .foregroundStyle(adventure.isCompleted ? .green : .secondary)
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: 4) {
                    Text(adventure.title)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.primary)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(adventure.locationName)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer(minLength: 0)

                HStack(spacing: 8) {
                    MetricPill(iconName: "clock", text: adventure.durationText)
                    MetricPill(iconName: "location", text: adventure.distanceText)
                }
            }
            .padding(14)
            .frame(width: 236, height: 176, alignment: .topLeading)
            .background(cardBackground)
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(isSelected ? adventure.category.tint : .clear, lineWidth: 2)
            }
            .shadow(color: .black.opacity(isSelected ? 0.16 : 0.06), radius: isSelected ? 12 : 6, y: 5)
        }
        .buttonStyle(.plain)
    }

    private var cardBackground: some ShapeStyle {
        if isSelected {
            return AnyShapeStyle(adventure.category.tint.opacity(0.18))
        }

        return AnyShapeStyle(.regularMaterial)
    }
}

private struct IconActionButton: View {
    let systemImage: String
    let tint: Color
    var isDisabled = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.system(size: 15, weight: .semibold))
                .frame(width: 34, height: 34)
        }
        .buttonStyle(.plain)
        .foregroundStyle(tint)
        .background(tint.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.5 : 1)
    }
}

private struct StatusDot: View {
    let color: Color

    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 8, height: 8)
            .shadow(color: color.opacity(0.45), radius: 4)
    }
}

private struct StatusBanner: View {
    let iconName: String
    let text: String
    let tint: Color

    var body: some View {
        Label(text, systemImage: iconName)
            .font(.caption)
            .foregroundStyle(.primary)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(10)
            .background(tint.opacity(0.12))
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

private struct AdventureDetailView: View {
    let adventure: Adventure
    let onToggleCompleted: () -> Void
    let onFocusMap: () -> Void

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header
                    metricsGrid

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Plan")
                            .font(.headline)

                        Text(adventure.description)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        Text("Highlights")
                            .font(.headline)

                        ForEach(adventure.highlights, id: \.self) { highlight in
                            Label(highlight, systemImage: "sparkle")
                                .font(.subheadline)
                        }
                    }
                }
                .padding()
            }
            .navigationTitle(adventure.title)
#if os(iOS)
            .navigationBarTitleDisplayMode(.inline)
#endif
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button(action: onToggleCompleted) {
                        Image(systemName: adventure.isCompleted ? "checkmark.circle.fill" : "checkmark.circle")
                    }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button(action: onFocusMap) {
                    Label("Focus on Map", systemImage: "location.fill")
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .padding()
                .background(.regularMaterial)
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Label(adventure.category.title, systemImage: adventure.category.iconName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(adventure.category.tint)

                Spacer()

                Label(String(format: "%.1f", adventure.rating), systemImage: "star.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.yellow)
            }

            Text(adventure.locationName)
                .font(.title2.weight(.bold))

            Label("Best around \(adventure.bestTime)", systemImage: "sun.max.fill")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .padding()
        .background(adventure.category.tint.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var metricsGrid: some View {
        Grid(alignment: .leading, horizontalSpacing: 12, verticalSpacing: 12) {
            GridRow {
                MetricTile(title: "Duration", value: adventure.durationText, iconName: "clock.fill")
                MetricTile(title: "Distance", value: adventure.distanceText, iconName: "point.topleft.down.curvedto.point.bottomright.up")
            }

            GridRow {
                MetricTile(title: "Effort", value: adventure.effort.title, iconName: adventure.effort.iconName)
                MetricTile(title: "Status", value: adventure.isCompleted ? "Done" : "Open", iconName: adventure.isCompleted ? "checkmark.circle.fill" : "circle")
            }
        }
    }
}

private struct MetricTile: View {
    let title: String
    let value: String
    let iconName: String

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: iconName)
                .foregroundStyle(Color.accentColor)
                .frame(width: 28, height: 28)
                .background(.tint.opacity(0.12))
                .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)

                Text(value)
                    .font(.subheadline.weight(.semibold))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.secondary.opacity(0.12))
        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct MetricPill: View {
    let iconName: String
    let text: String

    var body: some View {
        Label(text, systemImage: iconName)
            .font(.caption.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
            .background(.thinMaterial)
            .clipShape(Capsule())
    }
}

private struct ProgressRing: View {
    let progress: Double

    var body: some View {
        ZStack {
            Circle()
                .stroke(.secondary.opacity(0.18), lineWidth: 6)

            Circle()
                .trim(from: 0, to: min(max(progress, 0), 1))
                .stroke(.green, style: StrokeStyle(lineWidth: 6, lineCap: .round))
                .rotationEffect(.degrees(-90))

            Text("\(Int(progress * 100))%")
                .font(.caption2.weight(.bold))
        }
    }
}

// MARK: - Preview

#Preview {
    ContentView()
}
