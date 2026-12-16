//
//  DownloadManager.h
//  Vienna
//
//  Created by Steve on 10/7/05.
//  Copyright (c) 2004-2005 Steve Palmer. All rights reserved.
//
//  Licensed under the Apache License, Version 2.0 (the "License");
//  you may not use this file except in compliance with the License.
//  You may obtain a copy of the License at
//
//  http://www.apache.org/licenses/LICENSE-2.0
//
//  Unless required by applicable law or agreed to in writing, software
//  distributed under the License is distributed on an "AS IS" BASIS,
//  WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
//  See the License for the specific language governing permissions and
//  limitations under the License.
//

@import Cocoa;

@class DownloadItem;
@class VNAFileAccess;

NS_ASSUME_NONNULL_BEGIN

@interface DownloadManager : NSObject

@property (class, readonly, nonatomic) DownloadManager *sharedInstance NS_SWIFT_NAME(shared);

@property (readonly, nonatomic) NSArray<DownloadItem *> *downloadsList;
@property (readonly, nonatomic) BOOL hasActiveDownloads;

- (void)clearList;
- (void)cancelItem:(DownloadItem *)item;
- (void)removeItem:(DownloadItem *)item;

// The user will be asked to choose a downloads folder, if necessary.
- (void)downloadFileAtURL:(NSURL *)url;
- (void)downloadFileAtURL:(NSURL *)url suggestedFilename:(NSString *)filename;

// This method will return nil if the user has not chosen a downloads folder,
// if the file was not found or if no file URL could be retrieved.
- (nullable VNAFileAccess *)fileAccessForDownloadURL:(NSURL *)url;

@end

NS_ASSUME_NONNULL_END
