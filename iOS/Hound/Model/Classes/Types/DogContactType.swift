//
//  DogContactType.swift
//  Hound
//
//  Created by Jonathan Xakellis on 9/10/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

import Foundation

// TODO DC change this type to match the type in the backend
final class DogContactType: NSObject, NSCoding, Comparable {
    
    // MARK: - Comparable
    
    static func < (lhs: DogContactType, rhs: DogContactType) -> Bool {
        if lhs.dogContactTypeId != rhs.dogContactTypeId {
            return lhs.dogContactTypeId < rhs.dogContactTypeId
        }
        return lhs.dogContactTypeName < rhs.dogContactTypeName
    }
    
    // TODO DC add isEqual conformance
    
    // MARK: - NSCoding
    
    required convenience init?(coder aDecoder: NSCoder) {
        let id = aDecoder.decodeInteger(forKey: Constant.Key.dogContactTypeId.rawValue)
        let name = aDecoder.decodeObject(forKey: Constant.Key.dogContactTypeName.rawValue) as? String ?? ""
        let fields = aDecoder.decodeObject(forKey: Constant.Key.dogContactTypeFields.rawValue) as? [String] ?? []
        self.init(dogContactTypeId: id, dogContactTypeName: name, supportedFields: fields)
    }
    
    func encode(with aCoder: NSCoder) {
        aCoder.encodeRigid(dogContactTypeId, forKey: Constant.Key.dogContactTypeId.rawValue)
        aCoder.encodeRigid(dogContactTypeName, forKey: Constant.Key.dogContactTypeName.rawValue)
        aCoder.encodeRigid(supportedFields, forKey: Constant.Key.dogContactTypeFields.rawValue)
    }
    
    // MARK: - Properties
    
    private(set) var dogContactTypeId: Int = 0
    private(set) var dogContactTypeName: String = ""
    private(set) var supportedFields: [String] = []
    
    // MARK: - Init
    
    init(dogContactTypeId: Int, dogContactTypeName: String, supportedFields: [String]) {
        self.dogContactTypeId = dogContactTypeId
        self.dogContactTypeName = dogContactTypeName
        self.supportedFields = supportedFields
        super.init()
    }
    
    convenience init?(fromBody: JSONResponseBody) {
        guard let id = fromBody[Constant.Key.dogContactTypeId.rawValue].decodeAsInt(),
              let name = fromBody[Constant.Key.dogContactTypeName.rawValue].decodeAsString() else {
            return nil
        }
        let fields = fromBody[Constant.Key.dogContactTypeFields.rawValue] as? [String] ?? []
        self.init(dogContactTypeId: id, dogContactTypeName: name, supportedFields: fields)
    }
    
    // MARK: - Functions
    
    static func find(dogContactTypeId: Int) -> DogContactType {
        guard let found = GlobalTypes.shared.dogContactTypes.first(where: { $0.dogContactTypeId == dogContactTypeId }) else {
            HoundLogger.general.error("DogContactType.find: No DogContactType found for id \(dogContactTypeId). Returning default DogContactType.")
            return GlobalTypes.shared.dogContactTypes[0]
        }
        return found
    }
    
}
