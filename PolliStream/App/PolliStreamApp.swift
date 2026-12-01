import Observation
import SwiftUI

@main
struct PolliStreamApp: App {
    @State private var sessions = SessionStore()
    @State private var settings = SettingsStore()
    @State private var library = LibraryStore()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(sessions)
                .environment(settings)
                .environment(library)
                .environment(\.theme, Theme.make(settings.palette))
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @Environment(SessionStore.self) private var sessions

    var body: some View {
        if let credentials = sessions.active {
            AppShell(credentials: credentials)
                .id(credentials.id)
        } else {
            LoginView()
        }
    }
}

// MARK: - Secciones

enum AppSection: String, CaseIterable, Identifiable, Hashable {
    case home, movies, series, live, profile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .home: return "Inicio"
        case .movies: return "Películas"
        case .series: return "Series"
        case .live: return "En vivo"
        case .profile: return "Perfil"
        }
    }

    var icon: String {
        switch self {
        case .home: return "house.fill"
        case .movies: return "film.fill"
        case .series: return "rectangle.stack.fill"
        case .live: return "tv.fill"
        case .profile: return "person.crop.circle.fill"
        }
    }
}

@MainActor
@Observable
final class PlaybackPresenter {
    var item: PlaybackItem?

    func play(_ item: PlaybackItem) {
        self.item = item
    }
}

// MARK: - Shell

struct AppShell: View {
    let credentials: XtreamCredentials

    @Environment(\.theme) private var theme
    @Environment(\.horizontalSizeClass) private var sizeClass

    @State private var catalog: CatalogStore
    @State private var playback = PlaybackPresenter()
    @State private var section: AppSection = .home

    init(credentials: XtreamCredentials) {
        self.credentials = credentials
        _catalog = State(initialValue: CatalogStore(credentials: credentials))
    }

    var body: some View {
        @Bindable var playback = playback

        Group {
            if sizeClass == .compact {
                phoneLayout
            } else {
                padLayout
            }
        }
        .environment(catalog)
        .environment(playback)
        .tint(theme.accent)
        .background(theme.background.ignoresSafeArea())
        .fullScreenCover(item: $playback.item) { item in
            PlayerScreen(item: item)
        }
        .task {
            await catalog.loadTaxonomy()
        }
    }

    // MARK: iPhone

    private var phoneLayout: some View {
        TabView(selection: $section) {
            tab(.home) { HomeView(onSeeAll: { section = $0 }) }
            tab(.movies) { BrowseView(kind: .movie) }
            tab(.series) { BrowseView(kind: .series) }
            tab(.live) { LiveView() }
            tab(.profile) { ProfileView() }
        }
    }

    private func tab<Content: View>(
        _ value: AppSection,
        @ViewBuilder content: () -> Content
    ) -> some View {
        NavigationStack {
            content()
                .navigationDestination(for: Route.self) { route in
                    RouteDestination(route: route)
                }
        }
        .tabItem {
            Label(value.title, systemImage: value.icon)
        }
        .tag(value)
    }

    // MARK: iPad

    private var padLayout: some View {
        NavigationStack {
            sectionContent
                .safeAreaInset(edge: .top, spacing: 0) {
                    TopNavigationBar(section: $section)
                        .padding(.horizontal, 24)
                        .padding(.vertical, 8)
                        .background(theme.background)
                }
                .navigationDestination(for: Route.self) { route in
                    RouteDestination(route: route)
                }
        }
    }

    @ViewBuilder
    private var sectionContent: some View {
        switch section {
        case .home: HomeView(onSeeAll: { section = $0 })
        case .movies: BrowseView(kind: .movie)
        case .series: BrowseView(kind: .series)
        case .live: LiveView()
        case .profile: ProfileView()
        }
    }
}

// MARK: - Barra superior de iPad

struct TopNavigationBar: View {
    @Binding var section: AppSection

    @Environment(\.theme) private var theme

    var body: some View {
        HStack(spacing: 18) {
            BrandLockup()

            Spacer(minLength: 12)

            HStack(spacing: 4) {
                ForEach(AppSection.allCases.filter { $0 != .profile }) { item in
                    Button {
                        section = item
                    } label: {
                        Text(item.title)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(section == item ? theme.onAccent : theme.text)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 8)
                            .background(
                                section == item ? theme.accent : .clear,
                                in: Capsule()
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(4)
            .background(theme.surface, in: Capsule())

            Spacer(minLength: 12)

            NavigationLink(value: Route.search) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(theme.text)
                    .frame(width: 38, height: 38)
                    .background(theme.surface, in: Circle())
            }
            .buttonStyle(.plain)

            Button {
                section = .profile
            } label: {
                Image(systemName: "person.fill")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(theme.onAccent)
                    .frame(width: 38, height: 38)
                    .background(theme.accent, in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Perfil")
        }
    }
}

// MARK: - Rutas

struct RouteDestination: View {
    let route: Route

    @ViewBuilder
    var body: some View {
        switch route {
        case .movie(let movie):
            TitleDetailView(kind: .movie(movie))
        case .series(let series):
            TitleDetailView(kind: .series(series))
        case .live(let channel):
            LiveChannelDetailView(channel: channel)
        case .search:
            SearchView()
        }
    }
}
