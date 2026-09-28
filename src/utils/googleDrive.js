const uploadMediaWithProgress = (file, accessToken, onProgress) => (
  new Promise((resolve, reject) => {
    const xhr = new XMLHttpRequest();
    xhr.open('POST', 'https://www.googleapis.com/upload/drive/v3/files?uploadType=media');
    xhr.setRequestHeader('Authorization', `Bearer ${accessToken}`);
    xhr.setRequestHeader('Content-Type', file.type || 'audio/mpeg');
    xhr.timeout = 180000; // 3 min timeout per track

    xhr.upload.onprogress = (event) => {
      if (!event.lengthComputable || typeof onProgress !== 'function') return;
      onProgress({
        loadedBytes: event.loaded,
        totalBytes: event.total,
      });
    };

    xhr.onload = () => {
      if (xhr.status >= 200 && xhr.status < 300) {
        try {
          resolve(JSON.parse(xhr.responseText));
        } catch {
          reject(new Error('Failed to parse Google Drive upload response'));
        }
        return;
      }
      reject(new Error(`Failed to upload file to Google Drive (${xhr.status}): ${xhr.responseText || xhr.statusText}`));
    };

    xhr.onerror = () => reject(new Error('Network error during Google Drive upload'));
    xhr.ontimeout = () => reject(new Error('Google Drive upload timed out after 3 minutes'));
    xhr.send(file);
  })
);

export const uploadFileToDrive = async (file, accessToken, onProgress, appProperties = null, preferredName = null) => {
  const fileName = preferredName || file?.name || file?.title || 'track.mp3';
  const fileSize = Number(file?.size || 0);

  // 1. Check if file with same name already exists on Drive
  const escapedName = fileName.replace(/\\/g, '\\\\').replace(/'/g, "\\'");
  const query = encodeURIComponent(
    `name='${escapedName}' and mimeType contains 'audio/' and trashed=false`
  );
  try {
    const checkRes = await fetch(
      `https://www.googleapis.com/drive/v3/files?q=${query}&fields=files(id,name,size)`,
      { headers: { Authorization: `Bearer ${accessToken}` } }
    );
    if (checkRes.ok) {
      const existing = await checkRes.json();
      const matchingFile = existing.files?.find(f => {
        if (fileSize > 0 && Number(f.size) > 0) {
          return Math.abs(Number(f.size) - fileSize) < 1024 * 1024;
        }
        return true;
      });
      if (matchingFile) {
        return { id: matchingFile.id, name: fileName, skipped: true };
      }
    }
  } catch (e) {
    // If the check fails, proceed with upload anyway
    console.warn('Drive duplicate check failed, uploading anyway:', e);
  }

  // Convert ElectronFile or non-Blob object to Blob so XHR sends real audio data
  let uploadPayload = file;
  if (!(file instanceof Blob) && typeof file?.arrayBuffer === 'function') {
    const buffer = await file.arrayBuffer();
    uploadPayload = new Blob([buffer], { type: file.type || 'audio/mpeg' });
  }

  // 2. Simple media upload with real transfer progress
  const data = await uploadMediaWithProgress(uploadPayload, accessToken, onProgress);
  const fileId = data.id;

  // 3. Update metadata to set correct file name
  const bodyData = { name: fileName };
  if (appProperties) {
    bodyData.appProperties = appProperties;
  }

  const metaRes = await fetch(`https://www.googleapis.com/drive/v3/files/${fileId}`, {
    method: 'PATCH',
    headers: {
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(bodyData),
  });

  if (!metaRes.ok) {
    const errorText = await metaRes.text();
    throw new Error(`Failed to update file metadata (${metaRes.status}): ${errorText}`);
  }

  return metaRes.json();
};

export const listDriveAudioFiles = async (accessToken) => {
  const query = encodeURIComponent("mimeType contains 'audio/' and trashed = false");
  const allFiles = [];
  let pageToken = null;

  do {
    const tokenParam = pageToken ? `&pageToken=${encodeURIComponent(pageToken)}` : '';
    const res = await fetch(
      `https://www.googleapis.com/drive/v3/files?q=${query}&fields=nextPageToken,files(id,name,mimeType,size,appProperties)&pageSize=1000&orderBy=name${tokenParam}`,
      { headers: { Authorization: `Bearer ${accessToken}` } }
    );

    if (!res.ok) {
      const errText = await res.text().catch(() => '');
      throw new Error(`Failed to list files from Google Drive (${res.status}): ${errText || res.statusText}`);
    }

    const data = await res.json();
    if (data.files) allFiles.push(...data.files);
    pageToken = data.nextPageToken || null;
  } while (pageToken);

  return allFiles;
};

export const getDriveStorageQuota = async (accessToken) => {
  const fields = encodeURIComponent('storageQuota,user(emailAddress,displayName)');
  const res = await fetch(`https://www.googleapis.com/drive/v3/about?fields=${fields}`, {
    headers: {
      Authorization: `Bearer ${accessToken}`,
    },
  });

  if (!res.ok) {
    const errorText = await res.text().catch(() => '');
    throw new Error(`Failed to load Google Drive storage quota (${res.status}): ${errorText}`);
  }

  return res.json();
};

export const downloadFileFromDrive = async (fileId, fileName, mimeType, accessToken) => {
  const res = await fetch(`https://www.googleapis.com/drive/v3/files/${fileId}?alt=media`, {
    headers: {
      Authorization: `Bearer ${accessToken}`,
    },
  });

  if (!res.ok) {
    const errorText = await res.text().catch(() => '');
    throw new Error(`Failed to download file from Google Drive (${res.status}): ${errorText}`);
  }

  const blob = await res.blob();
  return new File([blob], fileName, { type: mimeType });
};

export const grantDriveFilePermission = async (fileId, accessToken) => {
  try {
    const res = await fetch(`https://www.googleapis.com/drive/v3/files/${fileId}/permissions`, {
      method: 'POST',
      headers: {
        Authorization: `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        role: 'reader',
        type: 'anyone',
      }),
    });
    if (!res.ok) {
      throw new Error(`Failed to grant permissions: ${await res.text()}`);
    }
    return true;
  } catch (err) {
    console.error("Error granting drive permissions:", err);
    return false;
  }
};

export const getDriveStreamUrl = (fileId, accessToken) => {
  if (!fileId) return null;
  return `https://www.googleapis.com/drive/v3/files/${fileId}?alt=media&access_token=${accessToken}`;
};

export const updateDriveFileMetadata = async (fileId, accessToken, { name, appProperties } = {}) => {
  const bodyData = {};
  if (name) bodyData.name = name;
  if (appProperties) bodyData.appProperties = appProperties;

  const res = await fetch(`https://www.googleapis.com/drive/v3/files/${fileId}`, {
    method: 'PATCH',
    headers: {
      Authorization: `Bearer ${accessToken}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify(bodyData),
  });

  if (!res.ok) {
    const errorText = await res.text().catch(() => '');
    throw new Error(`Failed to update Drive file metadata (${res.status}): ${errorText}`);
  }

  return res.json();
};

