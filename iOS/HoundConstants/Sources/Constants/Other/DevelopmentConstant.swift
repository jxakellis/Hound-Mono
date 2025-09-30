//
//  DevelopmentConstant.swift
//  HoundConstants
//
//  Created by Jonathan Xakellis on 7/17/22.
//  Copyright © 2023 Jonathan Xakellis. All rights reserved.
//

import Foundation

private enum LocalConstant {
    static let touchIndicatorInfoPlistKey = "TouchIndicatorEnabled"
}

extension Constant {
    public enum Development {
        public static let isProductionEnvironment: Bool = {
#if DEBUG
            return false
#else
            return true
#endif
        }()

        /// True if the server we are contacting is our Ubuntu AWS instance, false if we are local hosting off personal computer
        public static let isProductionServer: Bool = {
#if DEBUG
            // Return true to connect to AWS EC2 instance
            // Return false to connect to local
            return true
#else
            // MARK: ALWAYS RETURN TRUE, WANT PROD SERVER FOR RELEASE
            return true
#endif
        }()

        /// True if we are contacting the production environment side of our server, false if we are contacting the development side
        public static let isProductionDatabase: Bool = {
#if DEBUG
            // MARK: ALWAYS RETURN FALSE, WANT DEV DATABASE FOR DEBUG
            return false
#else
            // MARK: ALWAYS RETURN TRUE, WANT PROD DATABASE FOR RELEASE
            return true
#endif
        }()

        /// All Hound servers, development or producton, support HTTPS only
        private static let urlScheme: String = isProductionServer ? "https://" : "http://"
        /// The production server is attached to a real domain name, whereas our development server is off the local network
        private static let urlDomainName: String = {
            if isProductionServer, isProductionDatabase {
                return "api.houndorganizer.com"
            }
            else if isProductionServer, !isProductionDatabase {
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
        public static let url: String = urlScheme + urlDomainName + urlPort + urlAppPath
        /// The interval at which the date picker should display minutes. Use this property to set the interval displayed by the minutes wheel (for example, 15 minutes). The interval value must be evenly divided into 60; if it is not, the default value is used. The default and minimum values are 1; the maximum value is 30.
        public static let minuteInterval = isProductionDatabase ? 5 : 1

        public static let isTouchIndicatorEnabled: Bool = {
#if DEBUG
            // Return true to see touch indicator
            return false
#else
            // MARK: ALWAYS RETURN FALSE, WANT DISABLED FOR RELEASE
            return false
#endif
        }()

        public static let googleClientID: String = {
            guard let v = Bundle.main.object(forInfoDictionaryKey: "GIDClientID") as? String, !v.isEmpty else {
                fatalError("Missing GIDClientID in Info.plist")
            }
            return v
        }()

        public static let googleServerClientID: String = {
            guard let v = Bundle.main.object(forInfoDictionaryKey: "GIDServerClientID") as? String, !v.isEmpty else {
                fatalError("Missing GIDServerClientID in Info.plist")
            }
            return v
        }()

        //        public static let facebookAppID: String = {
        //            guard let v = Bundle.main.object(forInfoDictionaryKey: "FacebookAppID") as? String, !v.isEmpty else {
        //                fatalError("Missing FacebookAppID in Info.plist")
        //            }
        //            return v
        //        }()
        //
        //        public static let facebookClientToken: String = {
        //            guard let v = Bundle.main.object(forInfoDictionaryKey: "FacebookClientToken") as? String, !v.isEmpty else {
        //                fatalError("Missing FacebookClientToken in Info.plist")
        //            }
        //            return v
        //        }()
    }
}
