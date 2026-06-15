// Zoom is now handled by webFrame.setZoomFactor in preload.cjs
// No CSS transform scaling needed — just pass through children
const AppScaleStage = ({ children }) => children;

export default AppScaleStage;
