You are evaluating whether a library-adoption skill is understandable. Read `skill/SKILL.md` in full first. Read `README.md` only when the skill points you there for a question. Do not read anything else, and do not edit any file.

Then answer these questions, from the skill only, in your own words, two to four sentences each. Where you can, cite the line of the skill you relied on.

1. A view declares `@State private var isExpanded = false`, `@AppStorage("fav") private var fav = false`, `@Query private var books: [Book]`, `let title: String`, and `@Environment(\.dbService) private var dbService: DbService`. What does `@Shell` generate for each on `Core`, and what does a scenario pass to `Core`'s initializer?
2. A search screen cut with `@Shell` has a text field. Where does the text the user is still typing live, and why?
3. `@TestAction private var save: (Book) -> Void` is called with a `Book` titled Dune. What does the log record for names and for values, and what does the test assert of that entry? A teammate wants the scenario to format the payload so that the log reads `Dune`. What does the skill say?
4. In an Xcode project with an app, a test host, and a UI-test bundle, which target links which product, and where does `SWIFT_DEFAULT_ACTOR_ISOLATION: MainActor` go?
5. What is `TestScenario`, where does it live, and what is the test host's whole `main.swift`?
6. A UI test taps a toggle right after a fresh build and the toggle's write is missing from the log once. What does the skill say to do?
7. A new screen lists the books in the store, in an order the user can switch. Where is the query expression written, what does the view write to read the books, and what does the view's scenario set so that no store is read?
8. A form judges each field as the user types. What holds that judging, what are its stored properties, what does the runtime keep of it, and how is it tested?
9. A button starts a download, and a second tap starts another. Where is the task kept, what happens to the first task, and what does the log hold after the two taps?
10. The app reacts to a link that opens it. Where is `.onOpenURL` written, where is the flow collected, what does a caller get that is not under the collector, and what does the scenario of the view that handles the link apply?

Then one design task. A Favorites screen lists the books the app keeps in SwiftData, by title, and each row has a star the user taps to star or unstar the book. The star is saved through the app's database service. Write the screen, its scenario, the `TestScenario` case, and the UI test for "starring Dune saves the star", asserting the names array exactly and the values as you see fit. Keep it under 70 lines of Swift, and say what you assume the app already has.

Finally, list every place where the skill was unclear, contradictory, or where you had to guess, with the line number. Be specific: quote the sentence and say what confused you. If nothing confused you, say so. Report the answers, the code, and the list as your final message.
