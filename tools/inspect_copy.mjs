import fs from "node:fs";
const html=fs.readFileSync("D:/KarmaQuill-godot/ref/karma-and-quill.html","utf8"); const script=[...html.matchAll(/<script([^>]*)>([\s\S]*?)<\/script>/gi)][0][2]; const lines=script.split("\n");
function show(re,ctx=2,max=4){ let n=0; for(let i=0;i<lines.length&&n<max;i++){ if(re.test(lines[i])){ console.log(`--- L${i+1} ---`); console.log(lines.slice(Math.max(0,i-ctx),i+ctx+1).join("\n").slice(0,1600)); n++; } } }
show(/onboard-step/); show(/function viewLaunch/); show(/const NB_FILTERS/); show(/const ANAD_REF/); show(/const UPGRADE_POOL/);
