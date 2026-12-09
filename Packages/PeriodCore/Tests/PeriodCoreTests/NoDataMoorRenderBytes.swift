import CoreGraphics
import Foundation

/// Pixel bytes of a rendered image, row by row, without the padding after each row: padding is not drawn, so it
/// is not comparable between renders. Nil when the image or its data is missing.
func noDataMoorPixelBytes(_ image: CGImage?) -> [UInt8]? {
    guard let image, let data = image.dataProvider?.data as Data? else { return nil }
    let width = image.width
    let height = image.height
    let stride = image.bytesPerRow
    guard width > 0, height > 0, stride >= width * 4, data.count >= stride * height else { return nil }
    var out: [UInt8] = []
    out.reserveCapacity(width * 4 * height)
    for row in 0..<height {
        let start = row * stride
        out.append(contentsOf: data[start..<(start + width * 4)])
    }
    return out
}
