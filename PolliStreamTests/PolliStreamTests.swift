import XCTest
@testable import PolliStream

final class ModelsTests: XCTestCase {

    func testLiveStreamDecodesNumericIDsAsStrings() throws {
        let json = """
        [{"num":1,"name":"Demo HD","stream_id":767519,"stream_icon":"http:\\/\\/x.test\\/logo.png","epg_channel_id":null,"category_id":"905","tv_archive":0}]
        """.data(using: .utf8)!

        let items = try JSONDecoder().decode([LiveStream].self, from: json)

        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items[0].id, "767519")
        XCTAssertEqual(items[0].categoryID, "905")
        XCTAssertNil(items[0].epgChannelID)
        XCTAssertNotNil(items[0].iconURL)
        XCTAssertFalse(items[0].archive)
    }

    func testVodStreamUsesRatingFallback() throws {
        let json = """
        [{"stream_id":588659,"name":"El Karaoke (2022)","title":"El Karaoke","year":"2022","stream_icon":"","rating":0,"rating_5based":3.5,"category_id":"268","container_extension":"mp4","added":"1749720055"}]
        """.data(using: .utf8)!

        let items = try JSONDecoder().decode([VodStream].self, from: json)

        XCTAssertEqual(items[0].id, "588659")
        XCTAssertEqual(items[0].containerExtension, "mp4")
        XCTAssertEqual(items[0].rating, 7, accuracy: 0.001)
        XCTAssertEqual(items[0].year, "2022")
        XCTAssertNotNil(items[0].added)
    }

    func testCategoryClassification() {
        XCTAssertTrue(Category(id: "1", name: "ADULTOS XXX").isAdult)
        XCTAssertTrue(Category(id: "2", name: "CINE || +18").isAdult)
        XCTAssertFalse(Category(id: "3", name: "CINE || ACCION").isAdult)

        XCTAssertTrue(Category(id: "4", name: "---✨-PLATAFORMAS-✨---").isSeparator)
        XCTAssertFalse(Category(id: "5", name: "CINE || ACCION").isSeparator)
    }

    func testSeriesInfoNextEpisodeAcrossSeasons() throws {
        let json = """
        {"episodes":{"1":[{"id":101,"episode_num":2,"title":"Dos","container_extension":"mp4","season":1},{"id":100,"episode_num":1,"title":"Uno","container_extension":"mp4","season":1}],"2":[{"id":201,"episode_num":1,"title":"Tres","container_extension":"mp4","season":2}]}}
        """.data(using: .utf8)!

        let info = try JSONDecoder().decode(SeriesInfo.self, from: json)

        XCTAssertEqual(info.sortedSeasons.count, 2)
        XCTAssertEqual(info.sortedSeasons[0].id, 1)
        XCTAssertEqual(info.sortedSeasons[0].episodes.first?.id, "100")
        XCTAssertEqual(info.nextEpisode(after: "100")?.id, "101")
        XCTAssertEqual(info.nextEpisode(after: "101")?.id, "201")
        XCTAssertNil(info.nextEpisode(after: "201"))
    }

    func testLoginResponseActiveAndExpiry() throws {
        let json = """
        {"user_info":{"username":"demo","password":"x","message":"Welcome","auth":1,"status":"Active","exp_date":"1796147859","is_trial":"1","active_cons":0,"max_connections":"2","allowed_output_formats":["m3u8","ts"]},"server_info":{"url":"tuplay.online","port":"80","https_port":"443","server_protocol":"https"}}
        """.data(using: .utf8)!

        let response = try JSONDecoder().decode(LoginResponse.self, from: json)

        XCTAssertTrue(response.isActive)
        XCTAssertEqual(response.userInfo?.maxConnections, "2")
        XCTAssertEqual(response.userInfo?.allowedOutputFormats, ["m3u8", "ts"])
        XCTAssertNotNil(response.expiryDate)
    }
}

final class StreamingTests: XCTestCase {

    func testLiveURLs() {
        let credentials = XtreamCredentials(server: "tuplay.online:80", username: "u", password: "p")

        XCTAssertEqual(
            StreamURLBuilder.live(credentials, streamID: "12")?.absoluteString,
            "http://tuplay.online:80/live/u/p/12.m3u8"
        )
        XCTAssertEqual(
            StreamURLBuilder.live(credentials, streamID: "12", format: .ts)?.absoluteString,
            "http://tuplay.online:80/live/u/p/12.ts"
        )
    }

    func testMovieAndEpisodeURLs() {
        let credentials = XtreamCredentials(server: "http://tuplay.online:80/", username: "u", password: "p")

        XCTAssertEqual(
            StreamURLBuilder.movie(credentials, streamID: "9", containerExtension: "mkv")?.absoluteString,
            "http://tuplay.online:80/movie/u/p/9.mkv"
        )
        XCTAssertEqual(
            StreamURLBuilder.episode(credentials, episodeID: "55", containerExtension: "mp4")?.absoluteString,
            "http://tuplay.online:80/series/u/p/55.mp4"
        )
    }

    func testServerNormalization() {
        XCTAssertEqual(
            XtreamCredentials(server: "  tuplay.online:80/  ", username: " u ", password: "p").server,
            "http://tuplay.online:80"
        )
        XCTAssertEqual(
            XtreamCredentials(server: "https://panel.test/", username: "u", password: "p").server,
            "https://panel.test"
        )
        XCTAssertEqual(
            XtreamCredentials(server: "a", username: "u", password: "p").id,
            "u@http://a"
        )
    }

    func testPlaybackRouterPrefersAVPlayerAndFallsBackToVLC() {
        // AVPlayer primero, incluido MPEG-TS.
        XCTAssertEqual(PlaybackRouter.engine(for: URL(string: "http://a/live.m3u8")!), .avPlayer)
        XCTAssertEqual(PlaybackRouter.engine(for: URL(string: "http://a/movie.mp4")!), .avPlayer)
        XCTAssertEqual(PlaybackRouter.engine(for: URL(string: "http://a/live.ts")!), .avPlayer)
        XCTAssertEqual(PlaybackRouter.fileExtension(of: URL(string: "http://a/live.ts?q=720")!), "ts")

        let mkv = URL(string: "http://a/movie.mkv")!

        if PlaybackRouter.isVLCKitAvailable {
            // Con el pod instalado, MKV va directo a VLC y .ts puede caer a VLC.
            XCTAssertEqual(PlaybackRouter.engine(for: mkv), .vlc)
            XCTAssertNil(PlaybackRouter.fallbackEngine(for: mkv))
            XCTAssertEqual(PlaybackRouter.fallbackEngine(for: URL(string: "http://a/live.ts")!), .vlc)
        } else {
            // Sin pod, todo se intenta con AVPlayer y no hay respaldo.
            XCTAssertEqual(PlaybackRouter.engine(for: mkv), .avPlayer)
            XCTAssertNil(PlaybackRouter.fallbackEngine(for: mkv))
            XCTAssertNil(PlaybackRouter.fallbackEngine(for: URL(string: "http://a/live.ts")!))
        }
    }

    func testExtensionSanitization() {
        let credentials = XtreamCredentials(server: "http://a", username: "u", password: "p")
        XCTAssertEqual(
            StreamURLBuilder.movie(credentials, streamID: "1", containerExtension: "../mp4/")?.absoluteString,
            "http://a/movie/u/p/1.mp4"
        )
        XCTAssertEqual(
            StreamURLBuilder.movie(credentials, streamID: "2", containerExtension: "")?.absoluteString,
            "http://a/movie/u/p/2.mp4"
        )
    }
}
