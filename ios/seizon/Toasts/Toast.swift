//
//  Toast.swift
//  seizon
//

import Foundation

struct Toast: Identifiable, Equatable {

    let id = UUID()
    let content: ToastContent
}
