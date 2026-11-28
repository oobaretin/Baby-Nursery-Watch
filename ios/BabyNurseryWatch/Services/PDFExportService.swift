import BabyNurseryWatchCore
import PDFKit
import UIKit

enum PDFExportService {
    static func exportDaycareList(items: [NurseryItemWithStatus]) -> URL? {
        let pageWidth: CGFloat = 612
        let pageHeight: CGFloat = 792
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(x: 0, y: 0, width: pageWidth, height: pageHeight))

        let data = renderer.pdfData { context in
            context.beginPage()
            let title = "Baby & Nursery Watch — Daycare Item List"
            let disclaimer = "Informational only. Not medical advice about infant feeding. Verify recalls using official government links."
            draw(text: title, at: CGPoint(x: 40, y: 40), font: .boldSystemFont(ofSize: 18))
            draw(text: disclaimer, at: CGPoint(x: 40, y: 68), font: .systemFont(ofSize: 10), width: pageWidth - 80)

            var y: CGFloat = 110
            for row in items {
                let line = "• \(row.item.brand) — \(row.item.productName) [\(row.status.rawValue.capitalized)]"
                draw(text: line, at: CGPoint(x: 40, y: y), font: .systemFont(ofSize: 12), width: pageWidth - 80)
                y += 22
                if y > pageHeight - 60 {
                    context.beginPage()
                    y = 40
                }
            }
        }

        let url = FileManager.default.temporaryDirectory.appendingPathComponent("nursery-daycare-list.pdf")
        do {
            try data.write(to: url)
            return url
        } catch {
            return nil
        }
    }

    private static func draw(text: String, at origin: CGPoint, font: UIFont, width: CGFloat = 500) {
        let rect = CGRect(x: origin.x, y: origin.y, width: width, height: 400)
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineBreakMode = .byWordWrapping
        let attrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .paragraphStyle: paragraph,
        ]
        (text as NSString).draw(with: rect, options: [.usesLineFragmentOrigin], attributes: attrs, context: nil)
    }
}