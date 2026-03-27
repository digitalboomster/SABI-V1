import Foundation
import PDFKit

func extractText(from url: URL) -> String {
  guard let doc = PDFDocument(url: url) else { return "" }
  var out: [String] = []
  out.append("# \(url.lastPathComponent)\n")
  out.append("pages: \(doc.pageCount)\n")
  for i in 0..<doc.pageCount {
    if let page = doc.page(at: i), let s = page.string {
      out.append("\n--- page \(i+1) ---\n")
      out.append(s)
    }
  }
  return out.joined()
}

let fm = FileManager.default
let dir = URL(fileURLWithPath: "ref docs")
let outDir = URL(fileURLWithPath: "ref docs/_extracted")
try? fm.createDirectory(at: outDir, withIntermediateDirectories: true)

let pdfs = ["SavvySave 2.pdf", "Nahl_One.One__PRD 2.pdf"]
for name in pdfs {
  let inURL = dir.appendingPathComponent(name)
  let txt = extractText(from: inURL)
  let outURL = outDir.appendingPathComponent(name.replacingOccurrences(of: ".pdf", with: ".txt"))
  try txt.write(to: outURL, atomically: true, encoding: .utf8)
  print("wrote \(outURL.path)")
}
