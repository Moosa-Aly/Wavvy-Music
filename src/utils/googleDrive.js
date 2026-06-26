const uploadMediaWithProgress = (file, accessToken, onProgress) => (
  new Promise((resolve, reject) => {
    const xhr = new XMLHttpRequest();
    xhr.open('POST', 'https://www.googleapis.com/upload/drive/v3/files?uploadType=media');
    xhr.setRequestHeader('Authorization', `Bearer ${accessToken}`);
    xhr.setRequestHeader('Content-Type', file.type || 'audio/mpeg');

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
      reject(new Error(`Failed to upload file to Google Drive: ${xhr.responseText || xhr.statusText}`));
    };

    xhr.onerror = () => reject(new Error('Network error during Google Drive upload'));
    xhr.send(file);
  })
);

export const uploadFileToDrive = async (file, accessToken, onProgress, appProperties = null) => {
  // 1. Check if file with same name already exists on Drive
  const escapedName = file.name.replace(/\\/g, '\\\\').replace(/'/g, "\\'");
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
      // If same name AND same size exists, skip (it's a duplicate)
      if (existing.files?.some(f => Number(f.size) === file.size)) {
        return { id: existing.files[0].id, name: file.name, skipped: true };
      }
    }
  } catch (e) {
    // If the check fails, proceed with upload anyway
    console.warn('Drive duplicate check failed, uploading anyway:', e);
  }

  // 2. Simple media upload with real transfer progress
  const data = await uploadMediaWithProgress(file, accessToken, onProgress);
  const fileId = data.id;

  // 3. Update metadata to set correct file name
  const bodyData = { name: file.name };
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
    throw new Error(`Failed to update file metadata: ${errorText}`);
  }

  return metaRes.json();
};

export const listDriveAudioFiles = async (accessToken) => {
  const query = encodeURIComponent("mimeType contains 'audio/' and trashed = false");
  const res = await fetch(`https://www.googleapis.com/drive/v3/files?q=${query}&fields=files(id,name,mimeType,size)`, {
    headers: {
      Authorization: `Bearer ${accessToken}`,
    },
  });

  if (!res.ok) {
    throw new Error('Failed to list files from Google Drive');
  }

  const data = await res.json();
  return data.files;
};

export const getDriveStorageQuota = async (accessToken) => {
  const fields = encodeURIComponent('storageQuota,user(emailAddress,displayName)');
  const res = await fetch(`https://www.googleapis.com/drive/v3/about?fields=${fields}`, {
    headers: {
      Authorization: `Bearer ${accessToken}`,
    },
  });

  if (!res.ok) {
    const errorText = await res.text();
    throw new Error(`Failed to load Google Drive storage quota: ${errorText}`);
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
    throw new Error('Failed to download file from Google Drive');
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
