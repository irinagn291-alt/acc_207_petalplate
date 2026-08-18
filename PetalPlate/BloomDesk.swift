import Foundation

enum BloomDesk {
    static let groveHost = "petalplate.pro"
    static var mailLink: URL {
        URL(string: "https://\(groveHost)/contact-us")!
    }
}
