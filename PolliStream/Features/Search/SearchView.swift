import SwiftUI

struct SearchView: View {
    @Environment(\.theme) private var theme
    @Environment(\.horizontalSizeClass) private var sizeClass
    @Environment(CatalogStore.self) private var catalog

    @State private var query = ""

    private var results: (movies: [VodStream], series: [Series], live: [LiveStream]) {
        catalog.search(query: query)
    }

    private var hasResults: Bool {
        !results.movies.isEmpty || !results.series.isEmpty || !results.live.isEmpty
    }

    private var posterWidth: CGFloat { sizeClass == .compact ? 104 : 128 }

    private var columns: [GridItem] {
        [GridItem(.adaptive(minimum: posterWidth), spacing: 14, alignment: .top)]
    }

    private var channelColumns: [GridItem] {
        [GridItem(.adaptive(minimum: 104), spacing: 14, alignment: .top)]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                if query.count < 2 {
                    MessageState(
                        icon: "magnifyingglass",
                        title: "Busca en PolliStream",
                        message: "Escribe al menos 2 letras. La búsqueda recorre las categorías que ya abriste en esta sesión."
                    )
                } else if !hasResults {
                    MessageState(
                        icon: "questionmark.folder",
                        title: "Sin resultados para «\(query)»",
                        message: "Prueba con otra palabra o abre más categorías para ampliar la búsqueda."
                    )
                } else {
                    if !results.movies.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            heading("Películas")
                            LazyVGrid(columns: columns, alignment: .leading, spacing: 18) {
                                ForEach(results.movies) { movie in
                                    NavigationLink(value: Route.movie(movie)) {
                                        PosterCard(
                                            title: movie.name,
                                            posterURL: movie.posterURL,
                                            subtitle: movie.year,
                                            badge: movie.displayRating,
                                            width: posterWidth
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                    }

                    if !results.series.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            heading("Series")
                            LazyVGrid(columns: columns, alignment: .leading, spacing: 18) {
                                ForEach(results.series) { show in
                                    NavigationLink(value: Route.series(show)) {
                                        PosterCard(
                                            title: show.name,
                                            posterURL: show.coverURL,
                                            subtitle: show.year,
                                            badge: show.rating > 0 ? String(format: "%.1f", show.rating) : nil,
                                            width: posterWidth
                                        )
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                    }

                    if !results.live.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            heading("Canales")
                            LazyVGrid(columns: channelColumns, alignment: .leading, spacing: 16) {
                                ForEach(results.live) { channel in
                                    NavigationLink(value: Route.live(channel)) {
                                        ChannelTile(channel: channel, width: 104)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 20)
                        }
                    }
                }
            }
            .padding(.vertical, 12)
        }
        .background(theme.background.ignoresSafeArea())
        .navigationTitle("Buscar")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, prompt: "Películas, series o canales")
    }

    private func heading(_ title: String) -> some View {
        Text(title)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(theme.textSecondary)
            .padding(.horizontal, 20)
    }
}
