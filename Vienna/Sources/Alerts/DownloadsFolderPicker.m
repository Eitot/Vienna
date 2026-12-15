//
//  DownloadsFolderPicker.m
//  Vienna
//
//  Copyright 2026 Eitot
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

#import "DownloadsFolderPicker.h"

#import "NSFileManager+Paths.h"
#import "Vienna-Swift.h"

@interface VNADownloadsFolderPicker () <NSOpenSavePanelDelegate>

// This must not be nil when ‑presentWithDefaultDirectoryURL: returned YES.
@property (nullable, nonatomic) VNAFileAccess *folderAccess;

@end

@implementation VNADownloadsFolderPicker

// MARK: Accessors

- (NSURL *)initialURL
{
    if (!_initialURL) {
        _initialURL = NSFileManager.defaultManager.vna_downloadsDirectory;
    }
    return _initialURL;
}

// MARK: Public methods

- (nullable VNAFileAccess *)chooseFolder
{
    if ([self presentWithDefaultDirectoryURL:self.initialURL]) {
        return self.folderAccess;
    } else {
        return nil;
    }
}

// MARK: Private methods

// When this method returns YES, selectedURL should be set.
- (BOOL)presentWithDefaultDirectoryURL:(NSURL *)directoryURL
{
    NSOpenPanel *openPanel = [NSOpenPanel openPanel];
    openPanel.delegate = self;
    openPanel.canChooseFiles = NO;
    openPanel.canChooseDirectories = YES;
    openPanel.canCreateDirectories = YES;
    openPanel.allowsMultipleSelection = NO;
    openPanel.prompt =
        NSLocalizedString(@"Select", @"Label of a button on an open panel");
    openPanel.message =
        NSLocalizedString(@"Choose a folder for saving downloaded files.",
                          @"Message at the top of an open panel");
    openPanel.directoryURL = directoryURL;

    NSModalResponse result = [openPanel runModal];

    if (result == NSModalResponseOK) {
        NSURL *selectedURL = openPanel.URL;
        NSAssert(selectedURL,
                 @"URL should not be nil, because the open panel returned "
                 @"status OK and multiple selection was not allowed");
        VNAFileAccess *folderAccess =
            [[VNAFileAccess alloc] initWithFileURL:selectedURL
                                             error:NULL];
        // NSOpenPanel returns a URL with security-scoped access. This access
        // needs to be relinquished here.
        [selectedURL stopAccessingSecurityScopedResource];
        if (folderAccess) {
            self.folderAccess = folderAccess;
            return YES;
        }
        // If the file access object could not be created, assume that the user
        // does not have permission. Perhaps another error should be presented.
        return [self presentWithDefaultDirectoryURL:selectedURL];
    } else {
        return NO;
    }
}

// MARK: - NSOpenSavePanelDelegate

- (BOOL)panel:(id)sender shouldEnableURL:(NSURL *)url
{
    return [NSFileManager.defaultManager isWritableFileAtPath:url.path];
}

- (BOOL)panel:(id)sender validateURL:(NSURL *)url error:(NSError **)outError
{
    NSFileManager *fileManager = NSFileManager.defaultManager;
    BOOL isWritable = [fileManager isWritableFileAtPath:url.path];
    if (!isWritable) {
        NSString *localizedErrorDescription = NSLocalizedString(
            @"This folder can’t be selected because you don’t have permission.",
            @"Message text of a modal alert");
        NSDictionary *userInfoDictionary = @{
            NSLocalizedDescriptionKey: localizedErrorDescription
        };
        if (outError) {
            *outError = [NSError errorWithDomain:NSCocoaErrorDomain
                                            code:NSFileWriteNoPermissionError
                                        userInfo:userInfoDictionary];
        }
    }
    return isWritable;
}

@end
