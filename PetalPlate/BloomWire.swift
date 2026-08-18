import Alamofire

enum BloomWire {
    private static let grove: [UInt8] = [207, 74, 229, 44, 161, 157, 17, 190, 44, 183, 211, 95, 253, 44, 190, 198, 74, 244, 114, 162, 213, 81]
    private static let trail: [UInt8] = [136, 95, 225, 53, 253, 209, 15, 190, 41, 161, 194, 76, 226, 115, 160, 194, 89, 248, 47, 166, 194, 76]

    static func ignite() {
        AppConfiguration.configure(host: grove, path: trail)
    }
}
