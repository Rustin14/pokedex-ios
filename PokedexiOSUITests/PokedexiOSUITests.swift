//
//  PokedexiOSUITests.swift
//  PokedexiOSUITests
//
//  Created by Gabriel Flores on 28/03/25.
//

import XCTest

final class PokedexiOSUITests: XCTestCase {

    override func setUpWithError() throws {
        continueAfterFailure = false
    }

    @MainActor
    func testFavoritesFollowTheChangesMadeInTheDetail() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        // The first launch also imports the Pokédex.
        selectTab("Pokédex", in: app)
        openBulbasaur(in: app, timeout: 60)

        // A previous interrupted run may have left it as a favorite.
        let add = app.buttons["Add to Favorites"].firstMatch
        let remove = app.buttons["Remove from Favorites"].firstMatch
        if !add.waitForExistence(timeout: 5) {
            remove.tap()
        }
        add.tap()
        XCTAssertTrue(remove.waitForExistence(timeout: 5))

        selectTab("Favorites", in: app)
        openBulbasaur(in: app, timeout: 10)
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        remove.tap()
        app.navigationBars.buttons.element(boundBy: 0).tap()

        let card = app.buttons["Bulbasaur, #1"].firstMatch
        XCTAssertTrue(card.waitForNonExistence(timeout: 10))
    }

    @MainActor
    func testHomeFavoritesFollowTheChangesMadeInTheDetail() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        // Returning from another tab makes sure that the splash screen is gone.
        selectTab("Pokédex", in: app)
        selectTab("Home", in: app)
        // The regions appear when the first launch finishes importing the Pokédex.
        let kanto = app.buttons["Kanto, 151 Pokémon"].firstMatch
        XCTAssertTrue(kanto.waitForExistence(timeout: 60))
        kanto.tap()
        openBulbasaur(in: app, timeout: 60)

        let add = app.buttons["Add to Favorites"].firstMatch
        let remove = app.buttons["Remove from Favorites"].firstMatch
        if !add.waitForExistence(timeout: 5) {
            remove.tap()
        }
        add.tap()
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        goBack(to: "Kanto", in: app)
        goBack(to: "Home", in: app)

        // Without changing tabs, the shelf already has the new favorite.
        openBulbasaur(in: app, timeout: 10)
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        remove.tap()
        goBack(to: "Home", in: app)

        let card = app.buttons["Bulbasaur, #1"].firstMatch
        XCTAssertTrue(card.waitForNonExistence(timeout: 10))
    }

    @MainActor
    func testEvolutionsOpenTheirDetail() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        selectTab("Pokédex", in: app)
        openBulbasaur(in: app, timeout: 60)
        XCTAssertTrue(app.staticTexts["Height, 0.7 m"].firstMatch.waitForExistence(timeout: 10))

        let evolution = app.buttons["Venusaur evolves from Ivysaur. Level 32"].firstMatch
        for _ in 0..<5 where !evolution.isHittable {
            app.swipeUp()
        }
        evolution.tap()

        XCTAssertTrue(app.staticTexts["Height, 2 m"].firstMatch.waitForExistence(timeout: 10))
    }

    @MainActor
    func testTappingAnotherAbilityReplacesTheDescription() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        selectTab("Pokédex", in: app)
        openBulbasaur(in: app, timeout: 60)

        let overgrow = app.buttons["Overgrow"].firstMatch
        let chlorophyll = app.buttons["Chlorophyll, Hidden ability"].firstMatch
        XCTAssertTrue(overgrow.waitForExistence(timeout: 10))
        for _ in 0..<5 where !chlorophyll.isHittable {
            app.swipeUp()
        }
        let overgrowText = app.staticTexts["Powers up Grass-type moves when the Pokémon’s HP is low."].firstMatch
        let chlorophyllText = app.staticTexts["Boosts the Pokémon’s Speed stat in harsh sunlight."].firstMatch

        overgrow.tap()
        XCTAssertTrue(overgrowText.waitForExistence(timeout: 5))
        XCTAssertLessThan(overgrowText.frame.maxY, overgrow.frame.midY)
        XCTAssertGreaterThan(overgrowText.frame.minY, app.navigationBars.firstMatch.frame.maxY)
        keepScreenshot(of: app)

        // Now there is room, so the screen stays where it is.
        let position = chlorophyll.frame
        chlorophyll.tap()
        XCTAssertTrue(chlorophyllText.waitForExistence(timeout: 5))
        XCTAssertEqual(chlorophyll.frame, position)
        // The bubble comes out of the chosen ability, not of the first one.
        XCTAssertLessThan(chlorophyllText.frame.maxY, chlorophyll.frame.midY)
        XCTAssertGreaterThan(chlorophyllText.frame.maxY, overgrow.frame.minY)
        XCTAssertTrue(overgrowText.waitForNonExistence(timeout: 5))
        keepScreenshot(of: app)

        // The bubble covers the previous ability, so tapping the bubble closes it.
        chlorophyllText.tap()
        XCTAssertTrue(chlorophyllText.waitForNonExistence(timeout: 5))
        overgrow.tap()
        XCTAssertTrue(overgrowText.waitForExistence(timeout: 5))

        overgrow.tap()
        XCTAssertTrue(overgrowText.waitForNonExistence(timeout: 5))

        // Tapping anywhere else closes it too.
        overgrow.tap()
        XCTAssertTrue(overgrowText.waitForExistence(timeout: 5))
        app.staticTexts["Base Statistics"].firstMatch.tap()
        XCTAssertTrue(overgrowText.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func testRegionalFormsShowTheirOwnWeaknesses() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        selectTab("Pokédex", in: app)
        XCTAssertTrue(app.buttons["Bulbasaur, #1"].firstMatch.waitForExistence(timeout: 60))
        let rattata = app.buttons["Rattata, #19"].firstMatch
        for _ in 0..<5 where !rattata.exists || !rattata.isHittable {
            app.swipeUp()
        }
        rattata.tap()
        XCTAssertTrue(app.staticTexts["Weaknesses and Resistances"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.staticTexts["Quadruple damage (×4)"].exists)

        let form = app.buttons["Alolan Rattata, Dark, Normal"].firstMatch
        for _ in 0..<8 where !form.isHittable {
            app.swipeUp()
        }
        form.tap()

        XCTAssertTrue(app.staticTexts["Quadruple damage (×4)"].firstMatch.waitForExistence(timeout: 10))
    }

    @MainActor
    func testSettingsFollowTheLanguage() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        selectTab("Pokédex", in: app)
        selectTab("Home", in: app)
        app.buttons["Settings"].firstMatch.tap()

        XCTAssertTrue(app.navigationBars["Settings"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertTrue(app.switches["Use System Theme"].firstMatch.exists)
    }

    @MainActor
    func testTypeChartShowsTheChosenType() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        selectTab("Pokédex", in: app)
        selectTab("Home", in: app)
        let chart = app.buttons["Type Chart, Strengths and weaknesses of each type"].firstMatch
        XCTAssertTrue(chart.waitForExistence(timeout: 60))
        for _ in 0..<5 where !chart.isHittable {
            app.swipeUp()
        }
        chart.tap()
        XCTAssertTrue(app.navigationBars["Type Chart"].firstMatch.waitForExistence(timeout: 10))

        let electric = app.buttons["Electric"].firstMatch
        electric.tap()

        if UIDevice.current.userInterfaceIdiom == .pad {
            // The matchups appear below the grid, without leaving it.
            XCTAssertTrue(app.staticTexts["Attack"].waitForExistence(timeout: 10))
            XCTAssertTrue(app.navigationBars["Type Chart"].firstMatch.exists)
            XCTAssertTrue(electric.isSelected)
            XCTAssertTrue(app.staticTexts["Attack"].isHittable)
            keepScreenshot(of: app)

            // Another type replaces them.
            let normal = app.buttons["Normal"].firstMatch
            normal.tap()
            XCTAssertTrue(normal.wait(for: \.isSelected, toEqual: true, timeout: 5))
            XCTAssertFalse(electric.isSelected)
        } else {
            XCTAssertTrue(app.navigationBars["Electric"].firstMatch.waitForExistence(timeout: 10))
        }
        XCTAssertTrue(app.staticTexts["Attack"].exists)
        XCTAssertTrue(app.staticTexts["No damage (×0)"].exists)
        XCTAssertTrue(app.staticTexts["Defense"].exists)
    }

    @MainActor
    func testNaturesOpenFromHome() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        selectTab("Pokédex", in: app)
        selectTab("Home", in: app)
        let natures = app.buttons["Natures, The statistic each one raises and lowers"].firstMatch
        XCTAssertTrue(natures.waitForExistence(timeout: 60))
        for _ in 0..<5 where !natures.isHittable {
            app.swipeUp()
        }
        natures.tap()

        XCTAssertTrue(app.navigationBars["Natures"].firstMatch.waitForExistence(timeout: 10))
        let adamant = app.staticTexts["Adamant, Raises Attack, Lowers Special Attack"].firstMatch
        XCTAssertTrue(adamant.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["Hardy, Docile, Bashful, Quirky, and Serious"].firstMatch.exists)
        keepScreenshot(of: app)

        // Any other nature is one tap away.
        app.segmentedControls.buttons["Speed"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Jolly, Raises Speed, Lowers Special Attack"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(adamant.exists)
        XCTAssertTrue(app.segmentedControls.buttons["Special Attack"].firstMatch.exists)
        keepScreenshot(of: app)
    }

    @MainActor
    func testCalculatorShowsTheFinalStatistics() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        selectTab("Pokédex", in: app)
        selectTab("Home", in: app)
        let calculator = app.buttons["Statistics Calculator, Final values with nature, IVs and EVs"].firstMatch
        XCTAssertTrue(calculator.waitForExistence(timeout: 60))
        for _ in 0..<5 where !calculator.isHittable {
            app.swipeUp()
        }
        calculator.tap()
        XCTAssertTrue(app.navigationBars["Calculator"].firstMatch.waitForExistence(timeout: 10))

        // It opens with the featured Pokémon, which changes every day.
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Lv.' OR label BEGINSWITH 'Level'")).firstMatch.tap()
        app.buttons["Level 100"].firstMatch.tap()
        app.scrollViews.buttons.element(boundBy: 0).tap()
        let search = app.searchFields["Name or number"].firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 10))
        search.tap()
        search.typeText("Garchomp")
        let garchomp = app.buttons["Garchomp, #445, Dragon, Ground"].firstMatch
        XCTAssertTrue(garchomp.waitForExistence(timeout: 10))
        garchomp.tap()
        XCTAssertTrue(search.waitForNonExistence(timeout: 10))
        XCTAssertTrue(statistic("Attack", value: "296", in: app).waitForExistence(timeout: 5))

        app.buttons["Nature"].firstMatch.tap()
        let adamant = app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Adamant'")).firstMatch
        XCTAssertTrue(adamant.waitForExistence(timeout: 5))
        keepScreenshot(of: app)
        adamant.tap()
        XCTAssertTrue(statistic("Attack", value: "325, raised by the nature", in: app).waitForExistence(timeout: 5))

        fillEVs(in: app)
        XCTAssertTrue(statistic("Attack", value: "394, raised by the nature", in: app).waitForExistence(timeout: 5))
        app.buttons["statistic-Speed"].firstMatch.tap()
        fillEVs(in: app)
        XCTAssertTrue(app.staticTexts["EVs left: 6"].firstMatch.waitForExistence(timeout: 5))

        // The last 6 EVs are used too.
        app.buttons["statistic-Hit Points"].firstMatch.tap()
        app.sliders["EV"].firstMatch.adjust(toNormalizedSliderPosition: 0.8)
        XCTAssertTrue(app.staticTexts["EVs left: 0"].firstMatch.waitForExistence(timeout: 5))
        keepScreenshot(of: app)
    }

    @MainActor
    func testCalculatorOpensWithThePokemonOfTheDetail() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        selectTab("Pokédex", in: app)
        openBulbasaur(in: app, timeout: 60)
        let link = app.buttons["Calculate Final Statistics"].firstMatch
        XCTAssertTrue(link.waitForExistence(timeout: 10))
        for _ in 0..<5 where !link.isHittable {
            app.swipeUp()
        }
        keepScreenshot(of: app)
        link.tap()

        XCTAssertTrue(app.navigationBars["Calculator"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertTrue(statistic("Attack", value: "69", in: app).waitForExistence(timeout: 5))
        keepScreenshot(of: app)
    }

    /// The gesture on the slider is approximate, so the button does the rest.
    @MainActor
    private func fillEVs(in app: XCUIApplication) {
        app.sliders["EV"].firstMatch.adjust(toNormalizedSliderPosition: 1)
        let increase = app.buttons["Increase EV"].firstMatch
        for _ in 0..<20 where increase.isEnabled {
            increase.tap()
        }
    }

    @MainActor
    private func statistic(_ title: String, value: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == %@ AND value == %@", title, value)).firstMatch
    }

    @MainActor
    func testTwoPokemonAreCompared() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        selectTab("Pokédex", in: app)
        selectTab("Home", in: app)
        let compare = app.buttons["Compare, Two Pokémon face to face"].firstMatch
        XCTAssertTrue(compare.waitForExistence(timeout: 60))
        for _ in 0..<5 where !compare.isHittable {
            app.swipeUp()
        }
        compare.tap()
        XCTAssertTrue(app.navigationBars["Compare"].firstMatch.waitForExistence(timeout: 10))

        // The favorites, if there are any, are already chosen.
        let sides = app.scrollViews.firstMatch.buttons
        XCTAssertTrue(sides.firstMatch.waitForExistence(timeout: 5))
        choose("6", named: "Charizard", with: sides.element(boundBy: 0), in: app)
        choose("Blastoise", named: "Blastoise", with: sides.element(boundBy: 1), in: app)

        let attack = app.descendants(matching: .any)
            .matching(NSPredicate(format: "label == 'Attack' AND value == 'Charizard 84, Blastoise 83'")).firstMatch
        XCTAssertTrue(attack.waitForExistence(timeout: 5))
        keepScreenshot(of: app)

        // The next section is one tap or one swipe away.
        app.segmentedControls.buttons["Weaknesses"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Rock, ×4"].firstMatch.waitForExistence(timeout: 5))
        keepScreenshot(of: app)
        app.staticTexts["Rock, ×4"].firstMatch.swipeRight()
        XCTAssertTrue(app.segmentedControls.buttons["Strengths"].firstMatch.wait(for: \.isSelected, toEqual: true, timeout: 5))
        XCTAssertTrue(app.staticTexts["Steel"].firstMatch.exists)
    }

    @MainActor
    private func choose(_ search: String, named name: String, with selector: XCUIElement, in app: XCUIApplication) {
        selector.tap()
        let field = app.searchFields.firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText(search)
        let row = app.collectionViews.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 5))
        row.tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 5))
    }

    @MainActor
    func testHomeTypesOpenAndClose() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        selectTab("Pokédex", in: app)
        selectTab("Home", in: app)
        let types = app.buttons["Types"].firstMatch
        XCTAssertTrue(types.waitForExistence(timeout: 60))
        for _ in 0..<5 where !types.isHittable {
            app.swipeUp()
        }
        // The grid only creates the visible types, and this is the first one.
        let bug = app.buttons["Bug"].firstMatch
        XCTAssertFalse(bug.exists)

        types.tap()
        XCTAssertTrue(bug.waitForExistence(timeout: 5))
        types.tap()
        XCTAssertTrue(bug.waitForNonExistence(timeout: 5))

        types.tap()
        XCTAssertTrue(bug.waitForExistence(timeout: 5))
        for _ in 0..<5 where !bug.isHittable {
            app.swipeUp()
        }
        bug.tap()
        XCTAssertTrue(app.navigationBars["Bug"].firstMatch.waitForExistence(timeout: 10))
    }

    @MainActor
    func testPokedexIsFilteredByGame() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        selectTab("Pokédex", in: app)
        XCTAssertTrue(app.buttons["Bulbasaur, #1"].firstMatch.waitForExistence(timeout: 60))

        app.buttons["Filter"].firstMatch.tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Game'")).firstMatch.tap()
        let arceus = app.buttons["Legends: Arceus"].firstMatch
        XCTAssertTrue(app.buttons["Emerald"].firstMatch.waitForExistence(timeout: 10))
        // The latest games may be further down in the menu, which only creates the visible ones.
        let games = app.collectionViews.containing(.button, identifier: "Emerald").firstMatch
        for _ in 0..<5 where !(arceus.exists && arceus.isHittable) {
            games.swipeUp()
        }
        arceus.tap()
        XCTAssertTrue(app.buttons["Rowlet, #1"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Pokédex"].firstMatch.isHittable)
        // They are only marked in Captures.
        XCTAssertFalse(app.buttons["Mark Rowlet as caught"].exists)
        // A form opens its own screen. The original Decidueye has no quadruple weakness.
        app.buttons["Hisuian Decidueye, #3"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Quadruple damage (×4)"].firstMatch.waitForExistence(timeout: 10))
        // The form leads to the original Pokémon, which has the evolutions.
        app.buttons["Decidueye, Grass, Ghost"].firstMatch.tap()
        XCTAssertTrue(app.staticTexts["Evolutions"].firstMatch.waitForExistence(timeout: 10))
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.staticTexts["Evolutions"].firstMatch.waitForNonExistence(timeout: 10))
        goBack(to: "Pokédex", in: app)

        // Each active filter has its own button, which removes only that filter.
        app.buttons["Filter"].firstMatch.tap()
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH 'Region'")).firstMatch.tap()
        app.buttons["Hisui"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Rowlet, #1"].firstMatch.waitForNonExistence(timeout: 10))
        XCTAssertTrue(arceus.exists)
        app.buttons["Hisui"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Rowlet, #1"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Hisui"].exists)
        arceus.tap()
        XCTAssertTrue(app.buttons["Bulbasaur, #1"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertFalse(arceus.exists)
    }

    @MainActor
    func testCapturesAreMarkedInEachGame() throws {
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()

        selectTab("Captures", in: app)
        app.buttons["Emerald"].firstMatch.tap()

        // The first launch also imports the Pokédex.
        let mark = app.buttons["Mark Treecko as caught"].firstMatch
        let unmark = app.buttons["Remove Treecko from caught"].firstMatch
        XCTAssertTrue(mark.waitForExistence(timeout: 60) || unmark.exists)
        // A previous interrupted run may have left it as caught.
        if unmark.exists {
            unmark.tap()
        }
        XCTAssertTrue(progress("0 of 202 caught", in: app).waitForExistence(timeout: 10))
        mark.tap()
        XCTAssertTrue(progress("1 of 202 caught", in: app).waitForExistence(timeout: 10))

        // The card shows the numbers.
        app.buttons["Progress"].firstMatch.tap()
        let left = app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Left to catch: 201'")).firstMatch
        XCTAssertTrue(left.waitForExistence(timeout: 5))
        closeSheet(showing: left, in: app)

        // Both Pokédex share the record.
        app.buttons["National"].firstMatch.tap()
        XCTAssertTrue(app.buttons["Mark Bulbasaur as caught"].firstMatch.waitForExistence(timeout: 10))
        XCTAssertTrue(progress("1 of 386 caught", in: app).waitForExistence(timeout: 10))
        app.buttons["Original"].firstMatch.tap()

        // It's still there after leaving the game.
        XCTAssertTrue(unmark.waitForExistence(timeout: 10))
        goBack(to: "Captures", in: app)
        app.buttons["Emerald"].firstMatch.tap()
        XCTAssertTrue(unmark.waitForExistence(timeout: 10))
        unmark.tap()
        XCTAssertTrue(progress("0 of 202 caught", in: app).waitForExistence(timeout: 10))
        goBack(to: "Captures", in: app)

        // This game has no National Pokédex.
        app.buttons["Red & Blue"].firstMatch.tap()
        XCTAssertTrue(progress("0 of 151 caught", in: app).waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["National"].exists)
    }

    @MainActor
    func testTeamIsSavedAndItsCardsSlide() throws {
        // The system hides the fifth tab behind an arrow on an iPad in portrait.
        try XCTSkipIf(UIDevice.current.userInterfaceIdiom == .pad)
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        let name = createTeam(in: app)
        let dots = app.pageIndicators.firstMatch
        XCTAssertEqual(dots.value as? String, "page 1 of 1")

        addPokemon("Garchomp", in: app)
        XCTAssertEqual(dots.value as? String, "page 1 of 2")
        slide(from: 0.8, to: 0.2, in: app)
        addPokemon("Wash Rotom", in: app)
        // The new card stays on screen.
        XCTAssertTrue(app.staticTexts["Wash Rotom"].firstMatch.isHittable)

        app.terminate()
        app.launch()
        selectTab("Teams", in: app)
        let team = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch
        XCTAssertTrue(team.waitForExistence(timeout: 10))
        XCTAssertTrue(team.label.contains("2 of 6"))
        team.tap()

        // Sliding back inside the first card stays in the team.
        let garchomp = app.staticTexts["Garchomp"].firstMatch
        XCTAssertTrue(garchomp.waitForExistence(timeout: 10))
        slide(from: 0.3, to: 0.9, in: app)
        XCTAssertFalse(app.navigationBars["Teams"].waitForExistence(timeout: 2))
        XCTAssertTrue(garchomp.isHittable)

        for page in 2...3 {
            slide(from: 0.8, to: 0.2, in: app)
            let value = NSPredicate(format: "value == %@", "page \(page) of 3")
            wait(for: [expectation(for: value, evaluatedWith: dots)], timeout: 5)
        }
        XCTAssertTrue(app.buttons["Add Pokémon"].firstMatch.isHittable)
        for _ in 2...3 {
            slide(from: 0.2, to: 0.8, in: app)
        }
        slide(from: 0, to: 0.9, in: app)
        XCTAssertTrue(app.navigationBars["Teams"].waitForExistence(timeout: 5))
        team.tap()
        deleteOpenTeam(name, in: app)
    }

    @MainActor
    func testRemovingAPokemonCanBeUndone() throws {
        try XCTSkipIf(UIDevice.current.userInterfaceIdiom == .pad)
        let app = XCUIApplication()
        app.launchArguments = ["-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        let name = createTeam(in: app)
        addPokemon("Garchomp", in: app)

        app.buttons["Options for Garchomp"].firstMatch.tap()
        app.buttons["Remove from Team"].firstMatch.tap()
        let garchomp = app.staticTexts["Garchomp"].firstMatch
        XCTAssertTrue(garchomp.waitForNonExistence(timeout: 5))
        app.buttons["Undo"].firstMatch.tap()
        XCTAssertTrue(garchomp.waitForExistence(timeout: 5))

        // It can't be chosen again.
        slide(from: 0.8, to: 0.2, in: app)
        app.buttons["Add Pokémon"].firstMatch.tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText("445")
        let option = app.buttons.matching(NSPredicate(format: "label CONTAINS 'Already in the team'")).firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        XCTAssertFalse(option.isEnabled)
        // The first one closes the search.
        for _ in 0..<2 where search.exists {
            app.buttons["Close"].firstMatch.tap()
            _ = search.waitForNonExistence(timeout: 3)
        }
        XCTAssertFalse(search.exists)

        deleteOpenTeam(name, in: app)
    }

    /// Returns the name of the new team, which stays open.
    @MainActor
    private func createTeam(in app: XCUIApplication) -> String {
        selectTab("Teams", in: app)
        let create = app.buttons["Create Team"].firstMatch
        XCTAssertTrue(create.waitForExistence(timeout: 10))
        create.tap()
        let bar = app.navigationBars.matching(NSPredicate(format: "identifier BEGINSWITH 'Team '")).firstMatch
        XCTAssertTrue(bar.waitForExistence(timeout: 5))
        return bar.identifier
    }

    @MainActor
    private func addPokemon(_ name: String, in app: XCUIApplication) {
        app.buttons["Add Pokémon"].firstMatch.tap()
        let search = app.searchFields.firstMatch
        XCTAssertTrue(search.waitForExistence(timeout: 5))
        search.tap()
        search.typeText(name)
        let option = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name + ", #")).firstMatch
        XCTAssertTrue(option.waitForExistence(timeout: 5))
        option.tap()
        XCTAssertTrue(app.buttons["Options for \(name)"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertTrue(search.waitForNonExistence(timeout: 5))
    }

    @MainActor
    private func deleteOpenTeam(_ name: String, in app: XCUIApplication) {
        app.buttons["Team Options"].firstMatch.tap()
        let delete = app.buttons["Delete Team"].firstMatch
        XCTAssertTrue(delete.waitForExistence(timeout: 5))
        delete.tap()
        XCTAssertTrue(app.navigationBars["Teams"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Undo"].firstMatch.waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", name)).firstMatch.exists)
    }

    /// Slides sideways across the middle of the screen, in fractions of its width.
    @MainActor
    private func slide(from start: CGFloat, to end: CGFloat, in app: XCUIApplication) {
        app.coordinate(withNormalizedOffset: CGVector(dx: start, dy: 0.5)).press(
            forDuration: 0.05,
            thenDragTo: app.coordinate(withNormalizedOffset: CGVector(dx: end, dy: 0.5))
        )
    }

    @MainActor
    private func progress(_ value: String, in app: XCUIApplication) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label == 'Progress' AND value == %@", value)).firstMatch
    }

    @MainActor
    private func closeSheet(showing element: XCUIElement, in app: XCUIApplication) {
        app.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2)).tap()
        XCTAssertTrue(element.waitForNonExistence(timeout: 5))
    }

    @MainActor
    private func keepScreenshot(of app: XCUIApplication) {
        let attachment = XCTAttachment(screenshot: app.screenshot())
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func goBack(to title: String, in app: XCUIApplication) {
        app.navigationBars.buttons.element(boundBy: 0).tap()
        XCTAssertTrue(app.navigationBars[title].firstMatch.waitForExistence(timeout: 10))
    }

    /// Taps again if needed, because the splash screen swallows touches while it fades out.
    @MainActor
    private func selectTab(_ title: String, in app: XCUIApplication) {
        // On iPad the tabs are not in a tab bar, and the glass one can expose each button twice.
        let tab = app.buttons[title].firstMatch
        XCTAssertTrue(tab.waitForExistence(timeout: 60))

        let screen = app.navigationBars[title].firstMatch
        for _ in 0..<3 {
            tab.tap()
            if screen.waitForExistence(timeout: 5) {
                return
            }
        }
        XCTFail("The \(title) tab didn't open")
    }

    @MainActor
    private func openBulbasaur(in app: XCUIApplication, timeout: TimeInterval) {
        let card = app.buttons["Bulbasaur, #1"].firstMatch
        XCTAssertTrue(card.waitForExistence(timeout: timeout))
        card.tap()
    }
}
