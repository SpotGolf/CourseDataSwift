import XCTest
import SwiftData
import CourseDataSwift

@Model final class CoordinateRecord {
    var coordinate: Coordinate
    init(_ coordinate: Coordinate) { self.coordinate = coordinate }
}

@Model final class LocationRecord {
    var location: CourseLocation
    init(_ location: CourseLocation) { self.location = location }
}

@Model final class PathRecord {
    var path: CoordinatePath
    init(_ path: CoordinatePath) { self.path = path }
}

@Model final class SurfaceRecord {
    var surface: ElevationSurface
    init(_ surface: ElevationSurface) { self.surface = surface }
}

@Model final class HoleRecord {
    var hole: Hole
    init(_ hole: Hole) { self.hole = hole }
}

@Model final class FeaturesRecord {
    var features: [Feature]
    init(_ features: [Feature]) { self.features = features }
}

@Model final class GenderRecord {
    var gender: Gender
    init(_ gender: Gender) { self.gender = gender }
}

@Model final class SourceRecord {
    var source: CourseSource
    init(_ source: CourseSource) { self.source = source }
}

@Model final class CourseRecord {
    var course: Course
    init(_ course: Course) { self.course = course }
}

/// Saves each type in a SwiftData store on disk, then reads it back with a new container.
final class SwiftDataTests: XCTestCase {
    private let path = CoordinatePath([
        Coordinate(lat: 39.9401, lon: -105.0271, ele: 1600.25),
        Coordinate(lat: 39.9402, lon: -105.0272),
        Coordinate(lat: 39.9401, lon: -105.0273, ele: 1600.75)
    ])

    private let location = CourseLocation(
        address: "4380 W 144th Ave",
        city: "Broomfield",
        state: "CO",
        country: "US",
        coordinate: Coordinate(lat: 39.9397, lon: -105.0267, ele: 1600.5)
    )

    private let surface = ElevationSurface(
        origin: Coordinate(lat: 39.9401, lon: -105.0273),
        columns: 3,
        elevations: [nil, 1600.12, 1600.15, 1600.09, 1600.11, nil]
    )

    private var hole: Hole {
        Hole(number: 1, par: 4, yardages: ["Blue": 401], features: [1],
             comboTees: ["Blue/White": "Blue"], centerline: 2)
    }

    private var storeURL: URL!

    override func setUp() {
        storeURL = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).store")
    }

    override func tearDown() {
        for suffix in ["", "-shm", "-wal"] {
            try? FileManager.default.removeItem(at: URL(fileURLWithPath: storeURL.path + suffix))
        }
    }

    private func saveAndFetch<T: PersistentModel>(_ record: T) throws -> T? {
        let schema = Schema([T.self])
        let configuration = ModelConfiguration(schema: schema, url: storeURL)
        let context = ModelContext(try ModelContainer(for: schema, configurations: configuration))
        context.insert(record)
        try context.save()

        let freshContext = ModelContext(try ModelContainer(for: schema, configurations: configuration))
        return try freshContext.fetch(FetchDescriptor<T>()).first
    }

    func testCoordinate() throws {
        let coordinate = Coordinate(lat: 39.9397, lon: -105.0267, ele: 1600.5)
        XCTAssertEqual(try saveAndFetch(CoordinateRecord(coordinate))?.coordinate, coordinate)
    }

    func testCoordinateWithoutElevation() throws {
        let coordinate = Coordinate(lat: 39.9397, lon: -105.0267)
        XCTAssertEqual(try saveAndFetch(CoordinateRecord(coordinate))?.coordinate, coordinate)
    }

    func testCourseLocation() throws {
        XCTAssertEqual(try saveAndFetch(LocationRecord(location))?.location, location)
    }

    func testCoordinatePath() throws {
        XCTAssertEqual(try saveAndFetch(PathRecord(path))?.path, path)
    }

    func testElevationSurface() throws {
        XCTAssertEqual(try saveAndFetch(SurfaceRecord(surface))?.surface, surface)
    }

    func testHole() throws {
        XCTAssertEqual(try saveAndFetch(HoleRecord(hole))?.hole, hole)
    }

    func testFeatures() throws {
        let features = [
            Feature(id: 1, type: .green, polygon: path, osmID: "w123456789", surface: surface),
            Feature(id: 2, type: .bunker, polygon: []),
            Feature(id: 3, type: .centerline, polygon: path, osmID: "w987654321")
        ]
        XCTAssertEqual(try saveAndFetch(FeaturesRecord(features))?.features, features)
    }

    func testGender() throws {
        XCTAssertEqual(try saveAndFetch(GenderRecord(.female))?.gender, .female)
    }

    func testCourseSource() throws {
        XCTAssertEqual(try saveAndFetch(SourceRecord(.openGolfAPI))?.source, .openGolfAPI)
    }

    func testCourseWithoutOptionalValues() throws {
        let course = Course(name: "The Broadlands Golf Course", location: location)
        XCTAssertEqual(try saveAndFetch(CourseRecord(course))?.course, course)
    }

    func testCourse() throws {
        let course = Course(
            name: "The Broadlands Golf Course",
            clubName: "Broadlands",
            source: .openGolfAPI,
            sourceIDs: ["19198"],
            osmID: "w555555555",
            location: location,
            tees: [TeeDefinition(name: "Blue", color: "#0000FF")],
            comboTees: [ComboTeeDefinition(name: "Blue/White", tees: ["Blue", "White"])],
            features: [
                Feature(id: 1, type: .green, polygon: path, osmID: "w123456789", surface: surface),
                Feature(id: 2, type: .centerline, polygon: path, osmID: "w987654321")
            ],
            subCourses: [
                SubCourse(
                    name: "Front",
                    holes: [hole],
                    tees: ["Blue": SubCourseTee(male: TeeInformation(rating: 37.6, slope: 134))],
                    comboTees: ["Blue/White": SubCourseTee(female: TeeInformation(totalYards: 3100))]
                )
            ]
        )
        XCTAssertEqual(try saveAndFetch(CourseRecord(course))?.course, course)
    }
}
