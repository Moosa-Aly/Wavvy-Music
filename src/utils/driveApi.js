// Mock implementation of Google Drive API for Wavvy Music
// In production, this uses the Google API Client Library (gapi)

export const driveApi = {
  createWavvyFolder: async (token) => {
    console.log("Mock: Checking/Creating 'Wavvy Music' folder in Drive...");
    return new Promise(resolve => setTimeout(() => resolve("mock_folder_id"), 800));
  },

  uploadTrack: async (file, token, folderId) => {
    console.log(`Mock: Uploading ${file.name} to Drive...`);
    return new Promise(resolve => setTimeout(() => resolve("mock_file_id"), 1500));
  },

  listCloudTracks: async (token, folderId) => {
    console.log("Mock: Listing files from Drive...");
    return new Promise(resolve => setTimeout(() => resolve([]), 1000));
  }
};
