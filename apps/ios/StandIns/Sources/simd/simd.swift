public func simd_distance(_ a: SIMD3<Double>, _ b: SIMD3<Double>) -> Double { simd_length(a - b) }
public func simd_length(_ a: SIMD3<Double>) -> Double { (a * a).sum().squareRoot() }
