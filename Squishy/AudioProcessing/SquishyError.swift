//
//  SquishyError.swift
//  Squishy
//
//  Created by Stuart Rankin on 12/1/26.
//

import Foundation

struct SquishyError: LocalizedError
{
    let message: String
    
    init(_ message: String)
    {
        self.message = message
    }
    
    var errorDescription: String?
    {
        return message
    }
}
