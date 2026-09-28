import { createContext, useContext, useEffect, useMemo, useState } from 'react';

export const SETTINGS_STORAGE_KEY = 'wavvy_app_settings';

export const defaultAppSettings = {
  audioQuality: 'original',
  gaplessPlayback: true,
  crossfadeEnabled: true,
  crossfadeDuration: 5,
  volumeNormalization: true,
  monoAudio: false,
  autoUpload: false,
  syncFrequency: 'manual',
  roomPermission: 'code',
  showNowPlaying: true,
  allowRoomQueueControl: true,
  showMetadataDebug: false,
  reduceMotion: false,
  desktopNotifications: false,
  showRecentlyPlayed: true,
};

const AppSettingsContext = createContext({
  settings: defaultAppSettings,
  updateSetting: () => {},
  replaceSettings: () => {},
});

const normalizeSettings = (settings = {}) => {
  const migrated = { ...settings };

  if (!migrated.audioQuality && migrated.streamingQuality) {
    const qualityMap = {
      lossless: 'original',
      normal: 'original',
      saver: 'soft',
    };
    migrated.audioQuality = qualityMap[migrated.streamingQuality] || migrated.streamingQuality;
  }

  delete migrated.streamingQuality;
  delete migrated.downloadQuality;

  return { ...defaultAppSettings, ...migrated };
};

const readSettings = () => {
  try {
    const raw = localStorage.getItem(SETTINGS_STORAGE_KEY);
    return raw ? normalizeSettings(JSON.parse(raw)) : defaultAppSettings;
  } catch {
    return defaultAppSettings;
  }
};

export const AppSettingsProvider = ({ children }) => {
  const [settings, setSettings] = useState(readSettings);
  const [systemTheme, setSystemTheme] = useState(() => (
    window.matchMedia?.('(prefers-color-scheme: light)').matches ? 'light' : 'dark'
  ));

  useEffect(() => {
    localStorage.setItem(SETTINGS_STORAGE_KEY, JSON.stringify(settings));
  }, [settings]);

  useEffect(() => {
    const mediaQuery = window.matchMedia?.('(prefers-color-scheme: light)');
    if (!mediaQuery) return undefined;

    const handleThemeChange = (event) => setSystemTheme(event.matches ? 'light' : 'dark');
    mediaQuery.addEventListener?.('change', handleThemeChange);
    return () => mediaQuery.removeEventListener?.('change', handleThemeChange);
  }, []);

  useEffect(() => {
    document.documentElement.dataset.theme = systemTheme;
    document.documentElement.dataset.reduceMotion = settings.reduceMotion ? 'true' : 'false';
  }, [settings.reduceMotion, systemTheme]);

  useEffect(() => {
    if (
      settings.desktopNotifications &&
      'Notification' in window &&
      Notification.permission === 'default'
    ) {
      Notification.requestPermission().catch(console.error);
    }
  }, [settings.desktopNotifications]);

  const value = useMemo(() => ({
    settings,
    updateSetting: (key, valueOrUpdater) => {
      setSettings((current) => ({
        ...current,
        [key]: typeof valueOrUpdater === 'function' ? valueOrUpdater(current[key]) : valueOrUpdater,
      }));
    },
    replaceSettings: (nextSettings) => setSettings(normalizeSettings(nextSettings)),
  }), [settings]);

  return (
    <AppSettingsContext.Provider value={value}>
      {children}
    </AppSettingsContext.Provider>
  );
};

export const useAppSettings = () => useContext(AppSettingsContext);
