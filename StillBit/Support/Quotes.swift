import Foundation
import StillBitCore

/// A short, sourced quote for the Today header. One per day, the same all day.
/// Only quotes with a known source: no misattributed internet sayings.
struct Quote: Sendable {
    let text: LocalizedStringResource
    let author: LocalizedStringResource
}

enum Quotes {
    static func today(_ date: Date = .now, calendar: Calendar = .current) -> Quote {
        DaySlot.dailyPick(all, on: date, calendar: calendar) ?? all[0]
    }

    static let all: [Quote] = [
        // Tao Te Ching, 64
        Quote(text: "The journey of a thousand miles begins with a single step.", author: "Lao Tzu"),
        // Seneca, On the Shortness of Life, 1
        Quote(text: "It is not that we have a short time to live, but that we waste a lot of it.", author: "Seneca"),
        // Annie Dillard, The Writing Life
        Quote(text: "How we spend our days is, of course, how we spend our lives.", author: "Annie Dillard"),
        // Simone Weil, letter to Joë Bousquet, 1942
        Quote(text: "Attention is the rarest and purest form of generosity.", author: "Simone Weil"),
        // Thoreau, Walden, ch. 2
        Quote(text: "Our life is frittered away by detail. Simplify, simplify.", author: "Henry David Thoreau"),
        // Pascal, Pensées, 139 (Brunschvicg)
        Quote(text: "All of humanity's unhappiness comes from one thing: not knowing how to stay quietly in a room.", author: "Blaise Pascal"),
        // Seneca, On the Shortness of Life, 2
        Quote(text: "Life is long, if you know how to use it.", author: "Seneca"),
        // Saint-Exupéry, The Little Prince, ch. 21
        Quote(text: "It is the time you spent on your rose that makes your rose so important.", author: "Antoine de Saint-Exupéry"),
        // William James, The Principles of Psychology, ch. 11
        Quote(text: "My experience is what I agree to attend to.", author: "William James"),
        // La Fontaine, The Hare and the Tortoise
        Quote(text: "There's no use running; you have to set off on time.", author: "Jean de La Fontaine"),
        // Anne Lamott, TED, 2017
        Quote(text: "Almost everything will work again if you unplug it for a few minutes, including you.", author: "Anne Lamott"),
        // Tao Te Ching, 33
        Quote(text: "Knowing others is intelligence. Knowing yourself is true wisdom.", author: "Lao Tzu"),
        // Camus, Return to Tipasa
        Quote(text: "In the depths of winter, I finally learned that within me there lay an invincible summer.", author: "Albert Camus"),
        // Seneca, Letters to Lucilius, 1
        Quote(text: "While we put off living, life speeds by.", author: "Seneca"),
        // Thoreau, Walden, ch. 2
        Quote(text: "I went to the woods because I wished to live deliberately.", author: "Henry David Thoreau"),
        // Voltaire, Candide, ch. 30
        Quote(text: "We must cultivate our garden.", author: "Voltaire"),
        // Benjamin Franklin, Poor Richard's Almanack, 1748
        Quote(text: "Lost time is never found again.", author: "Benjamin Franklin"),
        // Saint-Exupéry, The Little Prince, ch. 21
        Quote(text: "One sees clearly only with the heart. What is essential is invisible to the eye.", author: "Antoine de Saint-Exupéry"),
        // Boileau, The Art of Poetry, I
        Quote(text: "Make haste slowly, and without losing heart.", author: "Nicolas Boileau"),
        // John Lubbock, The Use of Life, ch. 10
        Quote(text: "Rest is not idleness.", author: "John Lubbock"),
        // Tao Te Ching, 46
        Quote(text: "Whoever knows that enough is enough will always have enough.", author: "Lao Tzu"),
        // Jim Elliot, journal
        Quote(text: "Wherever you are, be all there.", author: "Jim Elliot"),
        // Marcus Aurelius, Meditations, 2.5
        Quote(text: "Do each thing as if it were the last thing you do in your life.", author: "Marcus Aurelius"),
        // Saint-Exupéry, Wind, Sand and Stars, ch. 3
        Quote(text: "Perfection is reached not when there is nothing left to add, but when there is nothing left to take away.", author: "Antoine de Saint-Exupéry"),
        // Thoreau, journal, August 23, 1853
        Quote(text: "Live in each season as it passes; breathe the air, drink the drink, taste the fruit.", author: "Henry David Thoreau"),
    ]
}
