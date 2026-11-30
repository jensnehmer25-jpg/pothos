import UIKit
import PothosKit

/// Renders reports as paginated A4 PDFs in the style of an executive annual report.
enum PDFReportRenderer {
    struct Document {
        var title: String
        var subtitle: String
        var kpis: [ReviewStat] = []
        var sections: [AnnualReport.Section] = []
    }

    private static let pageSize = CGSize(width: 595.2, height: 841.8) // A4 in points
    private static let margin: CGFloat = 54
    private static let gold = UIColor(hex: 0x9C7D45)
    private static let ink = UIColor(hex: 0x1E1A15)
    private static let muted = UIColor(hex: 0x6B6358)

    static func annualReport(_ report: AnnualReport) -> Data {
        render(Document(title: String(localized: "Jahresbericht \(String(report.year))"),
                        subtitle: [report.name, "PÓTHOS – The Art of Becoming"].filter { !$0.isEmpty }.joined(separator: " · "),
                        kpis: report.kpis, sections: report.sections))
    }

    static func render(_ doc: Document) -> Data {
        let renderer = UIGraphicsPDFRenderer(bounds: CGRect(origin: .zero, size: pageSize))
        return renderer.pdfData { ctx in
            var y: CGFloat = 0
            var page = 0
            let contentWidth = pageSize.width - 2 * margin

            func newPage() {
                ctx.beginPage()
                page += 1
                y = margin
                let footer = NSAttributedString(string: "PÓTHOS · \(page)", attributes: [.font: UIFont.systemFont(ofSize: 8), .foregroundColor: muted])
                footer.draw(at: CGPoint(x: margin, y: pageSize.height - margin / 2))
            }

            func draw(_ text: NSAttributedString, spacingAfter: CGFloat = 6) {
                let rect = text.boundingRect(with: CGSize(width: contentWidth, height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
                if y + rect.height > pageSize.height - margin { newPage() }
                text.draw(with: CGRect(x: margin, y: y, width: contentWidth, height: rect.height), options: [.usesLineFragmentOrigin, .usesFontLeading], context: nil)
                y += ceil(rect.height) + spacingAfter
            }

            func rule() {
                if y + 12 > pageSize.height - margin { newPage() }
                let path = UIBezierPath()
                path.move(to: CGPoint(x: margin, y: y))
                path.addLine(to: CGPoint(x: pageSize.width - margin, y: y))
                gold.setStroke()
                path.lineWidth = 0.8
                path.stroke()
                y += 12
            }

            func serif(_ size: CGFloat, bold: Bool = false) -> UIFont {
                let base = UIFont.systemFont(ofSize: size, weight: bold ? .semibold : .regular)
                if let d = base.fontDescriptor.withDesign(.serif) { return UIFont(descriptor: d, size: size) }
                return base
            }

            // Cover page
            newPage()
            y = pageSize.height * 0.32
            draw(NSAttributedString(string: "PÓTHOS", attributes: [.font: serif(14, bold: true), .foregroundColor: gold, .kern: 4]), spacingAfter: 18)
            draw(NSAttributedString(string: doc.title, attributes: [.font: serif(34, bold: true), .foregroundColor: ink]), spacingAfter: 10)
            rule()
            draw(NSAttributedString(string: doc.subtitle, attributes: [.font: serif(13), .foregroundColor: muted]), spacingAfter: 24)
            draw(NSAttributedString(string: String(localized: "Erstellt am \(Date().formatted(date: .long, time: .omitted))"), attributes: [.font: UIFont.systemFont(ofSize: 10), .foregroundColor: muted]))

            // Key figures
            if !doc.kpis.isEmpty {
                newPage()
                draw(NSAttributedString(string: String(localized: "Kennzahlen"), attributes: [.font: serif(20, bold: true), .foregroundColor: ink]), spacingAfter: 4)
                rule()
                for k in doc.kpis {
                    let line = NSMutableAttributedString(string: k.label + "\n", attributes: [.font: UIFont.systemFont(ofSize: 9, weight: .medium), .foregroundColor: muted])
                    line.append(NSAttributedString(string: k.value, attributes: [.font: serif(15, bold: true), .foregroundColor: ink]))
                    draw(line, spacingAfter: 10)
                }
            }

            // Sections
            for section in doc.sections {
                if y > pageSize.height * 0.7 { newPage() } else { y += 10 }
                draw(NSAttributedString(string: section.title, attributes: [.font: serif(17, bold: true), .foregroundColor: ink]), spacingAfter: 2)
                rule()
                if !section.text.isBlank {
                    draw(NSAttributedString(string: section.text, attributes: [.font: serif(11), .foregroundColor: ink]), spacingAfter: 8)
                }
                if section.lines.isEmpty && section.text.isBlank {
                    draw(NSAttributedString(string: "–", attributes: [.font: UIFont.systemFont(ofSize: 10), .foregroundColor: muted]))
                }
                for line in section.lines {
                    let s = NSMutableAttributedString(string: "▪︎ " + line.title, attributes: [.font: UIFont.systemFont(ofSize: 10.5, weight: .semibold), .foregroundColor: ink])
                    if !line.detail.isBlank {
                        s.append(NSAttributedString(string: "  " + line.detail, attributes: [.font: UIFont.systemFont(ofSize: 10), .foregroundColor: muted]))
                    }
                    draw(s, spacingAfter: 4)
                }
            }
            y += 16
            draw(NSAttributedString(string: String(localized: "Subjektive Selbsteinschätzungen und dokumentierte Aktivitäten – keine wissenschaftliche Messung."),
                                    attributes: [.font: UIFont.italicSystemFont(ofSize: 8.5), .foregroundColor: muted]))
        }
    }
}
