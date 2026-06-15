require('fs').writeFileSync(
  require('path').join(__dirname, 'node_modules', 'electron', 'path.txt'),
  'electron.exe'
);
console.log('path.txt fixed (no trailing newline)');
