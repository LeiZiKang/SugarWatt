import XCTest
@testable import KangChargeCore
@testable import KangChargeUI

final class LiveLoadChartGeometryTests: XCTestCase {
    func testEmptyAndSinglePointNormalization() {
        let empty = LiveLoadChartGeometry(points: [])
        XCTAssertEqual(empty.yUpperBound, 15, accuracy: 0.001)
        XCTAssertEqual(empty.yTicks, [15, 10, 5, 0])
        XCTAssertTrue(empty.normalizedPoints(in: CGRect(x: 0, y: 0, width: 200, height: 100)).isEmpty)
        XCTAssertTrue(empty.xTicks().isEmpty)

        let t0 = Date(timeIntervalSince1970: 1_764_150_000)
        let single = LiveLoadChartGeometry(points: [PowerPoint(date: t0, watts: 0)])
        let rect = CGRect(x: 2, y: 4, width: 200, height: 100)
        let pts = single.normalizedPoints(in: rect)
        XCTAssertEqual(pts.count, 1)
        XCTAssertTrue(pts[0].x.isFinite && pts[0].y.isFinite)
        XCTAssertEqual(pts[0].x, rect.midX, accuracy: 0.001)
        XCTAssertEqual(pts[0].y, rect.maxY, accuracy: 0.001)
    }

    func testIdenticalTimestampsAndNonFiniteWattsStayFiniteAndInBounds() {
        let t0 = Date(timeIntervalSince1970: 1_764_150_000)
        let geo = LiveLoadChartGeometry(points: [
            PowerPoint(date: t0, watts: .nan),
            PowerPoint(date: t0, watts: 45),
            PowerPoint(date: t0, watts: .infinity),
        ])
        let rect = CGRect(x: 0, y: 0, width: 300, height: 120)
        let pts = geo.normalizedPoints(in: rect)
        XCTAssertEqual(pts.count, 3)
        for pt in pts {
            XCTAssertTrue(pt.x.isFinite && pt.y.isFinite)
            XCTAssertGreaterThanOrEqual(pt.x, rect.minX)
            XCTAssertLessThanOrEqual(pt.x, rect.maxX)
            XCTAssertGreaterThanOrEqual(pt.y, rect.minY)
            XCTAssertLessThanOrEqual(pt.y, rect.maxY)
        }
        XCTAssertEqual(geo.nearestPoint(atX: 150, in: rect)?.watts, 45)
    }

    func testNormalRangeTicksAndNearestHitTesting() {
        let t0 = Date(timeIntervalSince1970: 1_764_150_000)
        let points = [
            PowerPoint(date: t0, watts: 10),
            PowerPoint(date: t0.addingTimeInterval(60), watts: 50),
            PowerPoint(date: t0.addingTimeInterval(120), watts: 100),
        ]
        let geo = LiveLoadChartGeometry(points: points)
        XCTAssertEqual(geo.yUpperBound, 150, accuracy: 0.001)
        XCTAssertEqual(geo.yTicks, [150, 100, 50, 0])
        XCTAssertEqual(geo.xTicks(count: 4).count, 4)

        let rect = CGRect(x: 10, y: 5, width: 200, height: 100)
        XCTAssertNil(geo.nearestPoint(atX: 5, in: rect))
        XCTAssertNil(geo.nearestPoint(atX: 220, in: rect))
        XCTAssertEqual(geo.nearestPoint(atX: 10, in: rect)?.date, t0)
        XCTAssertEqual(geo.nearestPoint(atX: 110, in: rect)?.date, t0.addingTimeInterval(60))
        XCTAssertEqual(geo.nearestPoint(atX: 210, in: rect)?.date, t0.addingTimeInterval(120))
    }
}
