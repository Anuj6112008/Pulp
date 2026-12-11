//! audius — BEX content-resolver plugin for Pulp
//!
//! Streams free, open music from Audius (https://audius.co).
//!
//! - Home sections: Trending, Underground Rising, Popular Playlists
//! - Search: tracks, artists (users) and playlists
//! - Streams: full-length tracks via Audius' public `/stream` endpoint
//!   (mpv follows the 302 redirect to the creator node)
//!
//! All HTTP calls go through `bex_core::resolver::ext::http`.

use bex_core::resolver::{
    data_source::{
        AlbumDetails, ArtistDetails, Guest as DataSourceGuest, PagedAlbums, PagedMediaItems,
        PagedTracks, PlaylistDetails, Quality, SearchFilter, StreamSource,
    },
    discovery::{Guest as DiscoveryGuest, Section, SectionType},
    ext::http,
    types::{
        AlbumSummary, Artwork, ArtistSummary, ImageLayout, MediaItem, MediaSegment, PlaylistSummary,
        Track,
    },
};
use serde_json::Value;

/// Audius discovery provider (public API, no auth required).
const API: &str = "https://discoveryprovider.audius.co/v1";
/// Page size shared by every paginated endpoint.
const PAGE: u64 = 20;

struct Component;

// ── JSON helpers ────────────────────────────────────────────────────────────

fn get_json(url: &str) -> Result<Value, String> {
    let res = http::get(url).send().map_err(|e| e.to_string())?;
    if res.status < 200 || res.status >= 300 {
        return Err(format!("HTTP {} from {}", res.status, url));
    }
    let body = String::from_utf8(res.body).map_err(|e| e.to_string())?;
    serde_json::from_str(&body).map_err(|e| e.to_string())
}

fn enc(text: &str) -> String {
    urlencoding::encode(text).into_owned()
}

fn field(v: &Value, key: &str) -> Option<String> {
    v.get(key)
        .and_then(|x| x.as_str())
        .map(|x| x.to_string())
        .filter(|x| !x.is_empty())
}

/// Audius list responses wrap arrays in `data`.
fn arr(v: &Value) -> Vec<Value> {
    v.get("data")
        .and_then(|d| d.as_array())
        .cloned()
        .unwrap_or_default()
}

/// Returns the next offset token when a full page came back.
fn next_offset(count: usize, offset: u64) -> Option<String> {
    if count as u64 >= PAGE {
        Some((offset + PAGE).to_string())
    } else {
        None
    }
}

// ── Audius JSON → WIT types ────────────────────────────────────────────────

fn placeholder_art() -> Artwork {
    Artwork {
        url: String::new(),
        url_low: None,
        url_high: None,
        layout: ImageLayout::Square,
    }
}

/// Maps Audius artwork objects (`{"150x150": …, "480x480": …, "1000x1000": …}`).
fn artwork_of(v: &Value) -> Option<Artwork> {
    let high = field(v, "1000x1000");
    let mid = field(v, "480x480");
    let low = field(v, "150x150");
    let url = mid
        .clone()
        .or_else(|| high.clone())
        .or_else(|| low.clone())?;
    Some(Artwork {
        url,
        url_low: low,
        url_high: high,
        layout: ImageLayout::Square,
    })
}

fn artist_from(u: &Value) -> ArtistSummary {
    let handle = field(u, "handle");
    ArtistSummary {
        id: field(u, "id").unwrap_or_default(),
        name: field(u, "name")
            .or_else(|| handle.clone())
            .unwrap_or_else(|| "Unknown artist".to_string()),
        thumbnail: artwork_of(&u["profile_picture"]),
        subtitle: handle.as_ref().map(|h| format!("@{}", h)),
        url: handle.map(|h| format!("https://audius.co/{}", h)),
    }
}

fn track_from(t: &Value) -> Track {
    let user = &t["user"];
    let permalink = field(t, "permalink").or_else(|| {
        match (field(user, "handle"), field(t, "slug")) {
            (Some(handle), Some(slug)) => Some(format!("https://audius.co/{}/{}", handle, slug)),
            _ => None,
        }
    });

    Track {
        id: field(t, "id").unwrap_or_default(),
        title: field(t, "title").unwrap_or_else(|| "Unknown track".to_string()),
        artists: vec![artist_from(user)],
        album: None,
        duration_ms: t
            .get("duration")
            .and_then(|d| d.as_u64())
            .map(|d| d * 1000),
        thumbnail: artwork_of(&t["artwork"])
            .or_else(|| artwork_of(&user["profile_picture"]))
            .unwrap_or_else(placeholder_art),
        url: permalink,
        is_explicit: t
            .get("is_explicit")
            .and_then(|e| e.as_bool())
            .unwrap_or(false),
        lyrics: None,
    }
}

fn playlist_from(p: &Value) -> PlaylistSummary {
    let user = &p["user"];
    let permalink = field(p, "permalink").or_else(|| {
        match (field(user, "handle"), field(p, "slug")) {
            (Some(handle), Some(slug)) => Some(format!("https://audius.co/{}/{}", handle, slug)),
            _ => None,
        }
    });

    PlaylistSummary {
        id: field(p, "id").unwrap_or_default(),
        title: field(p, "title").unwrap_or_else(|| "Untitled playlist".to_string()),
        owner: field(user, "name"),
        thumbnail: artwork_of(&p["artwork"])
            .or_else(|| artwork_of(&user["profile_picture"]))
            .unwrap_or_else(placeholder_art),
        url: permalink,
    }
}

/// Audius releases albums as playlists flagged `is_album`.
fn album_from(p: &Value) -> AlbumSummary {
    let user = &p["user"];
    AlbumSummary {
        id: field(p, "id").unwrap_or_default(),
        title: field(p, "title").unwrap_or_else(|| "Untitled".to_string()),
        artists: vec![artist_from(user)],
        thumbnail: artwork_of(&p["artwork"]),
        subtitle: field(p, "description"),
        year: field(p, "release_date")
            .and_then(|d| d.get(..4).and_then(|y| y.parse().ok())),
        url: field(p, "permalink").map(|perm| format!("https://audius.co{}", perm)),
    }
}

// ── Discovery (home feed) ──────────────────────────────────────────────────

fn section_tracks(id: &str, title: &str, path: &str) -> Result<Section, String> {
    let v = get_json(&format!("{}{}?limit={}", API, path, PAGE))?;
    let items: Vec<MediaItem> = arr(&v)
        .iter()
        .map(|t| MediaItem::Track(track_from(t)))
        .collect();
    if items.is_empty() {
        return Err(format!("section {} is empty", id));
    }
    Ok(Section {
        id: id.to_string(),
        title: title.to_string(),
        subtitle: None,
        card_type: SectionType::Carousel,
        items,
        more_link: Some(PAGE.to_string()),
    })
}

fn section_playlists(id: &str, title: &str, path: &str) -> Result<Section, String> {
    let v = get_json(&format!("{}{}?limit={}", API, path, PAGE))?;
    let items: Vec<MediaItem> = arr(&v)
        .iter()
        .map(|p| MediaItem::Playlist(playlist_from(p)))
        .collect();
    if items.is_empty() {
        return Err(format!("section {} is empty", id));
    }
    Ok(Section {
        id: id.to_string(),
        title: title.to_string(),
        subtitle: None,
        card_type: SectionType::Grid,
        items,
        more_link: Some(PAGE.to_string()),
    })
}

impl DiscoveryGuest for Component {
    fn get_home_sections() -> Result<Vec<Section>, String> {
        // Best-effort: keep whichever sections succeed so one flaky
        // endpoint doesn't blank out the whole home feed.
        let mut sections = Vec::new();
        let mut last_err: Option<String> = None;

        for result in [
            section_tracks("trending", "Trending on Audius", "/tracks/trending"),
            section_tracks(
                "underground",
                "Underground Rising",
                "/tracks/trending/underground",
            ),
            section_playlists("playlists", "Popular Playlists", "/playlists/trending"),
        ] {
            match result {
                Ok(section) => sections.push(section),
                Err(err) => last_err = Some(err),
            }
        }

        if sections.is_empty() {
            Err(last_err.unwrap_or_else(|| "no sections available".to_string()))
        } else {
            Ok(sections)
        }
    }

    fn load_more(section_id: String, page_token: String) -> Result<Vec<MediaItem>, String> {
        let offset: u64 = page_token.parse().unwrap_or(PAGE);
        let path = match section_id.as_str() {
            "trending" => "/tracks/trending",
            "underground" => "/tracks/trending/underground",
            "playlists" => "/playlists/trending",
            other => return Err(format!("unknown section: {}", other)),
        };
        let v = get_json(&format!("{}{}?limit={}&offset={}", API, path, PAGE, offset))?;
        Ok(arr(&v)
            .iter()
            .map(|x| {
                if section_id == "playlists" {
                    MediaItem::Playlist(playlist_from(x))
                } else {
                    MediaItem::Track(track_from(x))
                }
            })
            .collect())
    }
}

// ── Data source (search, details, streams) ─────────────────────────────────

fn playlist_tracks_page(id: &str, offset: u64) -> Result<PagedTracks, String> {
    let v = get_json(&format!(
        "{}/playlists/{}/tracks?limit={}&offset={}",
        API,
        enc(id),
        PAGE,
        offset
    ))?;
    let data = arr(&v);
    let items = data.iter().map(|t| track_from(t)).collect();
    Ok(PagedTracks {
        items,
        next_page_token: next_offset(data.len(), offset),
    })
}

impl DataSourceGuest for Component {
    fn get_track_details(id: String) -> Result<Track, String> {
        let v = get_json(&format!("{}/tracks/{}", API, enc(&id)))?;
        let t = v
            .get("data")
            .filter(|d| !d.is_null())
            .ok_or("track not found")?;
        Ok(track_from(t))
    }

    fn get_album_details(id: String) -> Result<AlbumDetails, String> {
        // Audius has no albums — releases live as playlists (see album_from).
        Err(format!("Audius does not provide albums (id {})", id))
    }

    fn more_album_tracks(_id: String, _page_token: String) -> Result<PagedTracks, String> {
        Ok(PagedTracks {
            items: vec![],
            next_page_token: None,
        })
    }

    fn get_artist_details(id: String) -> Result<ArtistDetails, String> {
        let v = get_json(&format!("{}/users/{}", API, enc(&id)))?;
        let u = v
            .get("data")
            .filter(|d| !d.is_null())
            .ok_or("artist not found")?;
        let summary = artist_from(u);
        let description = field(u, "bio");

        let top = get_json(&format!("{}/users/{}/tracks?limit=10", API, enc(&id)))?;
        let top_tracks: Vec<Track> = arr(&top).iter().map(|t| track_from(t)).collect();

        let albums_json = get_json(&format!(
            "{}/users/{}/playlists?limit={}",
            API,
            enc(&id),
            PAGE
        ))?;
        let albums: Vec<AlbumSummary> = arr(&albums_json)
            .iter()
            .filter(|p| {
                p.get("is_album")
                    .and_then(|flag| flag.as_bool())
                    .unwrap_or(false)
            })
            .map(|p| album_from(p))
            .collect();

        Ok(ArtistDetails {
            summary,
            top_tracks,
            albums: PagedAlbums {
                items: albums,
                next_page_token: None,
            },
            related_artists: vec![],
            description,
        })
    }

    fn more_artist_albums(_id: String, _page_token: String) -> Result<PagedAlbums, String> {
        Ok(PagedAlbums {
            items: vec![],
            next_page_token: None,
        })
    }

    fn get_playlist_details(id: String) -> Result<PlaylistDetails, String> {
        let v = get_json(&format!("{}/playlists/{}", API, enc(&id)))?;
        let p = v
            .get("data")
            .filter(|d| !d.is_null())
            .ok_or("playlist not found")?;
        let summary = playlist_from(p);
        let description = field(p, "description");
        let tracks = playlist_tracks_page(&id, 0)?;
        Ok(PlaylistDetails {
            summary,
            tracks,
            description,
        })
    }

    fn more_playlist_tracks(id: String, page_token: String) -> Result<PagedTracks, String> {
        let offset = page_token.parse().unwrap_or(0);
        playlist_tracks_page(&id, offset)
    }

    fn get_streams(track_id: String) -> Result<Vec<StreamSource>, String> {
        if track_id.is_empty() {
            return Err("empty track id".to_string());
        }
        // The discovery provider answers 302 → signed creator-node URL;
        // mpv follows redirects on its own.
        Ok(vec![StreamSource {
            url: format!("{}/tracks/{}/stream", API, enc(&track_id)),
            quality: Quality::High,
            format: "mp3".to_string(),
            headers: None,
            expires_at: None,
        }])
    }

    fn get_segments(_track_id: String) -> Result<Vec<MediaSegment>, String> {
        Ok(vec![])
    }

    fn search(
        query: String,
        filter: SearchFilter,
        page_token: Option<String>,
    ) -> Result<PagedMediaItems, String> {
        let offset: u64 = page_token.and_then(|t| t.parse().ok()).unwrap_or(0);
        let q = enc(&query);

        let (url, kind) = match filter {
            SearchFilter::Artist => (
                format!("{}/users/search?query={}&limit={}&offset={}", API, q, PAGE, offset),
                "artist",
            ),
            SearchFilter::Playlist => (
                format!(
                    "{}/playlists/search?query={}&limit={}&offset={}",
                    API, q, PAGE, offset
                ),
                "playlist",
            ),
            SearchFilter::Album => {
                // Audius does not index albums separately.
                return Ok(PagedMediaItems {
                    items: vec![],
                    next_page_token: None,
                });
            }
            SearchFilter::All | SearchFilter::Track => (
                format!(
                    "{}/tracks/search?query={}&limit={}&offset={}",
                    API, q, PAGE, offset
                ),
                "track",
            ),
        };

        let v = get_json(&url)?;
        let data = arr(&v);
        let items = data
            .iter()
            .map(|x| match kind {
                "artist" => MediaItem::Artist(artist_from(x)),
                "playlist" => MediaItem::Playlist(playlist_from(x)),
                _ => MediaItem::Track(track_from(x)),
            })
            .collect();

        Ok(PagedMediaItems {
            items,
            next_page_token: next_offset(data.len(), offset),
        })
    }

    fn get_radio_tracks(
        reference_id: String,
        page_token: Option<String>,
    ) -> Result<PagedTracks, String> {
        let offset: u64 = page_token.and_then(|t| t.parse().ok()).unwrap_or(0);
        // The app may hand us a plugin-scoped id — keep only the local part.
        let local = reference_id
            .split("::")
            .last()
            .unwrap_or(reference_id.as_str())
            .to_string();

        // Seed the radio with the reference track's genre; fall back to trending.
        let genre = get_json(&format!("{}/tracks/{}", API, enc(&local)))
            .ok()
            .and_then(|v| field(&v["data"], "genre"));

        let url = match genre {
            Some(genre) if !genre.is_empty() => format!(
                "{}/tracks/trending?genre={}&limit={}&offset={}",
                API,
                enc(&genre),
                PAGE,
                offset
            ),
            _ => format!("{}/tracks/trending?limit={}&offset={}", API, PAGE, offset),
        };

        let v = get_json(&url)?;
        let data = arr(&v);
        let items = data.iter().map(|t| track_from(t)).collect();
        Ok(PagedTracks {
            items,
            next_page_token: next_offset(data.len(), offset),
        })
    }
}

bex_core::export_resolver!(Component);
