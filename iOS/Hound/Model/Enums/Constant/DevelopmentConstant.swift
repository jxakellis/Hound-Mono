//
//  DevelopmentConstant.swift
//  Hound
//
//  Created by Jonathan Xakellis on 7/17/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

public enum DevelopmentConstant {
    static let isProduction: Bool = {
        #if DEBUG
            return false
        #else
            return true
        #endif
    }()

    /// True if the server we are contacting is our Ubuntu AWS instance, false if we are local hosting off personal computer
    static let isProductionAWSServer: Bool = {
        #if DEBUG
            HoundLogger.general.debug("DEBUG configuration for server")
            // Return true to connect to AWS EC2 instance
            // Return false to connect to local
            return true
        #else
            HoundLogger.general.debug("RELEASE configuration for server")

            // MARK: ALWAYS RETURN TRUE, WANT PROD SERVER FOR RELEASE

            return true
        #endif
    }()

    /// True if we are contacting the production environment side of our server, false if we are contacting the development side
    static let isProductionDatabase: Bool = {
        #if DEBUG
            HoundLogger.general.debug("DEBUG configuration for database")

            // MARK: ALWAYS RETURN FALSE, WANT DEV DATABASE FOR DEBUG

            return false
        #else
            HoundLogger.general.debug("RELEASE configuration for database")

            // MARK: ALWAYS RETURN TRUE, WANT PROD DATABASE FOR RELEASE

            return true
        #endif
    }()

    /// All Hound servers, development or producton, support HTTPS only
    private static let urlScheme: String = isProductionAWSServer ? "https://" : "http://"
    /// The production server is attached to a real domain name, whereas our development server is off the local network
    private static let urlDomainName: String = {
        if isProductionAWSServer, isProductionDatabase {
            return "api.houndorganizer.com"
        }
        else if isProductionAWSServer, !isProductionDatabase {
            return "development.houndorganizer.com"
        }
        else {
            return "0.0.0.0"
        }
    }()

    /// The production server uses https on port 443 for the production database and 8443 for the development database. The development server always uses http on port 80.
    private static let urlPort: String = ":443"
    /// All Hound app requests go under the app path
    private static let urlAppPath: String = "/app"
    /// The base url that api requests go to
    static let url: String = urlScheme + urlDomainName + urlPort + urlAppPath
    /// The interval at which the date picker should display minutes. Use this property to set the interval displayed by the minutes wheel (for example, 15 minutes). The interval value must be evenly divided into 60; if it is not, the default value is used. The default and minimum values are 1; the maximum value is 30.
    static let minuteInterval = isProductionDatabase ? 5 : 1

    static let googleClientID: String = {
        guard let v = Bundle.main.object(forInfoDictionaryKey: "GIDClientID").decodeAsString(), !v.isEmpty else {
            fatalError("Missing GIDClientID in Info.plist")
        }
        return v
    }()
    
    static let googleServerClientID: String = {
        guard let v = Bundle.main.object(forInfoDictionaryKey: "GIDServerClientID").decodeAsString(), !v.isEmpty else {
            fatalError("Missing GIDServerClientID in Info.plist")
        }
        return v
    }()
}
