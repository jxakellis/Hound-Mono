//
//  HoundLiveActivityBundle.swift
//  HoundWidgets
//
//  Created by Jonathan Xakellis on 9/12/25.
//  Copyright © 2025 Jonathan Xakellis. All rights reserved.
//

#if canImport(WidgetKit) && !canImport(UIKit)
import SwiftUI
import WidgetKit

@main
struct HoundLiveActivityBundle: WidgetBundle {
    var body: some Widget {
        if #available(iOS 16.1, *) {
            HoundLiveActivityLiveActivity()
        }
    }
}
#endif
