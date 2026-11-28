import XCTest
@testable import BabyNurseryWatchCore

final class RecallMatcherTests: XCTestCase {
    func testStrongMatchWhenBrandAndProductOverlapFDA() {
        let item = NurseryItem(
            category: .formula,
            brand: "Abbott",
            productName: "Similac Pro-Advance"
        )
        let recall = RecallRecord(
            id: "fda-1",
            source: .fdaFood,
            title: "Abbott recalls Similac Pro-Advance powder",
            summary: "Certain lots of infant formula.",
            brandHints: ["Abbott"],
            productHints: ["Similac Pro-Advance"],
            officialURL: URL(string: "https://www.fda.gov/example")
        )

        let matches = RecallMatchOrchestrator().match(items: [item], recalls: [recall])
        XCTAssertEqual(matches.count, 1)
        XCTAssertEqual(matches[0].confidence, .strong)
    }

    func testPossibleMatchWithBrandOnly() {
        let item = NurseryItem(
            category: .gear,
            brand: "Graco",
            productName: "Pack n Play"
        )
        let recall = RecallRecord(
            id: "cpsc-1",
            source: .cpsc,
            title: "Graco recalls strollers",
            summary: "Hazard related to folding mechanism.",
            brandHints: ["Graco"],
            productHints: ["stroller"],
            officialURL: URL(string: "https://www.cpsc.gov/example")
        )

        let matches = RecallMatchOrchestrator().match(items: [item], recalls: [recall])
        XCTAssertEqual(matches.count, 1)
        XCTAssertEqual(matches[0].confidence, .possible)
    }

    func testDedupesSameRecallForItemKeepingStrongest() {
        let item = NurseryItem(category: .babyFood, brand: "Beech-Nut", productName: "Single Grain Rice")
        let recall = RecallRecord(
            id: "dup",
            source: .fdaFood,
            title: "Beech-Nut rice cereal",
            summary: "Beech-Nut Single Grain Rice",
            brandHints: ["Beech-Nut"],
            productHints: ["Single Grain Rice"]
        )

        let orchestrator = RecallMatchOrchestrator()
        let double = orchestrator.match(items: [item], recalls: [recall, recall])
        XCTAssertEqual(double.count, 1)
    }

    func testNoMatchWhenUnrelated() {
        let item = NurseryItem(category: .bottle, brand: "Philips", productName: "Avent Natural")
        let recall = RecallRecord(
            id: "none",
            source: .cpsc,
            title: "Unrelated toy recall",
            summary: "Small parts hazard.",
            brandHints: ["OtherBrand"],
            productHints: ["wooden blocks"]
        )

        let matches = RecallMatchOrchestrator().match(items: [item], recalls: [recall])
        XCTAssertTrue(matches.isEmpty)
    }

    func testModelNumberStrongensMatch() {
        let item = NurseryItem(
            category: .gear,
            brand: "Fisher-Price",
            productName: "Rock n Play",
            modelOrUPC: "Fisher-Price CHP86"
        )
        let recall = RecallRecord(
            id: "cpsc-model",
            source: .cpsc,
            title: "Fisher-Price recall",
            summary: "Model CHP86 inclined sleepers.",
            brandHints: ["Fisher-Price"],
            productHints: []
        )

        let matches = RecallMatchOrchestrator().match(items: [item], recalls: [recall])
        XCTAssertEqual(matches.first?.confidence, .strong)
    }
}