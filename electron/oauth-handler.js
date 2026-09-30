import http from 'http';
import crypto from 'crypto';
import { URL, URLSearchParams } from 'url';
import { shell, ipcMain, safeStorage, app } from 'electron';
import fs from 'fs';
import path from 'path';

// ── Secure Token Storage (DPAPI / Keychain) ───────────────────────────
const SECURE_AUTH_FILE = path.join(app.getPath('userData'), 'wavvy-secure-token.enc');

function saveEncryptedRefreshToken(token) {
  if (!token) return;
  try {
    if (safeStorage && safeStorage.isEncryptionAvailable()) {
      const encrypted = safeStorage.encryptString(token);
      fs.writeFileSync(SECURE_AUTH_FILE, encrypted);
    } else {
      fs.writeFileSync(SECURE_AUTH_FILE, Buffer.from(token, 'utf-8').toString('base64'));
    }
  } catch (err) {
    console.error('[OAuth] Failed to securely save refresh token:', err);
  }
}

function getDecryptedRefreshToken() {
  try {
    if (!fs.existsSync(SECURE_AUTH_FILE)) return null;
    const buffer = fs.readFileSync(SECURE_AUTH_FILE);
    if (safeStorage && safeStorage.isEncryptionAvailable()) {
      return safeStorage.decryptString(buffer);
    } else {
      return Buffer.from(buffer.toString('utf-8'), 'base64').toString('utf-8');
    }
  } catch (err) {
    console.warn('[OAuth] Could not decrypt stored token:', err.message);
    return null;
  }
}

function clearEncryptedRefreshToken() {
  try {
    if (fs.existsSync(SECURE_AUTH_FILE)) {
      fs.unlinkSync(SECURE_AUTH_FILE);
    }
  } catch {}
}

// ── Google OAuth Credentials ──────────────────────────────────────────
// Desktop app client credentials for loopback (RFC 8252) system browser OAuth.
// Supports env vars, wavvy-store.json, or project defaults.
const DEFAULT_DESKTOP_CLIENT_ID =
  '421681742261-2qogq79dmfue5jv34u82io99s6co22aj.apps.googleusercontent.com';
const DEFAULT_DESKTOP_CLIENT_SECRET =
  '';

function getOAuthCredentials() {
  let clientId = process.env.GOOGLE_DESKTOP_CLIENT_ID;
  let clientSecret = process.env.GOOGLE_DESKTOP_CLIENT_SECRET;

  if (!clientId || !clientSecret) {
    try {
      const storeFile = path.join(app.getPath('userData'), 'wavvy-store.json');
      if (fs.existsSync(storeFile)) {
        const store = JSON.parse(fs.readFileSync(storeFile, 'utf-8'));
        if (store.googleDesktopClientId) clientId = store.googleDesktopClientId;
        if (store.googleDesktopClientSecret) clientSecret = store.googleDesktopClientSecret;
      }
    } catch {}
  }

  return {
    clientId: clientId || DEFAULT_DESKTOP_CLIENT_ID,
    clientSecret: clientSecret || DEFAULT_DESKTOP_CLIENT_SECRET,
  };
}

let activeAuthServer = null;
let activeAuthTimeout = null;
let activeReject = null;
let lastAuthUrl = null;

export function cancelBrowserOAuthFlow() {
  if (activeAuthTimeout) {
    clearTimeout(activeAuthTimeout);
    activeAuthTimeout = null;
  }
  if (activeAuthServer) {
    try { activeAuthServer.close(); } catch {}
    activeAuthServer = null;
  }
  if (activeReject) {
    try { activeReject(new Error('Sign-in cancelled')); } catch {}
    activeReject = null;
  }
  lastAuthUrl = null;
  return true;
}

export function reopenBrowserOAuth() {
  if (lastAuthUrl) {
    console.log('[OAuth] Re-opening existing auth URL in system browser...');
    shell.openExternal(lastAuthUrl);
    return true;
  }
  return false;
}

function generatePKCE() {
  const verifier = crypto.randomBytes(32).toString('base64url');
  const challenge = crypto
    .createHash('sha256')
    .update(verifier)
    .digest('base64url');
  return { verifier, challenge };
}

function getSuccessHtml() {
  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Connected to Wavvy</title>
  <link rel="preconnect" href="https://fonts.googleapis.com">
  <link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
  <link href="https://fonts.googleapis.com/css2?family=Outfit:wght@400;500;600;700;800&family=Plus+Jakarta+Sans:wght@400;500;600&display=swap" rel="stylesheet">
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      background-color: #08080a;
      background-image:
        radial-gradient(circle at 50% -10%, rgba(255, 95, 31, 0.22) 0%, transparent 55%),
        radial-gradient(circle at 50% 110%, rgba(255, 120, 50, 0.08) 0%, transparent 60%);
      color: #ffffff;
      font-family: 'Plus Jakarta Sans', -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
      min-height: 100vh;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 32px 20px;
      overflow: hidden;
      position: relative;
    }

    /* Ambient floating glowing orbs */
    .bg-glow-1 {
      position: absolute;
      top: 15%;
      left: 50%;
      transform: translateX(-50%);
      width: 480px;
      height: 480px;
      background: radial-gradient(circle, rgba(255, 95, 31, 0.12) 0%, transparent 70%);
      filter: blur(60px);
      pointer-events: none;
      animation: ambientPulse 6s ease-in-out infinite alternate;
    }

    @keyframes ambientPulse {
      0% { transform: translateX(-50%) scale(0.9); opacity: 0.6; }
      100% { transform: translateX(-50%) scale(1.15); opacity: 1; }
    }

    .card {
      position: relative;
      z-index: 10;
      background: rgba(18, 18, 22, 0.85);
      border: 1px solid rgba(255, 255, 255, 0.09);
      border-radius: 28px;
      padding: 48px 40px;
      max-width: 440px;
      width: 100%;
      text-align: center;
      box-shadow:
        0 30px 100px rgba(0, 0, 0, 0.85),
        0 0 0 1px rgba(255, 255, 255, 0.05),
        0 0 50px rgba(255, 95, 31, 0.14);
      backdrop-filter: blur(28px);
      -webkit-backdrop-filter: blur(28px);
      animation: cardAppear 0.5s cubic-bezier(0.16, 1, 0.3, 1) forwards;
    }

    @keyframes cardAppear {
      from { opacity: 0; transform: translateY(24px) scale(0.96); }
      to { opacity: 1; transform: translateY(0) scale(1); }
    }

    /* Brand Header */
    .brand {
      display: inline-flex;
      align-items: center;
      gap: 12px;
      margin-bottom: 28px;
      padding: 8px 18px 8px 14px;
      background: rgba(255, 255, 255, 0.03);
      border: 1px solid rgba(255, 255, 255, 0.06);
      border-radius: 999px;
    }
    .brand-logo {
      width: 24px;
      height: 24px;
    }
    .brand-name {
      font-family: 'Outfit', sans-serif;
      font-weight: 800;
      font-size: 15px;
      letter-spacing: -0.02em;
      background: linear-gradient(135deg, #FF6B35 0%, #FFA875 100%);
      -webkit-background-clip: text;
      -webkit-text-fill-color: transparent;
    }

    /* Success Icon with Concentric Pulse */
    .icon-wrapper {
      position: relative;
      width: 80px;
      height: 80px;
      margin: 0 auto 24px;
      display: flex;
      align-items: center;
      justify-content: center;
    }

    .pulse-ring {
      position: absolute;
      inset: -8px;
      border-radius: 50%;
      border: 1.5px solid rgba(255, 95, 31, 0.35);
      animation: ringSpread 2.4s cubic-bezier(0.2, 0.8, 0.2, 1) infinite;
    }

    .pulse-ring-2 {
      position: absolute;
      inset: -16px;
      border-radius: 50%;
      border: 1px solid rgba(255, 95, 31, 0.18);
      animation: ringSpread 2.4s cubic-bezier(0.2, 0.8, 0.2, 1) infinite 0.6s;
    }

    @keyframes ringSpread {
      0% { transform: scale(0.85); opacity: 0.8; }
      100% { transform: scale(1.35); opacity: 0; }
    }

    .icon-circle {
      width: 72px;
      height: 72px;
      border-radius: 50%;
      background: linear-gradient(135deg, #FF6A35 0%, #FF3D00 100%);
      box-shadow: 0 10px 30px rgba(255, 95, 31, 0.45);
      display: flex;
      align-items: center;
      justify-content: center;
      position: relative;
      z-index: 2;
    }

    .icon-circle svg {
      width: 36px;
      height: 36px;
      stroke: #ffffff;
      stroke-width: 3.2;
      stroke-linecap: round;
      stroke-linejoin: round;
      fill: none;
    }

    .icon-circle path {
      stroke-dasharray: 48;
      stroke-dashoffset: 48;
      animation: checkDraw 0.6s ease-out 0.2s forwards;
    }

    @keyframes checkDraw {
      to { stroke-dashoffset: 0; }
    }

    h1 {
      font-family: 'Outfit', sans-serif;
      font-size: 26px;
      font-weight: 700;
      letter-spacing: -0.025em;
      margin-bottom: 12px;
      color: #ffffff;
    }

    p {
      font-size: 14.5px;
      color: rgba(255, 255, 255, 0.65);
      line-height: 1.55;
      margin-bottom: 26px;
    }

    /* Primary Open Wavvy Music Button (TradingView Parity) */
    .open-wavvy-btn {
      display: flex;
      align-items: center;
      justify-content: center;
      gap: 10px;
      width: 100%;
      margin-top: 8px;
      padding: 16px 24px;
      background: linear-gradient(135deg, #FF6A35 0%, #FF3D00 100%);
      color: #ffffff;
      border-radius: 14px;
      font-family: 'Outfit', sans-serif;
      font-size: 15.5px;
      font-weight: 700;
      text-decoration: none;
      box-shadow: 0 10px 30px rgba(255, 95, 31, 0.4), inset 0 1px 1px rgba(255, 255, 255, 0.3);
      transition: all 0.2s cubic-bezier(0.16, 1, 0.3, 1);
      cursor: pointer;
      border: none;
    }
    .open-wavvy-btn:hover {
      transform: translateY(-2px);
      box-shadow: 0 14px 40px rgba(255, 95, 31, 0.55);
    }
    .open-wavvy-btn:active {
      transform: translateY(0);
    }
  </style>
</head>
<body>
  <div class="bg-glow-1"></div>

  <div class="card">
    <div class="brand">
      <svg class="brand-logo" viewBox="100 152 320 248" fill="none" xmlns="http://www.w3.org/2000/svg">
        <path d="M140 320C140 320 165 240 200 240C235 240 260 320 260 320C260 320 285 192 320 192C355 192 380 320 380 320" stroke="#FF5F1F" stroke-width="40" stroke-linecap="round" stroke-linejoin="round"/>
        <path d="M140 360C140 360 165 280 200 280C235 280 260 360 260 360C260 360 285 232 320 232C355 232 380 360 380 360" stroke="#FF5F1F" stroke-width="24" stroke-opacity="0.4" stroke-linecap="round" stroke-linejoin="round"/>
      </svg>
      <span class="brand-name">Wavvy Music</span>
    </div>

    <div class="icon-wrapper">
      <div class="pulse-ring"></div>
      <div class="pulse-ring-2"></div>
      <div class="icon-circle">
        <svg viewBox="0 0 24 24"><path d="M5 13l4 4L19 7"></path></svg>
      </div>
    </div>

    <h1>Connected to Wavvy</h1>
    <p>Your Google account is connected. Return to Wavvy to start listening.</p>

    <!-- Deep Link to Open Wavvy (Native prompt like TradingView) -->
    <a href="wavvy://auth" class="open-wavvy-btn">
      <svg viewBox="0 0 24 24" width="18" height="18" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round">
        <polygon points="5 3 19 12 5 21 5 3"></polygon>
      </svg>
      <span>Open Wavvy Music</span>
    </a>
  </div>

  <script>
    // Prompt browser to open Wavvy desktop app (like TradingView/Antigravity)
    setTimeout(() => {
      try { window.location.href = 'wavvy://auth'; } catch (e) {}
    }, 350);
  </script>
</body>
</html>`;
}

function getErrorHtml(errorMessage) {
  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <title>Wavvy Sign In</title>
  <link href="https://fonts.googleapis.com/css2?family=Outfit:wght@500;700&family=Plus+Jakarta+Sans:wght@400;500&display=swap" rel="stylesheet">
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      background-color: #08080a;
      color: #ffffff;
      font-family: 'Plus Jakarta Sans', sans-serif;
      min-height: 100vh;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 24px;
    }
    .card {
      background: rgba(18, 18, 22, 0.85);
      border: 1px solid rgba(255, 255, 255, 0.08);
      border-radius: 28px;
      padding: 44px 36px;
      max-width: 440px;
      width: 100%;
      text-align: center;
      box-shadow: 0 30px 90px rgba(0, 0, 0, 0.8);
      backdrop-filter: blur(24px);
    }
    .icon-badge {
      width: 64px;
      height: 64px;
      border-radius: 50%;
      background: rgba(239, 68, 68, 0.12);
      border: 1px solid rgba(239, 68, 68, 0.25);
      display: flex;
      align-items: center;
      justify-content: center;
      margin: 0 auto 20px;
    }
    .icon-badge svg {
      width: 30px;
      height: 30px;
      stroke: #ef4444;
      stroke-width: 2.5;
      fill: none;
    }
    h1 {
      font-family: 'Outfit', sans-serif;
      font-size: 22px;
      font-weight: 700;
      margin-bottom: 10px;
    }
    p {
      font-size: 14px;
      color: rgba(255, 255, 255, 0.6);
      line-height: 1.5;
      margin-bottom: 24px;
    }
    .btn {
      display: inline-block;
      padding: 12px 28px;
      background: rgba(255, 255, 255, 0.08);
      border: 1px solid rgba(255, 255, 255, 0.12);
      color: #fff;
      font-weight: 600;
      border-radius: 12px;
      cursor: pointer;
      text-decoration: none;
      font-size: 13.5px;
      transition: background 0.2s;
    }
    .btn:hover { background: rgba(255, 255, 255, 0.15); }
  </style>
</head>
<body>
  <div class="card">
    <div class="icon-badge">
      <svg viewBox="0 0 24 24"><line x1="18" y1="6" x2="6" y2="18"></line><line x1="6" y1="6" x2="18" y2="18"></line></svg>
    </div>
    <h1>Sign In Interrupted</h1>
    <p>${errorMessage || 'The sign-in request was cancelled or timed out.'}</p>
    <button class="btn" onclick="try{window.close()}catch(e){}">Close Tab & Return to Wavvy</button>
  </div>
</body>
</html>`;
}

/**
 * Starts a loopback server, launches the system browser, and waits for OAuth callback.
 */
function startBrowserOAuthFlow(mainWindow) {
  return new Promise((resolve, reject) => {
    // Clean up any stale active server without leaving hanging promises
    cancelBrowserOAuthFlow();
    activeReject = reject;

    const { verifier, challenge } = generatePKCE();
    const state = crypto.randomBytes(24).toString('hex');

    const server = http.createServer(async (req, res) => {
      try {
        const reqUrl = new URL(req.url, 'http://127.0.0.1');
        if (reqUrl.pathname !== '/callback') {
          res.writeHead(404);
          res.end();
          return;
        }

        const queryState = reqUrl.searchParams.get('state');
        const code = reqUrl.searchParams.get('code');
        const error = reqUrl.searchParams.get('error');

        // Security check: CSRF State validation
        if (queryState !== state) {
          res.writeHead(400, { 'Content-Type': 'text/html' });
          res.end(getErrorHtml('State validation mismatch (CSRF protection).'));
          cleanup();
          reject(new Error('State mismatch'));
          return;
        }

        if (error) {
          res.writeHead(200, { 'Content-Type': 'text/html' });
          res.end(getErrorHtml(`Google Sign-In returned: ${error}`));
          cleanup();
          reject(new Error(`OAuth error: ${error}`));
          return;
        }

        if (!code) {
          res.writeHead(400, { 'Content-Type': 'text/html' });
          res.end(getErrorHtml('No authorization code received from Google.'));
          cleanup();
          reject(new Error('No code received'));
          return;
        }

        // Send success page immediately so browser can auto-close
        res.writeHead(200, { 'Content-Type': 'text/html' });
        res.end(getSuccessHtml());

        const port = server.address().port;
        const redirectUri = `http://127.0.0.1:${port}/callback`;

        cleanup();

        const credentials = getOAuthCredentials();

        // Exchange authorization code for tokens
        const tokenParams = {
          code,
          client_id: credentials.clientId,
          redirect_uri: redirectUri,
          grant_type: 'authorization_code',
          code_verifier: verifier,
        };

        if (credentials.clientSecret) {
          tokenParams.client_secret = credentials.clientSecret;
        }

        const tokenRes = await fetch('https://oauth2.googleapis.com/token', {
          method: 'POST',
          headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
          body: new URLSearchParams(tokenParams).toString(),
        });

        const tokens = await tokenRes.json();

        if (tokens.error) {
          const errDesc = tokens.error_description || tokens.error;
          console.error('Google token exchange error:', errDesc);
          reject(new Error(`Token exchange failed: ${errDesc}`));
          return;
        }

        // Focus Wavvy app window
        if (mainWindow && !mainWindow.isDestroyed()) {
          if (mainWindow.isMinimized()) mainWindow.restore();
          mainWindow.show();
          mainWindow.focus();
        }

        if (tokens.refresh_token) {
          saveEncryptedRefreshToken(tokens.refresh_token);
        }

        resolve({
          success: true,
          access_token: tokens.access_token,
          id_token: tokens.id_token,
          refresh_token: tokens.refresh_token || null,
          has_refresh_token: !!tokens.refresh_token,
          expires_in: tokens.expires_in || 3600,
        });
      } catch (err) {
        console.error('OAuth callback handler error:', err);
        cleanup();
        reject(err);
      }
    });

    const cleanup = () => {
      if (activeAuthTimeout) {
        clearTimeout(activeAuthTimeout);
        activeAuthTimeout = null;
      }
      if (activeAuthServer) {
        try { activeAuthServer.close(); } catch {}
        activeAuthServer = null;
      }
      activeReject = null;
      lastAuthUrl = null;
    };

    activeAuthServer = server;

    // Listen on preferred loopback port 54321 (fallback to dynamic 0 if occupied)
    const PREFERRED_PORT = 54321;
    let hasStarted = false;

    const onListening = () => {
      if (hasStarted) return;
      hasStarted = true;
      const port = server.address().port;
      const redirectUri = `http://127.0.0.1:${port}/callback`;
      const credentials = getOAuthCredentials();

      const authUrl = new URL('https://accounts.google.com/o/oauth2/v2/auth');
      authUrl.searchParams.set('client_id', credentials.clientId);
      authUrl.searchParams.set('redirect_uri', redirectUri);
      authUrl.searchParams.set('response_type', 'code');
      authUrl.searchParams.set(
        'scope',
        'openid email profile https://www.googleapis.com/auth/drive.file'
      );
      authUrl.searchParams.set('access_type', 'offline');
      authUrl.searchParams.set('prompt', 'consent select_account');
      authUrl.searchParams.set('state', state);
      authUrl.searchParams.set('code_challenge', challenge);
      authUrl.searchParams.set('code_challenge_method', 'S256');

      lastAuthUrl = authUrl.toString();
      console.log(`[OAuth] Opening system browser on port ${port}...`);
      shell.openExternal(authUrl.toString());

      // 5-minute timeout guard
      activeAuthTimeout = setTimeout(() => {
        cleanup();
        reject(new Error('OAuth flow timed out after 5 minutes'));
      }, 300000);
    };

    server.once('error', (err) => {
      if (err.code === 'EADDRINUSE' && !hasStarted) {
        console.log('[OAuth] Preferred port 54321 in use, falling back to dynamic port 0...');
        server.listen(0, '127.0.0.1', onListening);
      } else {
        console.error('[OAuth] Loopback server error:', err);
        cleanup();
        reject(err);
      }
    });

    server.listen(PREFERRED_PORT, '127.0.0.1', onListening);
  });
}

/**
 * Registers OAuth IPC handlers for Electron main process.
 */
export function registerOAuthHandlers(mainWindow) {
  ipcMain.handle('auth:login-with-browser', async () => {
    try {
      const result = await startBrowserOAuthFlow(mainWindow);
      return result;
    } catch (err) {
      console.error('[OAuth] Login with browser failed:', err.message);
      return { success: false, error: err.message };
    }
  });

  ipcMain.handle('auth:cancel-login', async () => {
    cancelBrowserOAuthFlow();
    return { success: true };
  });

  ipcMain.handle('auth:reopen-browser', async () => {
    const reopened = reopenBrowserOAuth();
    return { success: reopened };
  });

  ipcMain.handle('auth:clear-token', async () => {
    clearEncryptedRefreshToken();
    return { success: true };
  });

  ipcMain.handle('auth:refresh-token', async (_event, clientRefreshToken) => {
    const refreshToken = clientRefreshToken || getDecryptedRefreshToken();
    if (!refreshToken) {
      return { success: false, error: 'No refresh token available' };
    }
    try {
      const credentials = getOAuthCredentials();
      const params = {
        client_id: credentials.clientId,
        refresh_token: refreshToken,
        grant_type: 'refresh_token',
      };
      if (credentials.clientSecret) {
        params.client_secret = credentials.clientSecret;
      }

      const res = await fetch('https://oauth2.googleapis.com/token', {
        method: 'POST',
        headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
        body: new URLSearchParams(params).toString(),
      });

      const data = await res.json();
      if (data.error) {
        return { success: false, error: data.error_description || data.error };
      }

      return {
        success: true,
        access_token: data.access_token,
        id_token: data.id_token || null,
        expires_in: data.expires_in || 3600,
      };
    } catch (err) {
      return { success: false, error: err.message };
    }
  });
}
