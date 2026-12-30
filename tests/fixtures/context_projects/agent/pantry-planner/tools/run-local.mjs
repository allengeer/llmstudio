import {spawn} from 'node:child_process';
const api=spawn('python3',['backend/server.py'],{stdio:'inherit',env:{...process.env,API_PORT:'8111'}});
const ui=spawn('npm',['run','dev'],{stdio:'inherit',env:process.env});
const stop=()=>{api.kill('SIGTERM');ui.kill('SIGTERM')};process.on('SIGINT',stop);process.on('SIGTERM',stop);ui.on('exit',code=>{api.kill('SIGTERM');process.exit(code??0)});
