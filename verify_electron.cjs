const fs = require('fs');
const path = require('path');
const pathFile = path.join(__dirname, 'node_modules', 'electron', 'path.txt');
const content = fs.readFileSync(pathFile, 'utf-8');
console.log('path.txt content:', JSON.stringify(content));
console.log('length:', content.length);
const fullPath = path.join(__dirname, 'node_modules', 'electron', 'dist', content);
console.log('Full path:', fullPath);
console.log('Exists:', fs.existsSync(fullPath));
