//
//  FileAccess.swift
//  Vienna
//
//  Copyright 2017-2019, 2021, 2023, 2026 Eitot
//
//  Licensed under the Apache License, Version 2.0 (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//  https://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//  See the License for the specific language governing permissions and
//  limitations under the License.
//

import Foundation
import os.log

/// This object encapsulates security-scoped resources by resolving bookmark
/// data or creating bookmark data from a security-scoped file URL and keeping
/// track of access to the resource for the lifetime of the object.
@objc(VNAFileAccess)
final class FileAccess: NSObject {

    // MARK: Initialization

    /// The file URL with granted access.
    @objc let fileURL: URL

    /// The bookmark data to resolve the file URL. If `didRefreshBookmarkData`
    /// is `true`, this is the refreshed bookmark data.
    @objc let bookmarkData: Data

    /// Whether the bookmark data used to create the object was refreshed. If
    /// `true`, `bookmarkData` will be the refreshed data.
    @objc let didRefreshBookmarkData: Bool

    /// Creates a file access object from the given bookmark data.
    ///
    /// - Parameter bookmarkData: The bookmark data that was previously created.
    /// - Throws: Throws an error when the bookmark data cannot be resolved into
    ///     a file URL or when the security-scoped resource cannot be accessed.
    @objc
    init(bookmarkData: Data) throws {
        var isStale = false
        fileURL = try Self.resolveBookmarkData(
            bookmarkData,
            isStale: &isStale
        )
        if isStale {
            self.bookmarkData = try Self.bookmarkData(from: fileURL)
            didRefreshBookmarkData = true
        } else {
            self.bookmarkData = bookmarkData
            didRefreshBookmarkData = false
        }

        // startAccessingSecurityScopedResource() is balanced out by deinit,
        // where stopAccessingSecurityScopedResource() is called.
        guard fileURL.startAccessingSecurityScopedResource() else {
            os_log("Unable to start accessing security-scoped URL", log: .fileAccess, type: .error)
            throw FileAccessError.resourceNotAccessed
        }
    }

    /// Creates a file access object from the given file URL.
    ///
    /// - Parameter fileURL: The URL for which to create a file access object.
    /// - Throws: Throws an error when the file URL cannot be converted into a
    ///     security-scoped URL or when the security-scoped resource cannot be
    ///     accessed.
    @objc
    convenience init(fileURL: URL) throws {
        let bookmarkData = try Self.bookmarkData(from: fileURL)
        try self.init(bookmarkData: bookmarkData)
    }

    deinit {
        fileURL.stopAccessingSecurityScopedResource()
    }

    // MARK: Creating and resolving bookmarks

    private static func bookmarkData(from fileURL: URL) throws -> Data {
        do {
            let data = try fileURL.bookmarkData(
                options: .withSecurityScope,
                includingResourceValuesForKeys: nil,
                relativeTo: nil
            )
            return data
        } catch let error as CocoaError where error.code == .fileReadUnknown {
            let desc = error.userInfo[NSDebugDescriptionErrorKey] as? String ?? "unknown"
            os_log("Unable to create bookmark. Reason: %@", log: .fileAccess, type: .fault, desc)
            throw error
        } catch {
            os_log("Unable to create bookmark with unhandled error", log: .fileAccess, type: .fault)
            throw error
        }
    }

    private static func resolveBookmarkData(
        _ bookmarkData: Data,
        isStale: inout Bool
    ) throws -> URL {
        do {
            let url = try URL(
                resolvingBookmarkData: bookmarkData,
                options: .withSecurityScope,
                relativeTo: nil,
                bookmarkDataIsStale: &isStale
            )
            return url
        } catch let error as CocoaError where error.code == .fileReadUnknown {
            let desc = error.userInfo[NSDebugDescriptionErrorKey] as? String ?? "unknown"
            os_log("Unable to resolve bookmark. Reason: %@", log: .fileAccess, type: .fault, desc)
            throw error
        } catch {
            os_log(
                "Unable to resolve bookmark with unhandled error",
                log: .fileAccess,
                type: .fault
            )
            throw error
        }
    }

    // MARK: Error handling

    enum FileAccessError: Int, Error {
        case resourceNotAccessed
    }
}

// MARK: - Private extensions

extension OSLog {

    fileprivate static let fileAccess = OSLog(subsystem: "--", category: "FileAccess")

}
