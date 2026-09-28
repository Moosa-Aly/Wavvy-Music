import { getDriveStorageQuota } from './googleDrive';

const GIS_SRC = 'https://accounts.google.com/gsi/client';
export const GOOGLE_WEB_CLIENT_ID =
  '421681742261-k2d74jhghstrpqjf2h9a896gjukid8ve.apps.googleusercontent.com';
export const DRIVE_FILE_SCOPE = 'https://www.googleapis.com/auth/drive.file';

let gisLoadPromise = null;

const persistDriveAccessToken = (accessToken, expiresInSec = 3600) => {
  if (!accessToken) return;
  const ttlMs = Math.max(60, Number(expiresInSec) || 3600) * 1000;
  localStorage.setItem('wavvy_drive_token', accessToken);
  localStorage.setItem('wavvy_drive_token_expires_at', String(Date.now() + ttlMs - 120000));
};

export { persistDriveAccessToken };

export const cacheDriveQuota = (accessToken) => {
  if (!accessToken) return;
  getDriveStorageQuota(accessToken)
    .then((quota) => {
      const nextQuota = { ...quota, fetchedAt: new Date().toISOString() };
      localStorage.setItem('wavvy_drive_quota', JSON.stringify(nextQuota));
    })
    .catch(() => {});
};

export const loadGoogleIdentityServices = () => {
  if (typeof window === 'undefined') {
    return Promise.reject(new Error('GIS requires a browser window'));
  }
  if (window.google?.accounts?.oauth2) return Promise.resolve();
  if (gisLoadPromise) return gisLoadPromise;

  gisLoadPromise = new Promise((resolve, reject) => {
    const existing = document.querySelector(`script[src="${GIS_SRC}"]`);
    if (existing) {
      if (window.google?.accounts?.oauth2) {
        resolve();
        return;
      }
      existing.addEventListener('load', () => resolve(), { once: true });
      existing.addEventListener('error', () => {
        gisLoadPromise = null;
        reject(new Error('Failed to load Google Identity Services'));
      }, { once: true });
      return;
    }

    const script = document.createElement('script');
    script.src = GIS_SRC;
    script.async = true;
    script.onload = () => resolve();
    script.onerror = () => {
      gisLoadPromise = null;
      reject(new Error('Failed to load Google Identity Services'));
    };
    document.head.appendChild(script);
  });

  return gisLoadPromise;
};

/**
 * Request a Google Drive access token via GIS.
 * prompt 'none' is silent (no account picker) when the user already granted Drive.
 */
export const requestGoogleDriveToken = ({ email, prompt = 'none' } = {}) => (
  new Promise((resolve, reject) => {
    const timeout = setTimeout(() => reject(new Error('Google token request timed out')), 12000);

    loadGoogleIdentityServices()
      .then(() => {
        const client = window.google.accounts.oauth2.initTokenClient({
          client_id: GOOGLE_WEB_CLIENT_ID,
          scope: DRIVE_FILE_SCOPE,
          hint: email || '',
          include_granted_scopes: true,
          callback: (response) => {
            clearTimeout(timeout);
            if (response?.error || !response?.access_token) {
              reject(response?.error ? new Error(String(response.error)) : new Error('No Drive access token'));
              return;
            }
            resolve(response);
          },
          error_callback: (err) => {
            clearTimeout(timeout);
            reject(err || new Error('Google token request failed'));
          },
        });
        client.requestAccessToken({
          prompt,
          hint: email || undefined,
        });
      })
      .catch((err) => {
        clearTimeout(timeout);
        reject(err);
      });
  })
);
