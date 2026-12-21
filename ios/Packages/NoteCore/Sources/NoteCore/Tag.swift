import Foundation
import SwiftData

@Model
public final class Tag {
    public var name: String = ""
    public var notes: [Note]? = []

    public init(name: String = "") {
        self.name = name
    }
}
