import StillBitCore
import StillBitDesign
import SwiftUI
import UIKit

/// One bundled Unsplash photo (free Unsplash License), shown at a matching time of day.
struct BackdropPhoto: Sendable {
    let asset: String
    let slot: DaySlot
    let photographer: String
}

enum BackdropCatalog {
    /// Photos from Unsplash (free Unsplash License), in Assets.xcassets/Backdrops.
    static let photos: [BackdropPhoto] = [
        BackdropPhoto(asset: "backdrop-morning-1", slot: .morning, photographer: "G"),
        BackdropPhoto(asset: "backdrop-morning-2", slot: .morning, photographer: "Colin Watts"),
        BackdropPhoto(asset: "backdrop-morning-3", slot: .morning, photographer: "Pascal Debrunner"),
        BackdropPhoto(asset: "backdrop-morning-4", slot: .morning, photographer: "Jaakko Kemppainen"),
        BackdropPhoto(asset: "backdrop-day-1", slot: .day, photographer: "Lucas van Oort"),
        BackdropPhoto(asset: "backdrop-day-2", slot: .day, photographer: "Daniel Rauber"),
        BackdropPhoto(asset: "backdrop-day-3", slot: .day, photographer: "Timothy Black"),
        BackdropPhoto(asset: "backdrop-evening-1", slot: .evening, photographer: "Ahmet Yüksek"),
        BackdropPhoto(asset: "backdrop-evening-2", slot: .evening, photographer: "Abigail Ducote"),
        BackdropPhoto(asset: "backdrop-night-1", slot: .night, photographer: "Sam Burrough"),
        BackdropPhoto(asset: "backdrop-night-2", slot: .night, photographer: "Kenny"),
    ]

    /// Unique photographer names, for the credits.
    static var photographers: [String] {
        var seen = Set<String>()
        return photos.map(\.photographer).filter { seen.insert($0).inserted }
    }

    static func photo(for date: Date, calendar: Calendar = .current) -> BackdropPhoto? {
        let slot = DaySlot.at(date, calendar: calendar)
        let matching = photos.filter { $0.slot == slot }
        return DaySlot.dailyPick(matching.isEmpty ? photos : matching, on: date, calendar: calendar)
    }
}

/// Full-screen nature photo for the time of day, darkened for legible white text.
/// Falls back to a cool gradient when no photo is bundled.
struct Backdrop: View {
    var date: Date = .now

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if let photo = BackdropCatalog.photo(for: date), let image = UIImage(named: photo.asset) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: geo.size.width, height: geo.size.height)
                        .clipped()
                } else {
                    fallback(for: DaySlot.at(date, calendar: .current))
                }
                // Scrim: keeps text at 4.5:1 or better over any photo.
                LinearGradient(stops: [
                    .init(color: .black.opacity(0.35), location: 0),
                    .init(color: .black.opacity(0.20), location: 0.35),
                    .init(color: .black.opacity(0.55), location: 0.75),
                    .init(color: .black.opacity(0.75), location: 1),
                ], startPoint: .top, endPoint: .bottom)
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }

    private func fallback(for slot: DaySlot) -> some View {
        let top: Color = switch slot {
        case .morning: Color(light: 0x4A5D70, dark: 0x4A5D70)   // fog blue
        case .day: Color(light: 0x355246, dark: 0x355246)       // forest
        case .evening: Color(light: 0x5A4F6E, dark: 0x5A4F6E)   // dusk violet
        case .night: Color(light: 0x1B2638, dark: 0x1B2638)     // night lake
        }
        return LinearGradient(colors: [top, Color(light: 0x0B0D10, dark: 0x0B0D10)], startPoint: .top, endPoint: .bottom)
    }
}

extension View {
    /// Places the view on the time-of-day photo, in dark appearance (white text on the photo).
    /// `textScrim` adds a darker fade over the upper part, for screens that are mostly text.
    func onBackdrop(textScrim: Bool = false) -> some View {
        background {
            ZStack {
                Backdrop()
                if textScrim { TextScrim() }
            }
        }
        .environment(\.colorScheme, .dark)
    }
}

/// Extra dark fade where text sits (the backdrop already darkens the bottom).
private struct TextScrim: View {
    var body: some View {
        LinearGradient(stops: [
            .init(color: .black.opacity(0.5), location: 0),
            .init(color: .black.opacity(0.4), location: 0.55),
            .init(color: .black.opacity(0), location: 0.9),
        ], startPoint: .top, endPoint: .bottom)
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

enum Greeting {
    static func text(for date: Date = .now) -> LocalizedStringKey {
        switch DaySlot.at(date, calendar: .current) {
        case .morning: "Good morning"
        case .day: "Good afternoon"
        case .evening, .night: "Good evening"
        }
    }
}
