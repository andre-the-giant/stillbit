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
        // Herbert Simon, Designing Organizations for an Information-Rich World, 1971
        Quote(text: "A wealth of information creates a poverty of attention.", author: "Herbert Simon"),
        // Montaigne, Essays III, 13
        Quote(text: "When I dance, I dance; when I sleep, I sleep.", author: "Michel de Montaigne"),
        // Marcus Aurelius, Meditations, 4.3
        Quote(text: "Nowhere can you find a quieter retreat than in your own soul.", author: "Marcus Aurelius"),
        // Pico Iyer, The Art of Stillness
        Quote(text: "In an age of speed, nothing could be more invigorating than going slow.", author: "Pico Iyer"),
        // Tao Te Ching, 15 (Feng & English)
        Quote(text: "Who can wait quietly while the mud settles?", author: "Lao Tzu"),
        // Mary Oliver, The Summer Day
        Quote(text: "Tell me, what is it you plan to do with your one wild and precious life?", author: "Mary Oliver"),
        // Epictetus, Enchiridion, 5
        Quote(text: "We are disturbed not by things, but by the views we take of them.", author: "Epictetus"),
        // Proust, The Captive
        Quote(text: "The only true voyage would be not to visit new landscapes, but to have other eyes.", author: "Marcel Proust"),
        // Thoreau, Walden, ch. 2
        Quote(text: "Time is but the stream I go a-fishing in.", author: "Henry David Thoreau"),
        // Horace, Odes, I, 11
        Quote(text: "Seize the day, and put as little trust as you can in tomorrow.", author: "Horace"),
        // Rilke, Letters to a Young Poet, 4
        Quote(text: "Be patient toward all that is unsolved in your heart.", author: "Rainer Maria Rilke"),
        // La Bruyère, Characters, Of Man
        Quote(text: "Those who make poor use of their time are the first to complain of its brevity.", author: "Jean de La Bruyère"),
        // Seneca, Letters to Lucilius, 2
        Quote(text: "To be everywhere is to be nowhere.", author: "Seneca"),
        // Lin Yutang, The Importance of Living
        Quote(text: "If you can spend a perfectly useless afternoon in a perfectly useless manner, you have learned how to live.", author: "Lin Yutang"),
        // Pascal, Pensées
        Quote(text: "The heart has its reasons which reason knows nothing of.", author: "Blaise Pascal"),
        // John Muir, Steep Trails
        Quote(text: "In every walk with nature, one receives far more than one seeks.", author: "John Muir"),
        // Tao Te Ching, 63
        Quote(text: "Do the difficult while it is easy; do the great while it is small.", author: "Lao Tzu"),
        // Simone Weil, Gravity and Grace
        Quote(text: "Absolutely unmixed attention is prayer.", author: "Simone Weil"),
        // Kierkegaard, Journals, 1843
        Quote(text: "Life can only be understood backwards, but it must be lived forwards.", author: "Søren Kierkegaard"),
        // Cicero, Letters to Friends, IX, 4
        Quote(text: "If you have a garden and a library, you have everything you need.", author: "Cicero"),
        // Gide, Fruits of the Earth
        Quote(text: "Let the importance be in your gaze, not in the thing you look at.", author: "André Gide"),
        // Emerson, Self-Reliance
        Quote(text: "Nothing can bring you peace but yourself.", author: "Ralph Waldo Emerson"),
        // Seneca, Letters to Lucilius, 1
        Quote(text: "Nothing is ours, except time.", author: "Seneca"),
        // Matsuo Bashō, haiku, 1686
        Quote(text: "The old pond; a frog jumps in: the sound of water.", author: "Matsuo Bashō"),
        // Alain, Propos sur le bonheur
        Quote(text: "Pessimism is a matter of mood; optimism is a matter of will.", author: "Alain"),
        // Rachel Carson, The Sense of Wonder
        Quote(text: "Those who contemplate the beauty of the earth find reserves of strength that will endure as long as life lasts.", author: "Rachel Carson"),
        // Marcus Aurelius, Meditations, 7.67
        Quote(text: "Very little is needed to make a happy life.", author: "Marcus Aurelius"),
        // Wordsworth, The World Is Too Much With Us
        Quote(text: "The world is too much with us; late and soon, getting and spending, we lay waste our powers.", author: "William Wordsworth"),
        // Rousseau, Emile, I
        Quote(text: "To live is not to breathe, but to act.", author: "Jean-Jacques Rousseau"),
        // Mary Oliver, Sometimes
        Quote(text: "Pay attention. Be astonished. Tell about it.", author: "Mary Oliver"),
        // Ovid, Letters from Pontus, IV, 10
        Quote(text: "Dripping water hollows out stone.", author: "Ovid"),
        // Nietzsche, Twilight of the Idols, Maxims, 34
        Quote(text: "All truly great thoughts are conceived while walking.", author: "Friedrich Nietzsche"),
        // Seneca, On the Shortness of Life, 9
        Quote(text: "The greatest obstacle to living is expectancy, which hangs upon tomorrow and loses today.", author: "Seneca"),
        // Saint-Exupéry, The Little Prince, ch. 24
        Quote(text: "What makes the desert beautiful is that somewhere it hides a well.", author: "Antoine de Saint-Exupéry"),
        // Thoreau, Walden, ch. 4
        Quote(text: "I love a broad margin to my life.", author: "Henry David Thoreau"),
        // Confucius, Analects, 2.17
        Quote(text: "To know what you know and to know what you do not know: that is true knowledge.", author: "Confucius"),
        // Oscar Wilde, The Soul of Man under Socialism
        Quote(text: "To live is the rarest thing in the world. Most people exist, that is all.", author: "Oscar Wilde"),
        // La Fontaine, The Oak and the Reed
        Quote(text: "I bend, and do not break.", author: "Jean de La Fontaine"),
        // Viktor Frankl, Man's Search for Meaning
        Quote(text: "Everything can be taken from us but one thing: the freedom to choose our attitude in any circumstances.", author: "Viktor Frankl"),
        // Heraclitus, via Plato, Cratylus
        Quote(text: "No one ever steps in the same river twice.", author: "Heraclitus"),
        // Emerson, Society and Solitude, Works and Days
        Quote(text: "Write it on your heart that every day is the best day in the year.", author: "Ralph Waldo Emerson"),
        // Montaigne, Essays I, 39
        Quote(text: "The greatest thing in the world is to know how to belong to oneself.", author: "Michel de Montaigne"),
        // Kafka, Zürau Aphorisms, 109
        Quote(text: "You do not need to leave your room. Remain sitting at your table and listen.", author: "Franz Kafka"),
        // Epictetus, Enchiridion, 1
        Quote(text: "Some things are within our power, and some are not.", author: "Epictetus"),
        // Lamartine, Le Lac
        Quote(text: "O time, suspend your flight!", author: "Alphonse de Lamartine"),
        // Bertrand Russell, The Conquest of Happiness, ch. 4
        Quote(text: "A happy life must be to a great extent a quiet life.", author: "Bertrand Russell"),
        // Tao Te Ching, 8
        Quote(text: "The highest good is like water.", author: "Lao Tzu"),
        // Anne Frank, Diary, March 7, 1944
        Quote(text: "Think of all the beauty still left around you and be happy.", author: "Anne Frank"),
        // Pascal, Provincial Letters, XVI
        Quote(text: "I made this letter longer only because I did not have the leisure to make it shorter.", author: "Blaise Pascal"),
        // Whitman, Song of Myself
        Quote(text: "I loafe and invite my soul.", author: "Walt Whitman"),
        // Marcus Aurelius, Meditations, 5.16
        Quote(text: "The soul becomes dyed with the colour of its thoughts.", author: "Marcus Aurelius"),
        // Pico Iyer, The Art of Stillness
        Quote(text: "In an age of distraction, nothing can feel more luxurious than paying attention.", author: "Pico Iyer"),
        // Voltaire, La Bégueule
        Quote(text: "The best is the enemy of the good.", author: "Voltaire"),
        // Helen Keller, The Open Door
        Quote(text: "Life is either a daring adventure or nothing.", author: "Helen Keller"),
        // The Dhammapada, 1 (Müller)
        Quote(text: "All that we are is the result of what we have thought.", author: "The Dhammapada"),
        // Thoreau, Walden, ch. 1
        Quote(text: "As if you could kill time without injuring eternity.", author: "Henry David Thoreau"),
        // Epicurus, Vatican Sayings, 35
        Quote(text: "Do not spoil what you have by desiring what you have not.", author: "Epicurus"),
        // Valéry, Le Cimetière marin
        Quote(text: "The wind is rising; we must try to live.", author: "Paul Valéry"),
        // John Muir, letter to his sister, 1873
        Quote(text: "The mountains are calling and I must go.", author: "John Muir"),
        // Jules Renard, Journal
        Quote(text: "Happiness is being happy, not making others believe that you are.", author: "Jules Renard"),
        // Rilke, Letters to a Young Poet, 4
        Quote(text: "Live the questions now.", author: "Rainer Maria Rilke"),
        // Seneca, Letters to Lucilius, 28
        Quote(text: "You need a change of soul rather than a change of climate.", author: "Seneca"),
        // Blake, Auguries of Innocence
        Quote(text: "To see a world in a grain of sand, and a heaven in a wild flower.", author: "William Blake"),
        // Aristotle, Nicomachean Ethics, I, 7
        Quote(text: "One swallow does not make a summer, nor does one day.", author: "Aristotle"),
        // Mary Oliver, Upstream
        Quote(text: "Attention is the beginning of devotion.", author: "Mary Oliver"),
        // La Fontaine, The Lion and the Rat
        Quote(text: "Patience and time do more than strength or rage.", author: "Jean de La Fontaine"),
        // Gibran, The Prophet, On Time
        Quote(text: "Yesterday is but today's memory, and tomorrow is today's dream.", author: "Kahlil Gibran"),
        // Marcus Aurelius, Meditations, 2.14
        Quote(text: "The present is the only thing of which anyone can be deprived.", author: "Marcus Aurelius"),
        // Pascal, Pensées
        Quote(text: "We never live, but we hope to live.", author: "Blaise Pascal"),
        // Thoreau, Walden, ch. 16
        Quote(text: "Heaven is under our feet as well as over our heads.", author: "Henry David Thoreau"),
        // Epictetus, Discourses, III, 23
        Quote(text: "First say to yourself what you would be; then do what you have to do.", author: "Epictetus"),
        // Tao Te Ching, 44
        Quote(text: "Knowing when to stop, you will come to no harm.", author: "Lao Tzu"),
        // Montaigne, Essays III, 13
        Quote(text: "Our great and glorious masterpiece is to live fittingly.", author: "Michel de Montaigne"),
        // Seneca, Letters to Lucilius, 1
        Quote(text: "Hold every hour in your grasp.", author: "Seneca"),
        // Seneca, Letters to Lucilius, 2
        Quote(text: "It is not the one who has too little, but the one who craves more, who is poor.", author: "Seneca"),
        // Marcus Aurelius, Meditations, 4.3
        Quote(text: "The universe is change; our life is what our thoughts make it.", author: "Marcus Aurelius"),
    ]
}
